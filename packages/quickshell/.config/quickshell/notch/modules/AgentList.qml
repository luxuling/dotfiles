import QtQuick
import ".."

Item {
	id: root

	required property bool active
	property var request: null
	readonly property real requestHeight: header.height + sessions.anchors.topMargin + (sessions.headerItem?.height ?? 0)

	Timer {
		running: root.active
		triggeredOnStart: true
		repeat: true
		interval: Usage.refreshInterval
		onTriggered: Usage.refresh()
	}

	Grid {
		id: header

		width: parent.width
		columns: Math.min(4, Math.max(1, Usage.rows.length))
		spacing: 6

		Repeater {
			model: Usage.rows

			UsageRow {
				required property var modelData

				width: (header.width - header.spacing * (header.columns - 1)) / header.columns
				agent: modelData.agent
				label: modelData.name
				limits: modelData.limits
				status: modelData.status ?? ""
			}
		}
	}

	BarText {
		anchors.centerIn: sessions
		visible: root.request === null && Agents.sessions.length === 0
		text: "No agents running"
		font.pixelSize: 12
		color: Theme.muted
	}

	ListView {
		id: sessions

		anchors.top: header.bottom
		anchors.topMargin: 10
		anchors.left: parent.left
		anchors.right: parent.right
		anchors.bottom: parent.bottom
		clip: true
		spacing: 6
		model: root.request === null ? Agents.sessions.slice().sort((a, b) =>
			Number(b.notice?.unread === true) - Number(a.notice?.unread === true)) : []

		header: AgentCard {
			width: ListView.view.width
			height: visible ? implicitHeight : 0
			visible: root.request !== null
			request: root.request
		}

		delegate: SessionCard {
			required property var modelData

			width: ListView.view.width
			session: modelData
		}
	}
}
