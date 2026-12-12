import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import ".."
import "../time.js" as Time

// NOTE: the stats tmux2k used to show (cpu, cpu-temp, ram, bandwidth, uptime) plus root disk, read in one probe while the drawer is up.
ColumnLayout {
	id: root

	readonly property int interval: 2000

	property real cpu: 0
	property int temp: 0
	property real ramUsedKb: 0
	property real ramTotalKb: 1
	property real diskUsedKb: 0
	property real diskTotalKb: 1
	property real diskAvailableKb: 0
	property real downBps: 0
	property real upBps: 0
	property int uptimeSeconds: 0

	property var last: null
	// NOTE: the last 40 samples (80s) for the graphs, they keep across opens and only grow while the drawer is up.
	property var cpuHistory: []
	property var downHistory: []
	property var upHistory: []
	readonly property real netPeak: Math.max(65536, ...downHistory, ...upHistory)
	readonly property real ramFraction: ramUsedKb / ramTotalKb
	readonly property real diskFraction: diskUsedKb / Math.max(1, diskUsedKb + diskAvailableKb)

	spacing: Theme.innerGap

	Process {
		id: probe

		// ponytail: temp reads AMD k10temp only, swap the name (coretemp on Intel) for other CPUs.
		command: ["sh", "-c", "head -1 /proc/stat; cat /proc/meminfo /proc/net/dev /proc/uptime; for h in /sys/class/hwmon/*; do [ \"$(cat $h/name)\" = k10temp ] && echo temp $(cat $h/temp1_input); done; echo disk $(df -kP / | tail -1)"]
		stdout: StdioCollector {
			waitForEnd: true
			onStreamFinished: root.read(text)
		}
	}

	Timer {
		interval: root.interval
		running: root.visible
		repeat: true
		triggeredOnStart: true
		onTriggered: probe.running = true
	}

	function read(text) {
		const lines = text.split("\n")
		const cpuTimes = lines[0].trim().split(/\s+/).slice(1).map(Number)
		const idle = cpuTimes[3] + cpuTimes[4]
		const total = cpuTimes.reduce((sum, value) => sum + value, 0)

		let rx = 0
		let tx = 0
		for (const line of lines) {
			const net = /^\s*([^\s:]+):\s*(\d+)(?:\s+\d+){7}\s+(\d+)/.exec(line)
			if (net !== null && net[1] !== "lo") {
				rx += Number(net[2])
				tx += Number(net[3])
			}
		}

		const now = Date.now()
		// NOTE: rates need two samples, the first tick after opening only seeds them.
		if (last !== null) {
			const seconds = (now - last.at) / 1000
			cpu = 1 - (idle - last.idle) / Math.max(1, total - last.total)
			downBps = (rx - last.rx) / seconds
			upBps = (tx - last.tx) / seconds
			cpuHistory = [...cpuHistory, cpu].slice(-40)
			downHistory = [...downHistory, downBps].slice(-40)
			upHistory = [...upHistory, upBps].slice(-40)
		}
		last = { at: now, idle, total, rx, tx }

		ramTotalKb = Number(/MemTotal:\s+(\d+)/.exec(text)[1])
		ramUsedKb = ramTotalKb - Number(/MemAvailable:\s+(\d+)/.exec(text)[1])

		// NOTE: df -P columns are size, used, available. Its percent is used / (used + available), reserved blocks excluded.
		const diskMatch = /^disk \S+\s+(\d+)\s+(\d+)\s+(\d+)/m.exec(text)
		if (diskMatch !== null) {
			diskTotalKb = Number(diskMatch[1])
			diskUsedKb = Number(diskMatch[2])
			diskAvailableKb = Number(diskMatch[3])
		}

		const tempMatch = /^temp (\d+)/m.exec(text)
		temp = tempMatch === null ? 0 : Math.round(Number(tempMatch[1]) / 1000)

		const uptimeLine = lines.find(line => /^\d+\.\d+ \d+\.\d+$/.test(line.trim()))
		uptimeSeconds = uptimeLine === undefined ? 0 : Math.floor(parseFloat(uptimeLine))
	}

	function rate(bytesPerSecond) {
		if (bytesPerSecond >= 1048576)
			return `${(bytesPerSecond / 1048576).toFixed(1)} MB/s`

		return `${Math.round(bytesPerSecond / 1024)} KB/s`
	}

	function gib(kb, digits) {
		return (kb / 1048576).toFixed(digits)
	}

	// NOTE: a titled card, the header carries the reading and the body a graph or a meter.
	component Panel: Card {
		id: panel

		property string label
		property string icon
		property string value
		property string note
		default property alias body: content.data

		Layout.fillWidth: true
		Layout.fillHeight: true
		Layout.preferredWidth: 0
		radius: 12

		ColumnLayout {
			anchors.fill: parent
			anchors.margins: 12
			spacing: 8

			RowLayout {
				Layout.fillWidth: true
				spacing: 6

				Icon {
					name: panel.icon
					size: 14
					color: Theme.muted
				}

				BarText {
					Layout.fillWidth: true
					text: panel.label
					font.pixelSize: 11
					color: Theme.muted
				}

				BarText {
					visible: panel.note !== ""
					text: panel.note
					font.pixelSize: 11
					color: Theme.muted
				}

				BarText {
					text: panel.value
					font.pixelSize: 13
					color: Theme.ink
				}
			}

			Item {
				id: content

				Layout.fillWidth: true
				Layout.fillHeight: true
			}
		}
	}

	RowLayout {
		Layout.fillWidth: true
		Layout.fillHeight: true
		spacing: Theme.innerGap

		Panel {
			label: "cpu"
			icon: "cpu-chip-01"
			value: `${Math.round(root.cpu * 100)}%`
			note: root.temp > 0 ? `${root.temp}°C` : ""

			Sparkline {
				anchors.fill: parent
				values: root.cpuHistory
			}
		}

		Panel {
			label: "network"
			icon: "download-01"
			value: `↓ ${root.rate(root.downBps)}`
			note: `↑ ${root.rate(root.upBps)}`

			Sparkline {
				anchors.fill: parent
				values: root.upHistory
				max: root.netPeak
				color: Theme.muted
			}

			Sparkline {
				anchors.fill: parent
				values: root.downHistory
				max: root.netPeak
			}
		}
	}

	RowLayout {
		Layout.fillWidth: true
		Layout.fillHeight: true
		spacing: Theme.innerGap

		Panel {
			label: "ram"
			icon: "ram"
			value: `${Math.round(root.ramFraction * 100)}%`

			StatMeter {
				fraction: root.ramFraction
				detail: `${root.gib(root.ramUsedKb, 1)} of ${root.gib(root.ramTotalKb, 1)} GiB`
			}
		}

		Panel {
			label: "disk"
			icon: "driver"
			value: `${Math.round(root.diskFraction * 100)}%`

			StatMeter {
				fraction: root.diskFraction
				detail: `${root.gib(root.diskUsedKb, 0)} of ${root.gib(root.diskTotalKb, 0)} GiB`
			}
		}

		Panel {
			label: "uptime"
			icon: "hourglass-01"

			BarText {
				anchors.left: parent.left
				anchors.bottom: parent.bottom
				text: Time.span(Math.floor(root.uptimeSeconds / 60))
				font.pixelSize: 18
				color: Theme.ink
			}

			BarText {
				anchors.right: parent.right
				anchors.bottom: parent.bottom
				anchors.bottomMargin: 2
				visible: root.uptimeSeconds > 0
				text: "since " + Qt.formatTime(new Date(Date.now() - root.uptimeSeconds * 1000), "hh:mm")
				font.pixelSize: 11
				font.weight: Font.Normal
				color: Theme.muted
			}
		}
	}
}
