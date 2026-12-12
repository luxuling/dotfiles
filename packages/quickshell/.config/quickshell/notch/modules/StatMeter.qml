import QtQuick
import ".."

// NOTE: ram and disk share this body, the meter turns red past 90% like the usage bars.
Column {
	id: root

	property real fraction
	property string detail

	anchors.left: parent.left
	anchors.right: parent.right
	anchors.bottom: parent.bottom
	spacing: 6

	BarText {
		width: parent.width
		text: root.detail
		font.pixelSize: 11
		font.weight: Font.Normal
		color: Theme.muted
	}

	Segments {
		width: parent.width
		height: 6
		value: root.fraction
		color: root.fraction >= 0.9 ? Theme.danger : Theme.meter
	}
}
