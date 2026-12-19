// SPDX-License-Identifier: GPL-2.0-or-later

import Foundation
import GuestHostCore

/// The guest's hardware keyboard while a Linux or Android run goes on.
///
/// The runtime gives the guest the keyboard from boot, unplugged. Kernarium
/// plugs it for the whole run, whether or not iOS reports a keyboard, so that
/// the first key a person presses reaches the guest: a screen reader in the
/// guest is the only feedback a person who cannot see the display has, and it
/// needs every key, modifiers included. The keys go by position (HID usages),
/// which the guest maps with its own layout. The system pointer stays the
/// touchscreen's: Kernarium plugs no mouse.
@MainActor
final class HardwareKeyboard: GuestHardwareSink {
    static let shared = HardwareKeyboard()

    /// What the guest view hands its keys to.
    let input = GuestHardwareInput()

    private let runtime: any HardwareInputRuntime
    private var running = false
    /// What the runtime was asked and took.
    private var plugged = false

    init(runtime: (any HardwareInputRuntime)? = nil) {
        self.runtime = runtime ?? LoaderHardwareInputRuntime()
        input.sink = self
        self.runtime.setStatusHandler { [weak self] status, on in
            self?.guestSaid(status, on)
        }
    }

    /// The run has started and its devices exist (`running`), and the guest is
    /// in front (`foreground`). Leaving the front lifts every key that is down.
    func update(running: Bool, foreground: Bool) {
        if self.running != running {
            self.running = running
            if !running {
                // The runtime forgets what it was asked when the run ends.
                plugged = false
            }
        }
        input.isActive = running && foreground
        plugIfNeeded()
    }

    /// The guest restarted itself: the keys it was sent are gone with it and
    /// its Caps Lock starts off. The runtime plugs the keyboard into the next
    /// boot as it was.
    func guestRestarted() {
        input.releaseAll()
        input.keyboardPlugged()
    }

    private func plugIfNeeded() {
        guard running, !plugged else { return }
        // The runtime takes the request only once the run's devices exist; a
        // refusal is asked again on the next update or key.
        if runtime.setConnected(.keyboard, true) {
            plugged = true
            input.keyboardPlugged()
        }
    }

    private func guestSaid(_ status: HardwareInputStatus, _ on: Bool) {
        guard running else { return }
        if status == .capsLock { input.androidCapsLock(lit: on) }
    }

    // MARK: GuestHardwareSink

    func hardwareKeyboardUsed() {
        plugIfNeeded()
    }

    func hardwareKey(usage: UInt32, pressed: Bool) {
        // Keys sent before the guest registered the keyboard wait in the
        // runtime (darwin/device/input/README.md, Connected state).
        guard plugged else { return }
        runtime.sendKey(usage: usage, pressed: pressed)
    }

    func hardwarePointerUsed() {}

    func hardwarePointer(_ report: PointerReport) {}

    func hardwareMouse(dx: Int32, dy: Int32, buttons: UInt32, wheel: Int32, horizontalWheel: Int32) {}
}
