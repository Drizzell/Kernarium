// SPDX-License-Identifier: GPL-2.0-or-later

import Foundation
import UIKit

/// The JIT for a Linux guest's userspace on the device: a debugger that serves
/// the runtime's request (StikDebug's script, attached as Kernarium starts)
/// prepares the executable memory, and the run then states the JIT engine.
/// Without such a debugger nothing is asked of the runtime, whose request
/// would stop in a debugger that does not serve it, and the guest runs on the
/// gadget engine.
nonisolated enum DebuggerJIT {
    /// On the run's thread, after the runtime is selected and before the run:
    /// the engine the boot request states (`use_jit`). The debugger takes
    /// seconds, so never on the main thread.
    static func engine(guestMemoryMiB: UInt32, vCPUCount: UInt32) -> UInt32 {
        guard kernarium_runtime_loader_debugger_attached() != 0 else {
            return UInt32(KERNARIUM_RUNTIME_ENGINE_UNSTATED)
        }
        let answer = kernarium_runtime_loader_prepare_jit(1, guestMemoryMiB, vCPUCount)
        let ready = answer == Int32(KERNARIUM_RUNTIME_JIT_READY)
        print("Kernarium: JIT preparation answered \(answer)")
        announce(ready ? "JIT is on." : "JIT could not be turned on (\(answer)).")
        return UInt32(ready ? KERNARIUM_RUNTIME_ENGINE_JIT : KERNARIUM_RUNTIME_ENGINE_GADGETS)
    }

    /// VoiceOver says the outcome, which nothing on the screen shows.
    private static func announce(_ text: String) {
        Task { @MainActor in
            UIAccessibility.post(notification: .announcement, argument: text)
        }
    }
}
