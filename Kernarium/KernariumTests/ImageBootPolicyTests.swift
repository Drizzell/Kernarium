// SPDX-License-Identifier: GPL-2.0-or-later
import Foundation
import Testing
@testable import Kernarium

/// The policy that makes Kernarium boot an EROFS image by the image boot.
@MainActor
struct ImageBootPolicyTests {
    private let image = URL(fileURLWithPath: "/Documents/lindeck.erofs")

    @Test func readsEveryKey() throws {
        let text = "# LinDeck\ninit=/usr/lib/lindeck/init\n\ndata_layout=4\ndata_gib=64\n"
        let policy = try ImageBootPolicy.parse(text, image: image).get()
        #expect(policy.initPath == "/usr/lib/lindeck/init")
        #expect(policy.dataLayout == 4)
        #expect(policy.dataGiB == 64)
        #expect(policy.dataDisk.lastPathComponent == "lindeck-data.img")
        #expect(policy.dataDisk.deletingLastPathComponent() == image.deletingLastPathComponent())
    }

    @Test func defaultsTheLayoutAndCapacity() throws {
        let policy = try ImageBootPolicy.parse("init=/init", image: image).get()
        #expect(policy.dataLayout == 2)
        #expect(policy.dataGiB == 0)
    }

    @Test(arguments: [
        "",
        "data_layout=3",
        "init=relative/init",
        "init=/with space",
        "init=/a\"quote",
        "init=/init\ndata_layout=0",
        "init=/init\ndata_gib=8",
        "init=/init\ndata_gib=4096",
        "init=/init\nseed=/x",
        "init=/init\nno equals sign",
    ])
    func refusesMalformedPolicies(text: String) {
        #expect(throws: ImageBootPolicy.ParseError.self) {
            try ImageBootPolicy.parse(text, image: image).get()
        }
    }
}
