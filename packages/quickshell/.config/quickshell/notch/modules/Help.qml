import QtQuick
import QtQuick.Layouts
import ".."

// NOTE: a copy of the binds in hypr/hyprland.lua, edit both together.
Flickable {
	id: root

	readonly property var binds: [
		["Alt Enter", "terminal"],
		["Alt Space", "app launcher"],
		["Alt E", "file manager"],
		["Alt T", "project picker"],
		["Alt U", "utils menu"],
		["Alt C", "clipboard"],
		["Alt W", "wallpaper"],
		["Alt ⇧ C", "color picker"],
		["Alt /", "keybinds"],
		["Alt ⇧ E", "power menu"],
		["Alt N", "notifications"],
		["Alt A", "agents"],
		["Alt ⇧ A", "away mode (phone)"],
		["Alt D", "calendar & weather"],
		["Alt B", "media player"],
		["Alt R", "reminders"],
		["Alt I", "system stats"],
		["Alt O", "sound"],
		["Alt Q", "close window"],
		["Alt V", "float window"],
		["Alt P", "pseudo tile"],
		["Alt ⇧ J", "toggle split"],
		["Alt H J K L", "move focus"],
		["Alt Ctrl H J K L", "resize window"],
		["Alt Tab", "float ⇄ tiled"],
		["Alt 1-0", "go to workspace"],
		["Alt ⇧ 1-0", "move to workspace"],
		["Alt S", "scratchpad"],
		["Alt ⇧ S", "move to scratchpad"],
		["Alt scroll", "next workspace"],
		["Alt LMB / RMB", "drag / resize"],
		["Print", "screenshot region"],
		["Alt Ctrl R", "record screen"],
		["Alt ⇧ L", "lock screen"],
		["Alt ⇧ R", "restart notch"],
		["Alt ⇧ N", "start notch"],
		["Alt M", "exit Hyprland"],
		["Volume keys", "volume · mute · mic"],
		["Brightness keys", "screen brightness"],
		["Media keys", "play · next · previous"]
	]

	contentHeight: grid.implicitHeight
	clip: true
	boundsBehavior: Flickable.StopAtBounds

	GridLayout {
		id: grid

		width: root.width
		columns: 2
		columnSpacing: 32
		rowSpacing: 6

		Repeater {
			model: root.binds

			RowLayout {
				required property var modelData

				Layout.fillWidth: true
				Layout.preferredWidth: 0
				spacing: 8

				BarText {
					Layout.preferredWidth: 120
					text: modelData[0]
					font.pixelSize: 12
					color: Theme.ink
				}

				BarText {
					Layout.fillWidth: true
					text: modelData[1]
					font.pixelSize: 12
					font.weight: Font.Normal
					color: Theme.muted
				}
			}
		}
	}
}
