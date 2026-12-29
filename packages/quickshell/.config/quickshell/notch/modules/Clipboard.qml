import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// NOTE: cliphist keeps the history, a pick decodes the entry back into the clipboard so it can be pasted again.
Item {
	id: root

	property bool missing: false
	property bool loaded: false
	property bool keyboard: false
	// NOTE: the notch stays open while a box is dragged out of it.
	property bool dragging: false

	signal picked
	signal back
	signal escaped

	function refresh() {
		history.running = true
	}

	function focusList() {
		list.currentIndex = 0
		root.forceActiveFocus()
	}

	function copy(id) {
		Quickshell.execDetached(["bash", "-c", "cliphist decode \"$1\" | wl-copy", "bash", id])
		root.picked()
	}

	Keys.onPressed: event => {
		if (event.key === Qt.Key_Down || event.key === Qt.Key_J)
			list.moveCurrentIndexDown()
		else if (event.key === Qt.Key_Up || event.key === Qt.Key_K)
			list.moveCurrentIndexUp()
		else if (event.key === Qt.Key_Left || event.key === Qt.Key_H)
			list.moveCurrentIndexLeft()
		else if (event.key === Qt.Key_Right || event.key === Qt.Key_L)
			list.moveCurrentIndexRight()
		else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && list.count > 0)
			root.copy(entries.get(list.currentIndex).entryId)
		else if (event.key === Qt.Key_Backspace)
			root.back()
		else if (event.key === Qt.Key_Escape)
			root.escaped()
		else
			return

		event.accepted = true
	}

	ListModel {
		id: entries
	}

	Process {
		id: history

		command: ["bash", Quickshell.shellPath("clip-history")]
		stdout: StdioCollector {
			onStreamFinished: {
				entries.clear()
				for (const line of text.split("\n")) {
					if (line === "")
						continue

					const [entryId, kind, ...rest] = line.split("\t")
					const file = rest.pop()
					entries.append({ entryId, kind, content: rest.join("\t"), file })
				}
				root.loaded = true
			}
		}
		// NOTE: 127 means cliphist is not installed.
		onExited: exitCode => root.missing = exitCode === 127
	}

	GridView {
		id: list

		readonly property int columns: Math.max(2, Math.floor(width / 140))

		anchors.fill: parent
		visible: entries.count > 0
		highlightFollowsCurrentItem: false
		cellWidth: width / columns
		cellHeight: 72
		clip: true
		boundsBehavior: Flickable.StopAtBounds
		model: entries

		onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)

		// NOTE: a box drags out of the notch into any app, an image as its decoded file, text as the full entry.
		delegate: Item {
			id: entry

			required property string entryId
			required property string kind
			required property string content
			required property string file
			required property int index
			readonly property bool image: kind === "image"
			readonly property bool hot: area.containsMouse || (root.keyboard && list.currentIndex === index)
			property string full: ""
			property url snapshot: ""

			width: GridView.view.cellWidth
			height: GridView.view.cellHeight

			Drag.active: area.drag.active
			Drag.dragType: Drag.Automatic
			Drag.supportedActions: Qt.CopyAction
			// NOTE: the drag shows a snapshot of the card, grabbed on press, so the image follows the cursor at card size.
			Drag.imageSource: snapshot
			Drag.hotSpot: Qt.point(area.mouseX, area.mouseY)
			Drag.mimeData: image ? { "text/uri-list": "file://" + file + "\r\n" } : { "text/plain": full }
			Drag.onDragStarted: root.dragging = true
			Drag.onDragFinished: dropAction => {
				root.dragging = false
				if (dropAction !== Qt.IgnoreAction)
					root.picked()
			}

			FileView {
				id: decoded

				blockLoading: true
			}

			Item {
				id: dragProxy
			}

			Card {
				id: card

				anchors.fill: parent
				anchors.margins: 3
				lit: entry.hot
				border.width: 1
				border.color: Qt.alpha(Theme.ink, entry.hot ? 0.12 : 0.06)

				BarText {
					anchors.fill: parent
					anchors.margins: 8
					visible: !entry.image
					text: entry.content
					wrapMode: Text.Wrap
					maximumLineCount: 3
					font.pixelSize: 11
					font.weight: Font.Normal
					color: entry.hot ? Theme.ink : Theme.soft
				}

				Image {
					anchors.fill: parent
					anchors.margins: 6
					visible: entry.image
					source: entry.image ? "file://" + entry.file : ""
					sourceSize.height: 120
					fillMode: Image.PreserveAspectFit
					asynchronous: true
				}
			}

			MouseArea {
				id: area

				anchors.fill: parent
				hoverEnabled: true
				cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
				drag.target: dragProxy
				onPressed: {
					card.grabToImage(result => entry.snapshot = result.url)
					if (entry.image || entry.full !== "")
						return

					decoded.path = entry.file
					entry.full = decoded.text()
				}
				onClicked: root.copy(entry.entryId)
			}
		}
	}

	BarText {
		anchors.fill: parent
		visible: root.loaded && entries.count === 0
		horizontalAlignment: Text.AlignHCenter
		verticalAlignment: Text.AlignVCenter
		text: root.missing ? "install cliphist, then log in again" : "nothing copied yet"
		font.pixelSize: 12
		color: Theme.muted
	}
}
