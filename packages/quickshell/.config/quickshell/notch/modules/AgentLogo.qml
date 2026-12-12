import QtQuick
import ".."

Icon {
	required property string agent

	name: agent === "codex" ? "openai" : agent
	color: Theme.claude
	layer.enabled: agent === "claude"
}
