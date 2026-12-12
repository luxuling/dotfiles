import QtQuick
import Quickshell
import Quickshell.Io

Process {
	id: provider

	required property string agent
	required property string name
	property var limitsByGroup: null
	property bool finished: false

	readonly property string status: running || !finished ? "Loading usage…" : limitsByGroup === null ? "Usage unavailable" : "No quota reported"
	readonly property var displayRows: limitsByGroup?.length > 0
		? limitsByGroup.map(group => ({ agent, name: group.name, limits: group.limits }))
		: [{ agent, name, limits: [], status }]

	workingDirectory: Quickshell.env("HOME")
	environment: ({ PATH: Quickshell.env("PATH") + ":" + Quickshell.env("HOME") + "/.local/bin" })
	command: ["timeout", "--kill-after=2s", "18s", "python3", Quickshell.shellPath("agent-usage"), agent]
	stdout: StdioCollector { id: output }
	onExited: exitCode => {
		provider.limitsByGroup = exitCode === 0 ? JSON.parse(output.text) : null
		provider.finished = true
	}
}
