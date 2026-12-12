import QtQuick
import ".."

// NOTE: one agent session on a single line: which agent, what it is doing, in which project. Clicking jumps to its pane.
Card {
	id: card

	required property var session

	readonly property bool live: session.status === "running" || session.status === "waiting"
	readonly property var spinner: ["·", "✻", "✽", "✶", "✳", "✶", "✽", "✻"]
	property int tick: 0

	function glyph(status) {
		if (status === "running")
			return card.spinner[card.tick % card.spinner.length]
		if (status === "waiting")
			return "✽"
		if (status === "cancelled")
			return "·"

		return status === "done" ? "✻" : "✳"
	}

	function verb(session) {
		if (session.status === "waiting")
			return "Waiting for you"
		if (session.status === "cancelled")
			return "Cancelled"
		if (session.status !== "running")
			return session.status === "done" ? "Done" : "Idle"

		const verbs = { run: "Running", edit: "Editing", explore: "Reading" }
		return verbs[Agents.stepKind(session.tool)] ?? "Thinking"
	}

	height: 32
	lit: area.containsMouse

	AgentLogo {
		id: dot

		anchors.left: parent.left
		anchors.leftMargin: 10
		anchors.verticalCenter: parent.verticalCenter
		// NOTE: the badge hangs 6px under the logo, lifting it 3px centers the pair.
		anchors.verticalCenterOffset: -3
		agent: card.session.agent
		size: 16
	}

	// NOTE: the status glyph sits on the logo's corner.
	Rectangle {
		anchors.horizontalCenter: dot.right
		anchors.verticalCenter: dot.bottom
		width: 12
		height: 12
		radius: 6
		color: Theme.crust

		BarText {
			anchors.centerIn: parent
			text: card.glyph(card.session.status)
			font.pixelSize: 10
			color: card.live || card.session.status === "done" ? Theme.bright : Theme.muted
		}
	}

	Row {
		id: line

		anchors.left: dot.right
		anchors.right: elapsed.left
		anchors.leftMargin: 12
		anchors.rightMargin: 8
		anchors.verticalCenter: parent.verticalCenter
		spacing: 8
		clip: true

		BarText {
			id: project

			anchors.verticalCenter: parent.verticalCenter
			width: Math.min(implicitWidth, line.width * 0.4)
			text: card.session.project
			font.pixelSize: 12
			color: Theme.ink
		}

		// NOTE: a live status shimmers letter by letter, a settled one sits still.
		Row {
			id: status

			anchors.verticalCenter: parent.verticalCenter

			Repeater {
				model: `${card.verb(card.session)}${card.session.status === "running" ? "…" : ""}`.split("")

				BarText {
					required property string modelData
					required property int index

					text: modelData
					font.pixelSize: 11
					color: card.live ? Qt.alpha(Theme.soft, 0.4 + 0.6 * Math.max(0, 1 - Math.abs(index - card.tick % (parent.children.length + 6)) / 3)) : Theme.muted
				}
			}
		}

		BarText {
			anchors.verticalCenter: parent.verticalCenter
			width: Math.max(0, line.width - project.width - status.width - 2 * line.spacing)
			visible: text !== ""
			text: card.session.prompt
			font.pixelSize: 11
			font.weight: Font.Normal
			color: Theme.muted
		}
	}

	BarText {
		id: elapsed

		anchors.right: parent.right
		anchors.rightMargin: 10
		anchors.verticalCenter: parent.verticalCenter
		text: Agents.elapsed(card.session.since)
		font.pixelSize: 11
		font.weight: Font.Normal
		color: Theme.muted
	}

	MouseArea {
		id: area

		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onClicked: {
			const session = card.session
			if (session.notice?.unread === true)
				Agents.markRead(session.id)

			Agents.jump(session.pane)
		}
	}

	Timer {
		running: card.visible && card.live
		interval: 120
		repeat: true
		onTriggered: card.tick += 1
	}
}
