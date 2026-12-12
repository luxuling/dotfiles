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
			list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
		else if (event.key === Qt.Key_Up || event.key === Qt.Key_K)
			list.currentIndex = Math.max(0, list.currentIndex - 1)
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
					entries.append({ entryId, kind, content: rest.join("\t") })
				}
				root.loaded = true
			}
		}
		// NOTE: 127 means cliphist is not installed.
		onExited: exitCode => root.missing = exitCode === 127
	}

	ListView {
		id: list

		anchors.fill: parent
		visible: entries.count > 0
		highlightFollowsCurrentItem: false
		spacing: 4
		clip: true
		boundsBehavior: Flickable.StopAtBounds
		model: entries

		onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

		delegate: Card {
			id: entry

			required property string entryId
			required property string kind
			required property string content
			required property int index
			readonly property bool image: kind === "image"
			readonly property bool hot: area.containsMouse || (root.keyboard && list.currentIndex === index)

			width: ListView.view.width
			height: image ? 64 : 28
			lit: entry.hot

			BarText {
				anchors.fill: parent
				anchors.leftMargin: 10
				anchors.rightMargin: 10
				visible: !entry.image
				verticalAlignment: Text.AlignVCenter
				text: entry.content
				font.pixelSize: 12
				font.weight: Font.Normal
				color: entry.hot ? Theme.ink : Theme.soft
			}

			Image {
				anchors.fill: parent
				anchors.margins: 6
				visible: entry.image
				source: entry.image ? "file://" + entry.content : ""
				sourceSize.height: 104
				fillMode: Image.PreserveAspectFit
				horizontalAlignment: Image.AlignLeft
				asynchronous: true
			}

			MouseArea {
				id: area

				anchors.fill: parent
				hoverEnabled: true
				cursorShape: Qt.PointingHandCursor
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
