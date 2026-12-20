// SPDX-License-Identifier: GPL-2.0-or-later

import Foundation

/// A Linux guest's SSH server, reachable from a computer on the USB cable:
/// the device's loopback port 2222 (which usbmux forwards from the computer)
/// goes to the guest's port 22. The forward listens on loopback only, never
/// on the network, and only while the guest runs.
nonisolated enum SSHForward {
    static let id: UInt64 = 1
    static let hostPort: UInt16 = 2222
    static let guestPort: UInt16 = 22

    /// After the runtime is selected, before the run: the runtime keeps the
    /// forward and opens it as the guest starts.
    static func apply() {
        var forward = kernarium_runtime_port_forward(
            id: id, host_port: hostPort, guest_port: guestPort,
            protocols: UInt8(KERNARIUM_RUNTIME_PORT_FORWARD_TCP),
            enabled: 1, external: 0)
        var detail = kernarium_runtime_port_forward_state()
        let added = kernarium_runtime_loader_set_port_forwards(nil, &forward, &detail)
        // A later run in the same process finds the forward kept.
        if added != 0 && added != -EEXIST {
            print("Kernarium: the SSH forward was refused: \(added)")
        }
        let enabled = kernarium_runtime_loader_enable_port_forwarding(1)
        if enabled != 0 {
            print("Kernarium: port forwarding was not enabled: \(enabled)")
        }
    }
}
