import SwiftUI

/// Keeps a private, named file available for the lifetime of the native share activity.
final class SharedFile: Identifiable {
    let url: URL

    init(name: String, bytes: Data) throws {
        guard !name.isEmpty, name != ".", name != "..", !name.contains("/"), !name.contains("\0") else {
            throw CocoaError(.fileWriteInvalidFileName)
        }
        let directory = FileManager.default.temporaryDirectory.appending(path: "FolikText-Share-\(UUID())", directoryHint: .isDirectory)
        let url = directory.appending(component: name, directoryHint: .notDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false,
                                                attributes: [.posixPermissions: 0o700])
        do { try bytes.write(to: url, options: .atomic) }
        catch {
            try? FileManager.default.removeItem(at: directory)
            throw error
        }
        self.url = url
    }

    deinit { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
}

struct FileActivitySheet: UIViewControllerRepresentable {
    let file: SharedFile

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [file.url], applicationActivities: nil)
        // Keep the URL valid even if SwiftUI drops its sheet state before an activity finishes.
        controller.completionWithItemsHandler = { [file] _, _, _, _ in withExtendedLifetime(file) {} }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
