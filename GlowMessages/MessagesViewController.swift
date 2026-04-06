import GlowShared
import UIKit
import Messages
import SwiftUI

class MessagesViewController: MSMessagesAppViewController {
    private var hostingController: UIHostingController<GlowMessagesView>?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        embedMessagesView()
    }

    override func willTransition(to presentationStyle: MSMessagesAppPresentationStyle) {
        super.willTransition(to: presentationStyle)
        hostingController?.rootView = GlowMessagesView(
            presentationStyle: presentationStyle,
            onSendSticker: { [weak self] url in self?.sendSticker(at: url) },
            onRequestExpand: { [weak self] in self?.requestPresentationStyle(.expanded) },
            onRequestCompact: { [weak self] in self?.requestPresentationStyle(.compact) }
        )
    }

    private func embedMessagesView() {
        let rootView = GlowMessagesView(
            presentationStyle: presentationStyle,
            onSendSticker: { [weak self] url in self?.sendSticker(at: url) },
            onRequestExpand: { [weak self] in self?.requestPresentationStyle(.expanded) },
            onRequestCompact: { [weak self] in self?.requestPresentationStyle(.compact) }
        )
        let hc = UIHostingController(rootView: rootView)
        hc.view.backgroundColor = .clear
        addChild(hc)
        view.addSubview(hc.view)
        hc.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            hc.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hc.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hc.view.topAnchor.constraint(equalTo: view.topAnchor),
            hc.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        hc.didMove(toParent: self)
        hostingController = hc
    }

    private func sendSticker(at url: URL) {
        guard let conversation = activeConversation else { return }
        do {
            let sticker = try MSSticker(contentsOfFileURL: url, localizedDescription: "Glow 3D emoji")
            conversation.insert(sticker) { error in
                if let error { print("Sticker insert error: \(error)") }
            }
        } catch {
            print("Sticker creation error: \(error)")
        }
    }
}
