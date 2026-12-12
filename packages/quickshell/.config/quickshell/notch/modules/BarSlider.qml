import QtQuick
import ".."

// NOTE: shared by the seek and volume bars. A live slider reports every drag step, otherwise it only reports on release.
Item {
	id: root

	property real value: 0
	property bool live: false
	readonly property bool active: area.containsMouse || area.pressed
	readonly property real shown: area.pressed ? area.fraction : Math.max(0, Math.min(1, value))

	signal moved(real fraction)

	implicitHeight: 12

	Segments {
		anchors.verticalCenter: parent.verticalCenter
		width: parent.width
		height: root.active ? 8 : 6
		value: root.shown
		preview: root.active ? area.fraction : -1

		Behavior on height {
			NumberAnimation { duration: 100 }
		}
	}

	Rectangle {
		anchors.verticalCenter: parent.verticalCenter
		x: root.width * root.shown - width / 2
		width: 12
		height: 12
		radius: 6
		color: Theme.ink
		scale: root.active ? 1 : 0

		Behavior on scale {
			NumberAnimation {
				duration: 120
				easing.type: Easing.OutBack
			}
		}
	}

	MouseArea {
		id: area

		readonly property real fraction: Math.max(0, Math.min(1, mouseX / width))

		anchors.fill: parent
		anchors.topMargin: -4
		anchors.bottomMargin: -4
		enabled: root.enabled
		hoverEnabled: true
		preventStealing: true
		cursorShape: Qt.PointingHandCursor
		onPressed: {
			if (root.live)
				root.moved(fraction)
		}
		onPositionChanged: {
			if (pressed && root.live)
				root.moved(fraction)
		}
		onReleased: root.moved(fraction)
		onWheel: event => {
			if (root.live)
				root.moved(Math.max(0, Math.min(1, root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
		}
	}
}
