import AppKit
import Combine
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings = SettingsStore()
    private let loginItem = LoginItem()
    private let promptWindow = PromptWindowController()
    private var picker = SentencePicker()

    private var statusItem: NSStatusItem?
    private let pauseItem = NSMenuItem(title: "Pause", action: #selector(togglePause), keyEquivalent: "p")
    private let pauseHourItem = NSMenuItem(title: "Pause for 1 Hour", action: #selector(pauseForOneHour), keyEquivalent: "")

    private var settingsWindow: NSWindow?
    private var promptTimer: Timer?
    private var resumeTimer: Timer?
    private var pauseState = PauseState.running
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        setUpMenuBar()
        updatePauseState(.running)
        showScheduledPrompt()

        settings.$frequency
            .dropFirst()
            .removeDuplicates()
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in self?.schedulePrompts() }
            .store(in: &cancellables)

        // Timers stand still during sleep, so check a timed pause again on wake.
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self, case .pausedUntil = self.pauseState else { return }
                self.updatePauseState(self.pauseState)
            }
            .store(in: &cancellables)
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        // The user may have just changed the login item in System Settings.
        loginItem.refresh()
    }

    // MARK: - Menu bar

    private func setUpMenuBar() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Show One Now", action: #selector(showPromptNow), keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(pauseItem)
        menu.addItem(pauseHourItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Settings…", action: #selector(showSettings), keyEquivalent: ","))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Behave", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        // The app's own items need a target. Quit goes to the application through the responder chain.
        for item in menu.items where item.action != #selector(NSApplication.terminate(_:)) {
            item.target = self
        }

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem?.menu = menu
    }

    private func updateMenuBar() {
        switch pauseState {
        case .running:
            pauseItem.title = "Pause"
        case .paused:
            pauseItem.title = "Resume"
        case .pausedUntil(let end):
            pauseItem.title = "Resume (Paused Until \(end.formatted(date: .omitted, time: .shortened)))"
        }
        pauseHourItem.isHidden = pauseState.isPaused

        statusItem?.button?.image = NSImage(
            systemSymbolName: pauseState.isPaused ? "bell.slash.fill" : "bell.fill",
            accessibilityDescription: pauseState.isPaused ? "Behave, paused" : "Behave"
        )
    }

    // MARK: - Pausing

    @objc private func togglePause() {
        updatePauseState(pauseState.isPaused ? .running : .paused)
    }

    @objc private func pauseForOneHour() {
        updatePauseState(.pausedUntil(Date().addingTimeInterval(60 * 60)))
    }

    private func updatePauseState(_ newState: PauseState) {
        pauseState = newState.resolved(at: Date())

        resumeTimer?.invalidate()
        resumeTimer = nil
        if case .pausedUntil(let end) = pauseState {
            resumeTimer = makeTimer(after: end.timeIntervalSinceNow, repeats: false) { [weak self] in
                self?.updatePauseState(.running)
            }
        }

        schedulePrompts()
        updateMenuBar()
    }

    // MARK: - Prompts

    /// Restarts the countdown, or stops it while paused.
    private func schedulePrompts() {
        promptTimer?.invalidate()
        promptTimer = nil
        guard !pauseState.isPaused else { return }
        promptTimer = makeTimer(after: settings.frequency * 60, repeats: true) { [weak self] in
            self?.showScheduledPrompt()
        }
    }

    /// Runs in the common modes, so an open menu does not hold the timer back.
    private func makeTimer(after interval: TimeInterval, repeats: Bool, action: @escaping @MainActor () -> Void) -> Timer {
        let timer = Timer(timeInterval: max(interval, 0), repeats: repeats) { _ in
            MainActor.assumeIsolated { action() }
        }
        RunLoop.main.add(timer, forMode: .common)
        return timer
    }

    private func showScheduledPrompt() {
        if settings.isQuiet(at: Date()) { return }
        if settings.skipWhenAway && UserPresence.isAway { return }
        if settings.hideWhenPresenting && UserPresence.isMirroringDisplays { return }
        showPromptNow()
    }

    @objc private func showPromptNow() {
        promptWindow.show(picker.next(from: settings.activeSentences), settings: settings)
    }

    // MARK: - Settings

    @objc func showSettings() {
        loginItem.refresh()

        if settingsWindow == nil {
            let view = SettingsView(settings: settings, loginItem: loginItem) { [weak self] in
                self?.showPromptNow()
            }
            let window = NSWindow(contentViewController: NSHostingController(rootView: view))
            window.title = "Behave Settings"
            window.styleMask = [.titled, .closable, .miniaturizable]
            // The window is kept and shown again, so closing it must not release it.
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }

        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
}
