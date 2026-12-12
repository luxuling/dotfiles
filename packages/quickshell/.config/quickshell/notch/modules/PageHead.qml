import QtQuick
import QtQuick.Layouts
import ".."

// NOTE: the back arrow and title on top of every utils page.
RowLayout {
	id: root

	required property string title
	property string hint: ""

	signal back

	spacing: 4

	NavButton {
		icon: "chevron-left"
		onClicked: root.back()
	}

	BarText {
		Layout.fillWidth: true
		text: root.title
		font.pixelSize: 13
		color: Theme.muted
	}

	BarText {
		visible: root.hint !== ""
		text: root.hint
		font.pixelSize: 11
		color: Theme.muted
	}
}
