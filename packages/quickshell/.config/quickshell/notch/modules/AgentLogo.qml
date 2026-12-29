import QtQuick
import ".."

Icon {
	required property string agent

	name: agent
	color: Theme.claude
	layer.enabled: agent === "claude"
}
