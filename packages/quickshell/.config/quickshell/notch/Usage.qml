pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "time.js" as Time

Singleton {
	id: root

	property var claude: null
	property double now: Date.now()
	property double lastRefresh: 0

	readonly property int hour: 3600000
	readonly property int day: 24 * hour
	readonly property int refreshInterval: 60000
	readonly property var rows: [
		...(claude === null || claude.length === 0 ? [] : [{ agent: "claude", name: "Claude", limits: claude }]),
		...codex.displayRows
	]

	// NOTE: the usage file only updates while Claude runs.
	function roll(used, reset, period) {
		if (reset === null)
			return { used, reset }

		const end = new Date(reset).getTime()
		if (!Number.isFinite(end))
			return { used, reset: null }

		if (end > Date.now())
			return { used, reset: end }

		const elapsed = Date.now() - end
		return { used: 0, reset: end + (Math.floor(elapsed / period) + 1) * period }
	}

	function readClaude(text) {
		const usage = JSON.parse(text)
		const windows = [
			{ label: "5h", window: usage.five_hour, period: 5 * hour },
			{ label: "7d", window: usage.seven_day, period: 7 * day }
		]
		root.claude = windows.filter(entry => Number.isFinite(entry.window?.used_percentage)).map(entry => {
			const limit = root.roll(Math.round(entry.window.used_percentage), entry.window.resets_at, entry.period)
			return { label: entry.label, used: limit.used, reset: limit.reset }
		})
	}

	function resetIn(at) {
		return Time.span(Math.max(0, Math.ceil((at - root.now) / 60000)))
	}

	function refresh() {
		root.now = Date.now()
		if (root.now - root.lastRefresh < root.refreshInterval - 5000)
			return

		root.lastRefresh = root.now
		codex.running = true
	}

	UsageProbe {
		id: codex

		agent: "codex"
		name: Agents.names[agent]
	}

	// NOTE: claude-hud replaces the file by rename, which a file watcher loses, so it is re-read on a timer instead.
	FileView {
		id: claudeFile

		path: `${Quickshell.env("HOME")}/.cache/claude-usage.json`
		onLoaded: root.readClaude(text())
		onLoadFailed: root.claude = null
	}

	Timer {
		running: true
		triggeredOnStart: true
		interval: 30000
		repeat: true
		onTriggered: {
			root.now = Date.now()
			claudeFile.reload()
		}
	}
}
