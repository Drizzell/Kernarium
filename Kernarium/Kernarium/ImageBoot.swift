// SPDX-License-Identifier: GPL-2.0-or-later

import Foundation

/// An EROFS image that brings its own init and persistent storage, booted in
/// the runtime's image shape (Kernarium/README.md, Image boot) instead of under
/// the disposable overlay.
///
/// An image is booted so when a policy file sits beside it in Documents:
/// `NAME.erofs` and `NAME.imageboot`. The policy is lines of `key=value`
/// (blank lines and lines starting with `#` are skipped):
///
/// - `init`: the image's init, an absolute path inside it (required);
/// - `data_layout`: the image's data layout number (default 2);
/// - `data_gib`: the data disk's capacity in GiB, 16 through 2048
///   (default 0, the runtime's own default).
///
/// The data disk is `NAME-data.img` beside the image. The runtime creates it
/// on the first start and never formats it; the image's init does.
nonisolated struct ImageBootPolicy: Equatable, Sendable {
    static let policyExtension = "imageboot"
    static let dataDiskSuffix = "-data.img"

    let image: URL
    let initPath: String
    let dataLayout: UInt32
    let dataGiB: UInt32
    var dataDisk: URL {
        image.deletingLastPathComponent()
            .appendingPathComponent(image.deletingPathExtension().lastPathComponent + Self.dataDiskSuffix)
    }

    /// The policy beside `image`, nil when there is none. A policy that is
    /// there but malformed is reported in `error`, and nil is returned with
    /// it, so the image is not booted the other way by mistake.
    static func load(for image: URL, error: inout String?) -> ImageBootPolicy? {
        guard image.pathExtension.lowercased() == "erofs" else { return nil }
        let policyURL = image.deletingPathExtension().appendingPathExtension(policyExtension)
        guard let text = try? String(contentsOf: policyURL, encoding: .utf8) else { return nil }
        switch parse(text, image: image) {
        case let .success(policy):
            return policy
        case let .failure(reason):
            error = "\(policyURL.lastPathComponent): \(reason.message)"
            return nil
        }
    }

    struct ParseError: Error, Equatable {
        let message: String
    }

    static func parse(_ text: String, image: URL) -> Result<ImageBootPolicy, ParseError> {
        var initPath: String?
        var dataLayout: UInt32 = 2
        var dataGiB: UInt32 = 0
        for rawLine in text.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            guard let equals = line.firstIndex(of: "=") else {
                return .failure(ParseError(message: "a line without '=': \(line)"))
            }
            let key = line[..<equals].trimmingCharacters(in: .whitespaces)
            let value = line[line.index(after: equals)...].trimmingCharacters(in: .whitespaces)
            switch key {
            case "init":
                // The runtime's own rule: absolute, printable ASCII without
                // spaces or quotes, at most 255 bytes (KernariumImageBoot.hpp).
                let plain = value.hasPrefix("/") && value.utf8.count <= 255
                    && value.utf8.allSatisfy { $0 > 0x20 && $0 < 0x7f && $0 != 0x22 }
                guard plain else { return .failure(ParseError(message: "init must be an absolute path without spaces or quotes")) }
                initPath = value
            case "data_layout":
                guard let number = UInt32(value), number > 0 else {
                    return .failure(ParseError(message: "data_layout must be a positive number"))
                }
                dataLayout = number
            case "data_gib":
                guard let number = UInt32(value), number == 0 || (16...2048).contains(number) else {
                    return .failure(ParseError(message: "data_gib must be 0 or 16 through 2048"))
                }
                dataGiB = number
            default:
                return .failure(ParseError(message: "unknown key \(key)"))
            }
        }
        guard let initPath else { return .failure(ParseError(message: "init is missing")) }
        return .success(ImageBootPolicy(image: image, initPath: initPath, dataLayout: dataLayout, dataGiB: dataGiB))
    }
}
