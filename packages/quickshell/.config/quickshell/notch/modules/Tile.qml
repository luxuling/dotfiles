import QtQuick
import ".."

// NOTE: an icon with an optional label under it, the buttons of the utils menu and the power modal.
Card {
	id: root

	required property string icon
	property string label: ""
	property int iconSize: 18
	// NOTE: red while a reboot or poweroff waits for its second click.
	property bool warn: false
	// NOTE: the keyboard cursor, drawn like a hover.
	property bool selected: false
	readonly property bool hovered: area.containsMouse || selected

	signal clicked

	width: 76
	height: 60
	radius: 12
	lit: hovered
	border.width: 1
	border.color: warn ? Qt.alpha(Theme.danger, 0.5) : Qt.alpha(Theme.ink, hovered ? 0.12 : 0.06)

	Column {
		anchors.centerIn: parent
		spacing: 7

		Icon {
			anchors.horizontalCenter: parent.horizontalCenter
			name: root.icon
			size: root.iconSize
			color: root.warn ? Theme.danger : root.hovered ? Theme.bright : Theme.ink
		}

		BarText {
			anchors.horizontalCenter: parent.horizontalCenter
			visible: root.label !== ""
			text: root.label
			font.pixelSize: 11
			color: root.warn ? Theme.danger : root.hovered ? Theme.ink : Theme.muted
		}
	}

	MouseArea {
		id: area

		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onClicked: root.clicked()
	}
}
