import QtQuick
import QtQuick.Effects
import Quickshell
import ".."

// NOTE: the vendored Untitled UI and iconsax svgs are drawn in white so colorization can tint them to any theme colour.
Image {
	id: root

	required property string name
	property color color: Theme.ink
	property int size: Theme.iconSize

	width: size
	height: size
	source: `file://${Quickshell.env("HOME")}/.local/share/dotfiles/icons/${name}.svg`
	sourceSize.width: size
	sourceSize.height: size
	layer.enabled: true
	layer.effect: MultiEffect {
		colorization: 1
		colorizationColor: root.color
	}
}
