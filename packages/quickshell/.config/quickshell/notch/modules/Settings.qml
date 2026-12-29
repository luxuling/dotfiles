import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import ".."

// NOTE: the utils drawer opens on a tile menu, a tile either runs a tool or opens its own page.
Item {
	id: root

	readonly property string base: Quickshell.env("HOME") + "/.local/share/wallpapers"
	readonly property string link: Quickshell.env("HOME") + "/.config/hypr/wallpaper.jpg"
	property string current: ""
	// NOTE: "" is the tile menu.
	property string page: ""
	// NOTE: set while ALT+U or ALT+W holds the keyboard, then the open page takes the keys.
	property bool keyboard: false
	readonly property var tools: [
		{ name: "clipboard", icon: "clipboard-text" },
		{ name: "wallpaper", icon: "gallery" },
		{ name: "picker", icon: "colorfilter" },
		{ name: "help", icon: "keyboard" },
		{ name: "power", icon: "power" }
	]
	// NOTE: the tile the arrow keys are on.
	property int cursor: 0
	// NOTE: the notch folds the drawer down to this on the tile menu.
	readonly property int menuHeight: 44
	readonly property bool dragging: clipboard.dragging

	signal close

	function reset() {
		root.page = ""
		root.cursor = 0
	}

	function run(name) {
		if (name === "clipboard" || name === "wallpaper")
			root.page = name
		else if (name === "picker") {
			Quickshell.execDetached(["hyprpicker", "--a"])
			root.close()
		} else
			root.openModal(name)
	}

	function focusPage() {
		if (!root.keyboard)
			return

		if (root.page === "")
			menu.forceActiveFocus()
		else if (root.page === "clipboard")
			clipboard.focusList()
		else
			strip.forceActiveFocus()
	}

	function openModal(name) {
		Modal.show(name)
		root.close()
	}

	// NOTE: hyprpaper and hyprlock read ~/.config/hypr/wallpaper.jpg, so a pick repoints that link and tells hyprpaper.
	// hyprpaper only switches a monitor named in the call, an empty one is a silent no-op.
	function apply(name) {
		Quickshell.execDetached([
			"sh", "-c",
			"wall=$1; link=$2; shift 2; ln -sfn \"$wall\" \"$link\"; for mon; do hyprctl hyprpaper wallpaper \"$mon,$wall,cover\"; done",
			"sh", `${root.base}/${name}`, root.link,
			...Quickshell.screens.map(screen => screen.name)
		])
		root.current = name
	}

	onVisibleChanged: {
		if (visible)
			root.reset()
	}

	// NOTE: every screen has its own drawer, so the link is read again on each open in case another one changed it.
	onPageChanged: {
		if (page === "wallpaper")
			readCurrent.running = true
		else if (page === "clipboard")
			clipboard.refresh()
		root.focusPage()
	}

	onKeyboardChanged: root.focusPage()

	Process {
		id: readCurrent

		command: ["readlink", root.link]
		stdout: StdioCollector {
			onStreamFinished: {
				root.current = text.trim().split("/").pop()
				for (let index = 0; index < walls.count; index++) {
					if (walls.get(index, "fileName") === root.current)
						strip.currentIndex = index
				}
			}
		}
	}

	FolderListModel {
		id: walls

		folder: "file://" + root.base
		nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
		showDirs: false
		sortCaseSensitive: false
	}

	Row {
		id: menu

		anchors.top: parent.top
		anchors.horizontalCenter: parent.horizontalCenter
		visible: root.page === ""
		spacing: 8

		Keys.onPressed: event => {
			if (event.key === Qt.Key_Left || event.key === Qt.Key_H)
				root.cursor = Math.max(0, root.cursor - 1)
			else if (event.key === Qt.Key_Right || event.key === Qt.Key_L)
				root.cursor = Math.min(root.tools.length - 1, root.cursor + 1)
			else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
				root.run(root.tools[root.cursor].name)
			else if (event.key === Qt.Key_Escape)
				root.close()
			else
				return

			event.accepted = true
		}

		Repeater {
			model: root.tools

			Tile {
				required property var modelData
				required property int index

				width: 44
				height: 44
				icon: modelData.icon
				selected: root.keyboard && root.cursor === index
				onClicked: root.run(modelData.name)
			}
		}
	}

	ColumnLayout {
		anchors.fill: parent
		visible: root.page === "clipboard"
		spacing: Theme.innerGap

		PageHead {
			Layout.fillWidth: true
			onBack: root.reset()
			title: "clipboard"
			hint: root.keyboard ? "hjkl move  ·  enter copy  ·  backspace back" : "click to copy  ·  drag into an app"
		}

		Clipboard {
			id: clipboard

			keyboard: root.keyboard
			onBack: root.reset()
			onEscaped: root.close()

			Layout.fillWidth: true
			Layout.fillHeight: true
			onPicked: root.close()
		}
	}

	ColumnLayout {
		anchors.fill: parent
		visible: root.page === "wallpaper"
		spacing: Theme.innerGap

		PageHead {
			Layout.fillWidth: true
			onBack: root.reset()
			title: "wallpaper"
			hint: root.keyboard ? "←/→ move  ·  enter set  ·  backspace back" : ""
		}

		ListView {
			id: strip

			Layout.fillWidth: true
			Layout.fillHeight: true
			visible: walls.count > 0
			orientation: ListView.Horizontal
			spacing: 8
			clip: true
			boundsBehavior: Flickable.StopAtBounds
			highlightFollowsCurrentItem: false
			model: walls

			onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

			Keys.onPressed: event => {
				if (event.key === Qt.Key_Left || event.key === Qt.Key_H)
					strip.currentIndex = Math.max(0, strip.currentIndex - 1)
				else if (event.key === Qt.Key_Right || event.key === Qt.Key_L)
					strip.currentIndex = Math.min(strip.count - 1, strip.currentIndex + 1)
				else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
					root.apply(walls.get(strip.currentIndex, "fileName"))
					root.close()
				} else if (event.key === Qt.Key_Escape)
					root.close()
				else if (event.key === Qt.Key_Backspace)
					root.reset()
				else
					return

				event.accepted = true
			}

			delegate: Item {
				id: thumb

				required property string fileName
				required property url fileUrl
				required property int index
				readonly property bool active: fileName === root.current
				// NOTE: with the keyboard the border is the cursor, with the mouse it marks the current wallpaper.
				readonly property bool marked: root.keyboard ? ListView.isCurrentItem : active

				width: height * 16 / 9
				height: ListView.view.height

				Image {
					id: picture

					anchors.fill: parent
					anchors.margins: 3
					visible: false
					source: thumb.fileUrl
					sourceSize.width: 360
					fillMode: Image.PreserveAspectCrop
					asynchronous: true
				}

				Rectangle {
					id: mask

					anchors.fill: picture
					visible: false
					radius: 8
					layer.enabled: true
				}

				MultiEffect {
					anchors.fill: picture
					source: picture
					maskEnabled: true
					maskSource: mask
					maskThresholdMin: 0.5
					maskSpreadAtMin: 1
					opacity: thumb.active || thumb.marked || area.containsMouse ? 1 : 0.6
				}

				Rectangle {
					anchors.fill: parent
					radius: 10
					color: "transparent"
					border.width: 1
					border.color: thumb.marked ? Theme.ink : "transparent"
				}

				MouseArea {
					id: area

					anchors.fill: parent
					hoverEnabled: true
					cursorShape: Qt.PointingHandCursor
					onClicked: {
						strip.currentIndex = thumb.index
						root.apply(thumb.fileName)
					}
				}
			}
		}

		BarText {
			Layout.fillWidth: true
			Layout.fillHeight: true
			visible: walls.count === 0
			horizontalAlignment: Text.AlignHCenter
			verticalAlignment: Text.AlignVCenter
			text: "no wallpapers in ~/.local/share/wallpapers"
			font.pixelSize: 12
			color: Theme.muted
		}
	}
}
