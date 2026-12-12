import QtQuick
import ".."

// NOTE: a filled line graph of the last samples, newest on the right. Values are scaled against max.
Canvas {
	id: root

	property var values: []
	property real max: 1
	property color color: Theme.ink
	property int slots: 40

	onValuesChanged: requestPaint()
	onMaxChanged: requestPaint()
	onWidthChanged: requestPaint()
	onHeightChanged: requestPaint()

	onPaint: {
		const ctx = getContext("2d")
		ctx.reset()
		if (values.length < 2)
			return

		const step = width / (slots - 1)
		const left = width - (values.length - 1) * step
		const y = value => height - 1 - Math.min(1, value / Math.max(max, 1e-9)) * (height - 2)

		ctx.beginPath()
		values.forEach((value, index) => index === 0 ? ctx.moveTo(left, y(value)) : ctx.lineTo(left + index * step, y(value)))
		ctx.lineWidth = 1.5
		ctx.lineJoin = "round"
		ctx.strokeStyle = root.color
		ctx.stroke()

		ctx.lineTo(width, height)
		ctx.lineTo(left, height)
		ctx.closePath()
		const fill = ctx.createLinearGradient(0, 0, 0, height)
		fill.addColorStop(0, Qt.alpha(root.color, 0.18))
		fill.addColorStop(1, Qt.alpha(root.color, 0))
		ctx.fillStyle = fill
		ctx.fill()
	}
}
