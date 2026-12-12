import QtQuick
import ".."

// NOTE: a blocking agent request (permission, question or plan) shown in full. It is always answered in the terminal.
Card {
	id: root

	property var request: null

	readonly property var message: request === null ? null : request.message
	readonly property string kind: message === null ? "" : message.event === "PermissionRequest" ? "permission" : message.tool === "ExitPlanMode" ? "plan" : "question"
	readonly property var question: kind === "question" ? message.input.questions[0] : null

	function title() {
		const what = root.kind === "permission" ? root.message.tool : root.kind === "plan" ? "plan" : root.question.header
		return `${root.message.project}  ·  ${what}`
	}

	// NOTE: a plan shows only its first heading or line, the full plan stays in the terminal.
	function planTitle() {
		const line = root.message.input.plan.split("\n").find(text => text.trim() !== "")
		return Agents.plain(line)
	}

	function headline() {
		if (root.kind === "question")
			return root.question.question
		if (root.kind === "plan")
			return root.planTitle()

		return Agents.describe(root.message)
	}

	implicitHeight: content.implicitHeight + 16

	Rectangle {
		id: logo

		anchors.left: parent.left
		anchors.top: parent.top
		anchors.margins: 8
		width: 26
		height: 26
		radius: 7
		color: Theme.idle

		AgentLogo {
			anchors.centerIn: parent
			agent: root.message === null ? "claude" : root.message.agent
			size: 16
		}
	}

	Column {
		id: content

		anchors.left: logo.right
		anchors.right: parent.right
		anchors.top: parent.top
		anchors.margins: 8
		anchors.leftMargin: 10
		anchors.rightMargin: 10
		spacing: 6

		Item {
			width: parent.width
			height: terminal.height

			BarText {
				anchors.left: parent.left
				anchors.right: terminal.left
				anchors.rightMargin: 8
				anchors.verticalCenter: parent.verticalCenter
				text: root.message === null ? "" : root.title()
				font.pixelSize: 10
				color: Theme.muted
			}

			Pill {
				id: terminal

				anchors.right: parent.right
				label: "Terminal"
				active: true
				onClicked: {
					Agents.jump(root.message.pane)
					Agents.reply(root.request, { decision: "terminal" })
				}
			}
		}

		// NOTE: 6 lines keep the longest request inside the 200px drawer.
		BarText {
			width: parent.width
			text: root.message === null ? "" : root.headline()
			wrapMode: Text.Wrap
			maximumLineCount: 6
			font.pixelSize: 12
			color: Theme.ink
		}
	}
}
