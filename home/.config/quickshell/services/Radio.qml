// Airplane mode through rfkill (the user can write /dev/rfkill through
// logind's uaccess ACL, so no root or polkit is needed). `rfkill event`
// first lists every radio and then reports each change, so the state is live
// whoever flips it: this service, the panel, or `rfkill` in a terminal.
// Airplane mode means every wifi radio is soft-blocked: turning it on blocks
// everything, and bluetooth may be unblocked again afterwards (headphones on
// a plane) without leaving airplane mode, like a phone.
pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
	id: root

	// idx -> { type, soft, hard }; rfkill types: 1 wlan, 2 bluetooth
	property var radios: ({})
	readonly property var wifiRadios: Object.values(radios).filter(r => r.type === 1)
	readonly property var bluetoothRadios: Object.values(radios).filter(r => r.type === 2)
	readonly property bool airplane: wifiRadios.length > 0 && wifiRadios.every(r => r.soft || r.hard)
	readonly property bool bluetoothBlocked: bluetoothRadios.length > 0 && bluetoothRadios.some(r => r.soft)

	function setAirplane(on: bool): void {
		Quickshell.execDetached(["rfkill", on ? "block" : "unblock", "all"]);
		Osd.message(on ? "󰀝" : "󰀞", on ? "Airplane mode on" : "Airplane mode off");
	}

	function toggle(): void {
		setAirplane(!airplane);
	}

	// Lifts only the soft block; the adapter is then powered by BlueZ itself
	function unblockBluetooth(): void {
		Quickshell.execDetached(["rfkill", "unblock", "bluetooth"]);
	}

	Process {
		id: events

		running: true
		command: ["rfkill", "event"]
		stdout: SplitParser {
			onRead: line => {
				const m = line.match(/idx (\d+) type (\d+) op (\d+) soft (\d+) hard (\d+)/);
				if (!m)
					return;
				const next = Object.assign({}, root.radios);
				// op 1 is a radio going away (a USB dongle unplugged)
				if (m[3] === "1")
					delete next[m[1]];
				else
					next[m[1]] = {
						type: Number(m[2]),
						soft: m[4] === "1",
						hard: m[5] === "1"
					};
				root.radios = next;
			}
		}
		// rfkill event never exits on its own; restart it if it dies
		onRunningChanged: if (!running)
			restart.start()
	}

	Timer {
		id: restart

		interval: 2000
		onTriggered: events.running = true
	}
}
