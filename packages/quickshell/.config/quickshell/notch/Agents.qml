pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import "time.js" as Time

Singleton {
	id: root

	property var sessions: []
	property var pending: []
	property double now: Date.now()

	readonly property var current: pending.length > 0 ? pending[0] : null
	readonly property bool waiting: sessions.some(session => session.status === "waiting")
	readonly property bool unread: sessions.some(session => session.notice?.unread === true)
	readonly property var names: ({ claude: "Claude" })
	readonly property var commands: ({ claude: "claude" })
	// NOTE: agent-hook skips the notch while this flag exists, so prompts reach Remote Control on the phone.
	readonly property bool away: awayFlag.count > 0

	signal jumped

	function receive(socket, line) {
		const message = JSON.parse(line)
		if (!Object.keys(root.names).includes(message.agent))
			return

		const notice = message.wait ? "" : root.alertText(message)

		root.dropAnswered(message)
		root.track(message, notice)

		if (message.wait) {
			root.pending = [...root.pending, { message, socket }]
			root.chime()
			return
		}

		if (notice !== "")
			root.chime()
	}

	function track(message, notice) {
		// NOTE: a pane runs one agent at a time, so a restarted agent replaces the row its killed session left behind.
		const others = root.sessions.filter(session => session.id !== message.session && (message.pane === "" || session.pane !== message.pane))
		if (message.event === "SessionEnd") {
			root.sessions = others
			return
		}

		const previous = root.sessions.find(session => session.id === message.session)
		const status = root.statusFor(message, previous, notice)
		const newTurn = message.event === "UserPromptSubmit" || previous === undefined
		root.sessions = [...others, {
			id: message.session,
			agent: message.agent,
			project: message.project,
			pane: message.pane,
			transcript: message.transcript,
			notice: notice !== "" ? { text: notice, unread: true } : previous?.notice ?? null,
			status,
			tool: message.tool !== "" ? message.tool : newTurn ? "" : previous.tool,
			activity: message.tool !== "" ? root.activity(message) : newTurn ? "" : previous.activity,
			steps: root.isToolResult(message.event) ? root.addStep(newTurn ? [] : previous.steps, message) : newTurn ? [] : previous.steps,
			since: previous?.status === status ? previous.since : Date.now(),
			prompt: message.prompt !== "" ? message.prompt : newTurn ? "" : previous.prompt,
			last: message.last !== "" ? root.plain(message.last) : newTurn ? "" : previous.last,
			tools: (newTurn ? 0 : previous.tools) + (root.isToolResult(message.event) ? 1 : 0)
		}]
	}

	function prune(listing) {
		const running = new Set(listing.trim().split("\n"))
		root.sessions = root.sessions.filter(session => session.pane === "" || running.has(`${session.pane} ${root.commands[session.agent]}`))
	}

	function markRead(id) {
		root.sessions = root.sessions.map(session => session.id === id && session.notice?.unread === true
			? Object.assign({}, session, { notice: { text: session.notice.text, unread: false } })
			: session)
	}

	function statusFor(message, previous, notice) {
		if (message.wait || notice !== "" && message.event !== "Stop")
			return "waiting"
		if (message.event === "Stop")
			return "done"
		if (root.isCancel(message.event))
			return "cancelled"
		if (message.event === "SessionStart")
			return "idle"
		if (message.event === "Notification")
			return previous?.status ?? "idle"

		return "running"
	}

	// NOTE: a hook keeps running when the prompt is answered in the terminal, so later events of the session retire its cards.
	function dropAnswered(message) {
		const ends = ["UserPromptSubmit", "Stop", "SessionEnd"].includes(message.event) || root.isCancel(message.event) || message.type === "idle_prompt"
		const used = request => root.isToolResult(message.event) && request.message.event === "PermissionRequest" && request.message.tool === message.tool && JSON.stringify(request.message.input) === JSON.stringify(message.input)
		const stale = root.pending.filter(request => request.message.session === message.session && (ends || used(request)))

		for (const request of stale)
			root.reply(request, { decision: "terminal" })
	}

	function reply(request, answer) {
		if (request.socket !== null && request.socket.connected) {
			request.socket.write(JSON.stringify(answer) + "\n")
			request.socket.flush()
		}

		root.pending = root.pending.filter(other => other !== request)
		root.setStatus(request.message.session, answer.decision === "terminal" ? "waiting" : "running")
	}

	function setStatus(id, status) {
		root.sessions = root.sessions.map(session => session.id === id ? Object.assign({}, session, { status, since: Date.now() }) : session)
	}

	function forget(socket) {
		root.pending = root.pending.filter(request => request.socket !== socket)
	}

	// NOTE: claude's own permission prompt already has a card, idle_prompt just repeats Stop a minute later.
	function alertText(message) {
		const name = root.names[message.agent]
		if (message.event === "Stop")
			return `${name} finished`
		if (message.event === "PreToolUse" && root.isQuestion(message.tool))
			return `${name} asks: ${message.input.questions[0].question}`
		if (message.event !== "Notification" || message.type === "idle_prompt" || message.agent === "claude" && message.type === "permission_prompt")
			return ""

		return message.message !== "" ? `${name}: ${message.message}` : `${name} needs you`
	}

	// NOTE: replies are markdown, the notch shows plain text, so the markup characters are dropped and lines joined.
	function plain(text) {
		return text.replace(/[*_`#>]+/g, "").replace(/\s*\n+\s*/g, " ").trim()
	}

	function stepKind(tool) {
		if (/^(Bash|run_command|run_terminal_cmd|exec_command)$|shell|terminal/i.test(tool))
			return "run"
		if (/edit|write|replace|create|apply_patch/i.test(tool))
			return "edit"
		if (/read|grep|glob|search|list|find|fetch|view_file/i.test(tool))
			return "explore"

		return "call"
	}

	// NOTE: like the claude app's work log, a run of the same kind of tool folds into one step.
	function addStep(steps, message) {
		const kind = root.stepKind(message.tool)
		const input = message.input
		const file = (root.target(input) ?? "").split("/").pop()
		const description = input.description ?? input.command ?? ""
		const step = { kind, count: 1, files: file === "" ? [] : [file], add: message.diff[0], del: message.diff[1], description }

		const last = steps[steps.length - 1]
		if (last === undefined || last.kind !== kind)
			return [...steps, step].slice(-20)

		return [...steps.slice(0, -1), {
			kind,
			count: last.count + 1,
			files: last.files.includes(file) || file === "" ? last.files : [...last.files, file],
			add: last.add + step.add,
			del: last.del + step.del,
			description: last.description
		}]
	}

	function isCancel(event) {
		return event === "StopCancelled" || event === "StopFailure"
	}

	function cancelInterrupted(listing) {
		const ids = listing.trim().split("\n")
		root.sessions = root.sessions.map(session => ids.includes(session.id) ? Object.assign({}, session, { status: "cancelled", since: Date.now() }) : session)
	}

	function isToolResult(event) {
		return event === "PostToolUse" || event === "PostToolUseFailure"
	}

	function isQuestion(tool) {
		return tool === "AskUserQuestion" || tool === "ask_user_question"
	}

	function target(input) {
		return input.file_path ?? input.path ?? input.target_file ?? input.pattern
	}

	function describe(message) {
		const input = message.input
		const detail = input.command ?? root.target(input) ?? input.url ?? message.tool
		return detail.replace(Quickshell.env("HOME"), "~")
	}

	function activity(message) {
		const detail = root.describe(message)
		return detail === message.tool ? detail : `${message.tool}  ${detail}`
	}

	function toggleAway() {
		Quickshell.execDetached([`${Quickshell.env("HOME")}/.config/scripts/away`])
	}

	function chime() {
		Quickshell.execDetached(["mpg123", "-q", "-f", "1638", Quickshell.shellPath("sounds/yippee-tbh.mp3")])
	}

	function jump(pane) {
		root.jumped()
		// NOTE: hyprland 0.57 runs hyprctl dispatch as lua, focusing the window also switches to its workspace.
		Quickshell.execDetached(["sh", "-c", "hyprctl dispatch 'hl.dsp.focus({ window = \"class:com.mitchellh.ghostty\" })'; [ -n \"$1\" ] && tmux switch-client -t \"$1\" \\; select-window -t \"$1\" \\; select-pane -t \"$1\"", "sh", pane])
	}

	function elapsed(since) {
		const minutes = Math.floor((root.now - since) / 60000)
		return minutes < 1 ? "now" : Time.span(minutes)
	}

	SocketServer {
		active: true
		path: `${Quickshell.env("XDG_RUNTIME_DIR")}/quickshell-agents.sock`

		handler: Socket {
			id: connection

			onConnectedChanged: {
				if (!connection.connected)
					root.forget(connection)
			}

			parser: SplitParser {
				onRead: line => root.receive(connection, line)
			}
		}
	}

	Timer {
		interval: 30000
		running: root.sessions.length > 0
		repeat: true
		onTriggered: {
			root.now = Date.now()
			panes.running = true
		}
	}

	// NOTE: claude fires no hook when a turn is interrupted, it only writes the interrupt into its transcript.
	Timer {
		running: root.sessions.some(session => session.agent === "claude" && session.status === "running" && session.transcript !== "")
		interval: 3000
		repeat: true
		onTriggered: {
			const settled = root.sessions.filter(session => session.agent === "claude" && session.status === "running" && session.transcript !== "" && Date.now() - session.since > 3000)
			if (settled.length === 0)
				return

			interrupts.command = ["sh", "-c", "while [ $# -gt 0 ]; do tail -n 40 \"$2\" | grep -E '\"type\":\"(user|assistant)\"' | tail -n 1 | grep -q 'Request interrupted by user' && echo \"$1\"; shift 2; done", "sh", ...settled.reduce((args, session) => [...args, session.id, session.transcript], [])]
			interrupts.running = true
		}
	}

	Process {
		id: interrupts

		stdout: StdioCollector {
			onStreamFinished: {
				if (text !== "")
					root.cancelInterrupted(text)
			}
		}
	}

	// NOTE: an agent killed with its pane or terminal never sends SessionEnd, so rows whose pane no longer runs that agent are dropped.
	Process {
		id: panes

		command: ["tmux", "list-panes", "-a", "-F", "#{pane_id} #{pane_current_command}"]
		stdout: StdioCollector {
			onStreamFinished: {
				if (text !== "")
					root.prune(text)
			}
		}
	}

	// NOTE: the keybind and the away alias over ssh flip the flag too, a folder model sees every change.
	FolderListModel {
		id: awayFlag

		folder: `file://${Quickshell.env("XDG_RUNTIME_DIR")}`
		nameFilters: ["notch-away"]
		showDirs: false
	}
}
