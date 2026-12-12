import QtQuick
import QtQuick.Layouts
import ".."

// NOTE: one quota group as a small card. A limit at 80% or more turns its meter red, so a nearly spent quota stands out.
Card {
	id: usage

	required property string agent
	required property string label
	required property var limits
	required property string status

	readonly property int nearlyFull: 80
	readonly property var upcomingResets: limits.map(limit => limit.reset).filter(at => at !== null && at > Usage.now)

	height: 68

	Column {
		id: content

		anchors.fill: parent
		anchors.margins: 8
		spacing: 4

		Item {
			width: content.width
			height: 16

			AgentLogo {
				id: logo

				anchors.left: parent.left
				anchors.verticalCenter: parent.verticalCenter
				agent: usage.agent
				size: 14
			}

			BarText {
				anchors.left: logo.right
				anchors.right: reset.left
				anchors.leftMargin: 6
				anchors.rightMargin: 6
				anchors.verticalCenter: parent.verticalCenter
				text: usage.label
				font.pixelSize: 11
				color: Theme.ink
			}

			BarText {
				id: reset

				anchors.right: parent.right
				anchors.verticalCenter: parent.verticalCenter
				text: usage.upcomingResets.length > 0 ? Usage.resetIn(Math.min(...usage.upcomingResets)) : ""
				font.pixelSize: 11
				font.weight: Font.Normal
				color: Theme.muted
				Accessible.name: text === "" ? "" : "Resets in " + text
			}
		}

		BarText {
			width: content.width
			visible: usage.status !== ""
			text: usage.status
			font.pixelSize: 11
			font.weight: Font.Normal
			color: Theme.soft
		}

		Repeater {
			model: usage.limits

			RowLayout {
				required property var modelData
				readonly property bool hot: modelData.used >= usage.nearlyFull

				width: content.width
				height: 14
				spacing: 6

				BarText {
					Layout.preferredWidth: 18
					text: modelData.label
					font.pixelSize: 11
					font.weight: Font.Normal
					color: Theme.soft
				}

				Segments {
					Layout.fillWidth: true
					Layout.preferredHeight: 6
					value: modelData.used / 100
					color: hot ? Theme.danger : Theme.meter
				}

				BarText {
					Layout.preferredWidth: 30
					horizontalAlignment: Text.AlignRight
					text: modelData.used + "%"
					font.pixelSize: 11
					color: hot ? Theme.danger : Theme.ink
				}
			}
		}
	}
}
