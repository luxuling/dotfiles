import QtQuick
import ".."

// NOTE: a block meter: lit blocks for the value, dim ones for the rest. The block count follows the width.
Item {
	id: root

	property real value: 0
	// NOTE: a slider passes its hover position here to light the blocks it would set, -1 shows none.
	property real preview: -1
	property color color: Theme.meter
	property int block: 5
	property int gap: 2

	readonly property int count: Math.max(1, Math.floor((width + gap) / (block + gap)))
	readonly property real blockWidth: (width - gap * (count - 1)) / count
	readonly property int lit: Math.round(Math.max(0, Math.min(1, value)) * count)
	readonly property int previewed: Math.round(Math.max(0, Math.min(1, preview)) * count)

	implicitHeight: 6

	Repeater {
		model: root.count

		Rectangle {
			required property int index

			// NOTE: snapped to whole pixels, so every gap renders the same width.
			x: Math.round(index * (root.blockWidth + root.gap))
			width: Math.round((index + 1) * (root.blockWidth + root.gap) - root.gap) - x
			height: root.height
			radius: 1
			color: index < root.lit ? root.color : index < root.previewed ? Qt.alpha(root.color, 0.35) : Theme.gutter
		}
	}
}
