import AmbientResetCore
import AppKit
import Combine
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var model: AppModel!
    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private let screenGlowController = ScreenGlowController()
    private var dashboardPreviewWindowController: NSWindowController?
    private var subscriptions = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let arguments = ProcessInfo.processInfo.arguments
        let smoke = arguments.first { $0.hasPrefix("--smoke-exit=") }
        let checkingGlow = arguments.contains("--self-check-glow")
        if smoke != nil || checkingGlow || arguments.contains("--reset-onboarding") || arguments.contains("--demo-now") {
            guard let defaults = UserDefaults(suiteName: "AmbientReset.Preview.\(UUID())") else {
                exit(EXIT_FAILURE)
            }
            model = AppModel(preferences: AppPreferences(defaults: defaults), startTimer: !checkingGlow)
        } else {
            model = AppModel()
        }
        configureStatusItem()
        configurePopover()
        observeMenuBarPresentation()
        observeScreenGlow()

        if let smoke {
            guard let seconds = Double(smoke.dropFirst("--smoke-exit=".count)),
                  (1...120).contains(seconds) else { exit(EXIT_FAILURE) }
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(seconds))
                if arguments.contains("--demo-now") {
                    guard self.model.activeCue == CueCatalog.firstRunBreathingDemo,
                          let phase = self.model.activePhase,
                          self.statusItem.button?.title == "  " + phase.title,
                          self.model.cueProgress > 0, !self.model.preferences.audioEnabled,
                          !self.popover.isShown else { exit(EXIT_FAILURE) }
                    self.model.skipActiveCue()
                    guard !self.model.isCueActive, self.model.completedToday == 0,
                          self.model.menuBarTitle.isEmpty else { exit(EXIT_FAILURE) }
                    print("First-run menu and skip: PASS")
                }
                NSApp.terminate(nil)
            }
        }

        if ProcessInfo.processInfo.arguments.contains("--open-popover") {
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(1))
                self?.showPopover()
            }
        }

        if ProcessInfo.processInfo.arguments.contains("--open-dashboard-window") {
            openDashboardPreview()
        }

        if ProcessInfo.processInfo.arguments.contains("--preview-glow") {
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(700))
                guard let self else { return }
                self.screenGlowController.preview(
                    isEnabled: self.model.preferences.screenGlowEnabled,
                    intensity: self.model.preferences.screenGlowIntensity,
                    palette: self.model.preferences.glowPalette
                )
            }
        }

        if ProcessInfo.processInfo.arguments.contains("--self-check-glow") {
            Task { @MainActor [weak self] in
                guard let self else { exit(EXIT_FAILURE) }
                let passed = await self.runScreenGlowSelfCheck()
                exit(passed ? EXIT_SUCCESS : EXIT_FAILURE)
            }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    private func configureStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }

        button.target = self
        button.action = #selector(togglePopover)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.imagePosition = .imageLeading
        button.imageScaling = .scaleProportionallyDown
        button.font = .systemFont(ofSize: 13, weight: .medium)
        button.toolTip = "Ambient Reset"
        button.setAccessibilityLabel("Ambient Reset")
    }

    private func configurePopover() {
        popover.behavior = .transient
        popover.animates = true
        popover.contentSize = AmbientStyle.panelSize
        let startsInSettings = ProcessInfo.processInfo.arguments.contains("--open-settings")
        popover.contentViewController = NSHostingController(
            rootView: DashboardView(model: model, startInSettings: startsInSettings)
        )
    }

    private func observeMenuBarPresentation() {
        Publishers.CombineLatest4(
            model.$menuBarTitle,
            model.$menuBarSymbol,
            model.$cueProgress,
            Publishers.CombineLatest(model.$activePhase, model.preferences.$glowPalette)
        )
            .receive(on: RunLoop.main)
            .sink { [weak self] presentation in
                self?.updateStatusItem(
                    title: presentation.0,
                    symbol: presentation.1,
                    progress: presentation.2,
                    phase: presentation.3.0,
                    palette: presentation.3.1
                )
            }
            .store(in: &subscriptions)
    }

    private func observeScreenGlow() {
        Publishers.CombineLatest4(
            model.$activeCue,
            model.$activePhase,
            model.preferences.$screenGlowEnabled,
            Publishers.CombineLatest(
                model.preferences.$screenGlowIntensity,
                model.preferences.$glowPalette
            )
        )
            .receive(on: RunLoop.main)
            .sink { [weak self] cue, phase, isEnabled, appearance in
                self?.screenGlowController.update(
                    cue: cue,
                    phase: phase,
                    isEnabled: isEnabled,
                    intensity: appearance.0,
                    palette: appearance.1
                )
            }
            .store(in: &subscriptions)

        model.$glowPreviewSequence
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.screenGlowController.preview(
                    isEnabled: self.model.preferences.screenGlowEnabled,
                    intensity: self.model.preferences.screenGlowIntensity,
                    palette: self.model.preferences.glowPalette
                )
            }
            .store(in: &subscriptions)

        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.screenGlowController.rebuildPanels() }
            .store(in: &subscriptions)
    }

    private func updateStatusItem(
        title: String,
        symbol: String,
        progress: Double,
        phase: CuePhase?,
        palette: GlowPalette
    ) {
        guard let button = statusItem.button else { return }
        let visibleTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let statusTitle = visibleTitle.isEmpty ? "" : "  \(visibleTitle)"
        if button.title != statusTitle { button.title = statusTitle }
        button.image = statusImage(symbol: symbol, progress: progress, phase: phase, palette: palette)
        button.setAccessibilityLabel(
            visibleTitle.isEmpty ? "Ambient Reset" : "Ambient Reset: \(visibleTitle)"
        )
    }

    @objc private func togglePopover() {
        popover.isShown ? popover.performClose(nil) : showPopover()
    }

    private func showPopover() {
        guard let button = statusItem.button else { return }
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    private func statusImage(
        symbol _: String,
        progress: Double,
        phase: CuePhase?,
        palette: GlowPalette
    ) -> NSImage? {
        let size = NSSize(width: 20, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            let color = AmbientStyle.phaseNSColor(for: phase?.role, palette: palette)
            let isActive = phase != nil
            let pulse = isActive ? 0.5 + 0.5 * sin(progress * .pi * 10) : 0.18
            let center = NSPoint(x: rect.midX, y: rect.midY)

            NSGraphicsContext.current?.saveGraphicsState()
            let shadow = NSShadow()
            shadow.shadowColor = color.withAlphaComponent(isActive ? 0.54 + 0.18 * pulse : 0.25)
            shadow.shadowBlurRadius = isActive ? 5 + 3 * pulse : 4
            shadow.set()
            color.withAlphaComponent(isActive ? 0.18 + 0.10 * pulse : 0.10).setFill()
            NSBezierPath(
                ovalIn: NSRect(x: center.x - 6.5, y: center.y - 6.5, width: 13, height: 13)
            ).fill()
            NSGraphicsContext.current?.restoreGraphicsState()

            color.withAlphaComponent(isActive ? 0.48 + 0.16 * pulse : 0.26).setFill()
            NSBezierPath(
                ovalIn: NSRect(x: center.x - 3.5, y: center.y - 3.5, width: 7, height: 7)
            ).fill()

            color.withAlphaComponent(isActive ? 0.94 : 0.60).setFill()
            NSBezierPath(
                ovalIn: NSRect(x: center.x - 1.8, y: center.y - 1.8, width: 3.6, height: 3.6)
            ).fill()
            return true
        }
        image.isTemplate = false
        return image
    }

    private func openDashboardPreview() {
        let startsInSettings = ProcessInfo.processInfo.arguments.contains("--open-settings")
        let controller = NSHostingController(
            rootView: DashboardView(model: model, startInSettings: startsInSettings)
        )
        let window = NSWindow(contentViewController: controller)
        window.title = "Ambient Reset"
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.appearance = NSAppearance(named: .aqua)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.setContentSize(AmbientStyle.panelSize)
        window.center()
        window.isReleasedWhenClosed = false
        window.initialFirstResponder = nil

        dashboardPreviewWindowController = NSWindowController(window: window)
        dashboardPreviewWindowController?.showWindow(nil)
        window.makeFirstResponder(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func runScreenGlowSelfCheck() async -> Bool {
        let suiteName = "AmbientReset.SelfCheck.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            print("Screen glow runtime check failed: preferences suite unavailable.")
            return false
        }
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let defaultPreferences = AppPreferences(defaults: defaults)
        guard defaultPreferences.screenGlowEnabled,
              defaultPreferences.screenGlowIntensity == .balanced,
              defaultPreferences.glowPalette == .arctic else {
            print("Screen glow runtime check failed: invalid defaults.")
            return false
        }

        defaults.set("invalid", forKey: "screenGlowIntensity")
        guard AppPreferences(defaults: defaults).screenGlowIntensity == .balanced else {
            print("Screen glow runtime check failed: invalid intensity did not fall back.")
            return false
        }

        defaults.set("invalid", forKey: "glowPalette")
        guard AppPreferences(defaults: defaults).glowPalette == .arctic else {
            print("Screen glow runtime check failed: invalid palette did not fall back.")
            return false
        }

        screenGlowController.preview(isEnabled: true, intensity: .balanced, palette: .arctic)
        var snapshot = screenGlowController.panelSafetySnapshot
        let expectedScreenCount = NSScreen.screens.count
        guard snapshot.count == expectedScreenCount,
              snapshot.visibleCount == expectedScreenCount,
              snapshot.allIgnoreMouseEvents,
              snapshot.allNonactivating,
              snapshot.allJoinSpaces,
              snapshot.allSupportFullScreen else {
            screenGlowController.cleanUpAfterSelfCheck()
            print("Screen glow runtime check failed: unsafe initial panel state.")
            return false
        }

        screenGlowController.rebuildPanels()
        snapshot = screenGlowController.panelSafetySnapshot
        guard snapshot.count == expectedScreenCount,
              snapshot.visibleCount == expectedScreenCount else {
            screenGlowController.cleanUpAfterSelfCheck()
            print("Screen glow runtime check failed: display rebuild mismatch.")
            return false
        }

        screenGlowController.update(
            cue: nil,
            phase: nil,
            isEnabled: false,
            intensity: .balanced,
            palette: .arctic
        )
        try? await Task.sleep(for: .seconds(1))
        let didHide = screenGlowController.panelSafetySnapshot.visibleCount == 0
        screenGlowController.cleanUpAfterSelfCheck()

        guard didHide else {
            print("Screen glow runtime check failed: panels remained visible.")
            return false
        }

        print("Screen glow runtime check: PASS")
        return true
    }
}

@main
enum AmbientResetMain {
    @MainActor
    static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        application.run()
    }
}
