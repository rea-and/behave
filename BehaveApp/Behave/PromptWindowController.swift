import AppKit
import SwiftUI

/// Shows a sentence on top of other windows without taking focus or clicks.
@MainActor
final class PromptWindowController {
    private static let margin: CGFloat = 20

    private lazy var panel: NSPanel = {
        let panel = NSPanel(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.isReleasedWhenClosed = false
        return panel
    }()
    private var hideTask: DispatchWorkItem?

    func show(_ sentence: String, settings: SettingsStore) {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let area = screen.visibleFrame.insetBy(dx: Self.margin, dy: Self.margin)

        let view = SentenceView(sentence: sentence, color: settings.color)
        let size = NSHostingController(rootView: view).sizeThatFits(in: CGSize(
            width: min(SentenceView.maxWidth, area.width),
            height: area.height
        ))
        let host = NSHostingView(rootView: view)
        // The frame is set below. By default the hosting view would resize the panel by itself.
        host.sizingOptions = []
        panel.contentView = host
        panel.setFrame(
            CGRect(origin: settings.position.origin(for: size, in: area), size: size),
            display: true
        )
        // Asks capture apps to leave the prompt out. Not all of them respect it.
        panel.sharingType = settings.hideWhenPresenting ? .none : .readOnly
        panel.orderFrontRegardless()
        panel.invalidateShadow()

        hideTask?.cancel()
        let task = DispatchWorkItem { [weak self] in self?.panel.orderOut(nil) }
        hideTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + settings.duration, execute: task)
    }
}
