import UIKit
import UniformTypeIdentifiers

/// The share sheet's PhotoWagon: copies the shared images into the app group, then opens the app.
final class ShareViewController: UIViewController {
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        Task { await receive() }
    }

    private func receive() async {
        let providers = (extensionContext?.inputItems as? [NSExtensionItem] ?? []).flatMap { $0.attachments ?? [] }
        var copied = 0
        if let folder = SharedInbox.folder {
            for p in providers {
                if (try? await Self.copy(p, to: folder)) != nil { copied += 1 }
            }
        }
        guard copied > 0 else {
            extensionContext?.cancelRequest(withError: CocoaError(.fileReadUnknown))
            return
        }
        openApp()
        extensionContext?.completeRequest(returningItems: nil)
    }

    /// The provider's image file, in its own format (a raw stays raw).
    private static func copy(_ p: NSItemProvider, to folder: URL) async throws {
        guard let type = p.registeredTypeIdentifiers.first(where: { UTType($0)?.conforms(to: .image) == true }) else {
            throw CocoaError(.fileReadUnsupportedScheme)
        }
        let ext = UTType(type)?.preferredFilenameExtension ?? "jpg"
        let name = (p.suggestedName.map { ($0 as NSString).deletingPathExtension } ?? "Photo") + "." + ext
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, Error>) in
            // The file is only there until this returns.
            _ = p.loadFileRepresentation(forTypeIdentifier: type) { url, error in
                done.resume(with: Result {
                    guard let url else { throw error ?? CocoaError(.fileReadUnknown) }
                    try SharedInbox.add(url, name: name, to: folder)
                })
            }
        }
    }

    /// Extensions can't reach UIApplication.shared; the responder chain can.
    private func openApp() {
        var r: UIResponder? = self
        while let next = r {
            if let app = next as? UIApplication {
                app.open(SharedInbox.openURL, options: [:], completionHandler: nil)
                return
            }
            r = next.next
        }
    }
}
