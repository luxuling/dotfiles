pragma Singleton
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "modules"

// NOTE: the centered dialogs the utils drawer opens over the whole screen, kind is "help", "power" or "" when closed.
Singleton {
	id: root

	property string kind: ""
	// NOTE: reboot and poweroff take a second click within 3s, the first only arms the button.
	property string armed: ""

	function show(name) {
		root.armed = ""
		root.kind = name
	}

	function close() {
		root.kind = ""
	}

	function lock() {
		root.close()
		Quickshell.execDetached(["hyprlock"])
	}

	function power(action) {
		if (root.armed !== action) {
			root.armed = action
			disarm.restart()
			return
		}

		root.close()
		Quickshell.execDetached(["systemctl", action])
	}

	Timer {
		id: disarm

		interval: 3000
		onTriggered: root.armed = ""
	}

	LazyLoader {
		active: root.kind !== ""

		PanelWindow {
			screen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
			anchors.top: true
			anchors.bottom: true
			anchors.left: true
			anchors.right: true
			exclusionMode: ExclusionMode.Ignore
			color: "transparent"

			WlrLayershell.namespace: "notch-modal"
			WlrLayershell.layer: WlrLayer.Overlay
			WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

			// NOTE: a click on the dimmed backdrop closes the modal, the card swallows its own clicks.
			Rectangle {
				anchors.fill: parent
				color: Qt.alpha("#000000", 0.45)

				MouseArea {
					anchors.fill: parent
					onClicked: root.close()
				}
			}

			Rectangle {
				anchors.centerIn: parent
				width: body.implicitWidth + 40
				height: body.implicitHeight + 36
				radius: 18
				color: Theme.crust
				border.width: 1
				border.color: Qt.alpha(Theme.ink, 0.08)

				MouseArea {
					anchors.fill: parent
				}

				ColumnLayout {
					id: body

					anchors.centerIn: parent
					spacing: 14
					focus: true
					Keys.onPressed: event => {
						if (event.key === Qt.Key_Escape)
							root.close()
						else if (root.kind === "power" && event.key === Qt.Key_L)
							root.lock()
						else if (root.kind === "power" && event.key === Qt.Key_R)
							root.power("reboot")
						else if (root.kind === "power" && event.key === Qt.Key_S)
							root.power("poweroff")
						else
							return

						event.accepted = true
					}
					Component.onCompleted: forceActiveFocus()

					RowLayout {
						Layout.fillWidth: true
						spacing: 16

						BarText {
							Layout.fillWidth: true
							text: root.kind === "help" ? "keybinds" : "power"
							font.pixelSize: 13
							color: Theme.muted
						}

						BarText {
							text: root.kind === "help" ? "Alt is the main key  ·  esc close" : "l lock  ·  r restart  ·  s shut down  ·  esc cancel"
							font.pixelSize: 11
							color: Theme.muted
						}
					}

					Help {
						visible: root.kind === "help"
						Layout.preferredWidth: 600
						Layout.preferredHeight: contentHeight
					}

					// NOTE: the tiles stretch to the header, which is wider than three fixed tiles.
					RowLayout {
						visible: root.kind === "power"
						Layout.fillWidth: true
						spacing: 10

						Tile {
							Layout.fillWidth: true
							Layout.preferredWidth: 104
							Layout.preferredHeight: 88
							iconSize: 22
							icon: "lock"
							label: "Lock"
							onClicked: root.lock()
						}

						Tile {
							Layout.fillWidth: true
							Layout.preferredWidth: 104
							Layout.preferredHeight: 88
							iconSize: 22
							icon: "refresh-circle"
							label: root.armed === "reboot" ? "Again to restart" : "Restart"
							warn: root.armed === "reboot"
							onClicked: root.power("reboot")
						}

						Tile {
							Layout.fillWidth: true
							Layout.preferredWidth: 104
							Layout.preferredHeight: 88
							iconSize: 22
							icon: "power"
							label: root.armed === "poweroff" ? "Again to shut down" : "Shut down"
							warn: root.armed === "poweroff"
							onClicked: root.power("poweroff")
						}
					}
				}
			}
		}
	}
}
