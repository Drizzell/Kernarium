// SPDX-License-Identifier: GPL-2.0-or-later

import Foundation

/// The Files app lists an application's folder (On My iPhone, Kernarium) only
/// once Documents holds something, and Kernarium writes nothing there itself:
/// a short note makes the folder appear for the first image to be copied in.
/// The image picker offers only images and guest bundles, never the note.
nonisolated enum DocumentsFolder {
    static let noteName = "Kernarium.txt"
    static let note = """
        Copy Linux images (.erofs) here, each with its .imageboot policy if it has one, \
        then choose the image in Kernarium's settings (Storage, Root filesystem).
        Sem zkopírujte obrazy Linuxu (.erofs), u každého i jeho soubor .imageboot, pokud ho má, \
        a pak obraz vyberte v nastavení Kernaria (Storage, Root filesystem).

        """

    static func ensureVisible(
        in directory: URL = RootfsImage.documentsDirectory,
        fileManager: FileManager = .default
    ) {
        let url = directory.appendingPathComponent(noteName)
        guard !fileManager.fileExists(atPath: url.path) else { return }
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        try? note.write(to: url, atomically: true, encoding: .utf8)
    }
}
