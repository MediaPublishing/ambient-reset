import AmbientResetCore
import AppKit
import SwiftUI

@MainActor
private final class ScreenGlowState: ObservableObject {
    @Published var phase: CuePhase?
    @Published var intensity: ScreenGlowIntensity = .balanced
    @Published var palette: GlowPalette = .arctic
    @Published var visibility = 0.0
    @Published var arrivalBoost = 0.0
}

@MainActor
final class ScreenGlowController {
    private let state = ScreenGlowState()
    private var panels: [NSPanel] = []
    private var activeCueID: UUID?
    private var animationTask: Task<Void, Never>?
    private var orderOutTask: Task<Void, Never>?

    func update(
        cue: CueDefinition?,
        phase: CuePhase?,
        isEnabled: Bool,
        intensity: ScreenGlowIntensity,
        palette: GlowPalette
    ) {
        if state.intensity != intensity {
            state.intensity = intensity
        }
        if state.palette != palette {
            state.palette = palette
        }

        guard isEnabled, let cue else {
            activeCueID = nil
            fadeOut()
            return
        }

        let isNewCue = cue.id != activeCueID
        activeCueID = cue.id
        if state.phase != phase {
            state.phase = phase
        }

        guard isNewCue else { return }
        animationTask?.cancel()
        orderOutTask?.cancel()
        ensurePanels()
        panels.forEach { $0.orderFrontRegardless() }
        state.visibility = 1
        state.arrivalBoost = 1

        let cueID = cue.id
        animationTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(7))
            guard let self, !Task.isCancelled, self.activeCueID == cueID else { return }

            switch cue.kind {
            case .movement:
                self.fadeOut(clearCue: false)
            case .movementAndEyes:
                self.state.arrivalBoost = 0.12
            case .eyes:
                self.state.arrivalBoost = 0.18
            case .breathing:
                self.state.arrivalBoost = 0.24
            }
        }
    }

    func preview(isEnabled: Bool, intensity: ScreenGlowIntensity, palette: GlowPalette) {
        guard isEnabled else { return }
        activeCueID = nil
        animationTask?.cancel()
        orderOutTask?.cancel()
        if state.intensity != intensity {
            state.intensity = intensity
        }
        if state.palette != palette {
            state.palette = palette
        }
        state.phase = Self.previewPhase(title: "Breathe in", duration: 3, role: .inhale)
        state.visibility = 1
        state.arrivalBoost = 1
        ensurePanels()
        panels.forEach { $0.orderFrontRegardless() }

        animationTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard let self, !Task.isCancelled else { return }
            self.state.phase = Self.previewPhase(title: "A little more", duration: 1, role: .topUp)
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            self.state.phase = Self.previewPhase(title: "Long breath out", duration: 6, role: .exhale)
            self.state.arrivalBoost = 0.35
            try? await Task.sleep(for: .seconds(6))
            guard !Task.isCancelled else { return }
            self.state.phase = Self.previewPhase(title: "Easy", duration: 1, role: .pause)
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            self.fadeOut()
        }
    }

    func rebuildPanels() {
        let shouldRemainVisible = state.visibility > 0
        panels.forEach {
            $0.orderOut(nil)
            $0.close()
        }
        panels.removeAll()
        guard shouldRemainVisible else { return }
        ensurePanels()
        panels.forEach { $0.orderFrontRegardless() }
    }

    private func ensurePanels() {
        guard panels.isEmpty else { return }
        panels = NSScreen.screens.map(makePanel(for:))
    }

    private func makePanel(for screen: NSScreen) -> NSPanel {
        let panel = NSPanel(
            contentRect: screen.frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false,
            screen: screen
        )
        panel.setFrame(screen.frame, display: true)
        panel.level = .screenSaver
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.isFloatingPanel = true
        panel.becomesKeyOnlyIfNeeded = true
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isExcludedFromWindowsMenu = true
        panel.animationBehavior = .none
        panel.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary,
            .ignoresCycle
        ]

        let hostingView = NSHostingView(rootView: ScreenGlowView(state: state))
        hostingView.frame = NSRect(origin: .zero, size: screen.frame.size)
        hostingView.autoresizingMask = [.width, .height]
        panel.contentView = hostingView
        return panel
    }

    private func fadeOut(clearCue: Bool = true) {
        if clearCue {
            state.phase = nil
        }
        guard state.visibility > 0 else { return }
        state.visibility = 0
        state.arrivalBoost = 0
        orderOutTask?.cancel()
        orderOutTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(900))
            guard let self, !Task.isCancelled, self.state.visibility == 0 else { return }
            self.panels.forEach { $0.orderOut(nil) }
        }
    }

    private static func previewPhase(
        title: String,
        duration: TimeInterval,
        role: CuePhaseRole
    ) -> CuePhase {
        CuePhase(title: title, duration: duration, role: role, symbolName: "circle")
    }

    var panelSafetySnapshot: ScreenGlowPanelSafetySnapshot {
        ScreenGlowPanelSafetySnapshot(
            count: panels.count,
            visibleCount: panels.filter(\.isVisible).count,
            allIgnoreMouseEvents: panels.allSatisfy(\.ignoresMouseEvents),
            allNonactivating: panels.allSatisfy { $0.styleMask.contains(.nonactivatingPanel) },
            allJoinSpaces: panels.allSatisfy { $0.collectionBehavior.contains(.canJoinAllSpaces) },
            allSupportFullScreen: panels.allSatisfy { $0.collectionBehavior.contains(.fullScreenAuxiliary) }
        )
    }

    func cleanUpAfterSelfCheck() {
        animationTask?.cancel()
        orderOutTask?.cancel()
        panels.forEach { $0.close() }
        panels.removeAll()
        state.visibility = 0
        state.arrivalBoost = 0
        state.phase = nil
    }
}

struct ScreenGlowPanelSafetySnapshot: Equatable {
    let count: Int
    let visibleCount: Int
    let allIgnoreMouseEvents: Bool
    let allNonactivating: Bool
    let allJoinSpaces: Bool
    let allSupportFullScreen: Bool
}

private struct ScreenGlowView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject var state: ScreenGlowState

    var body: some View {
        GeometryReader { proxy in
            let diameter = min(proxy.size.width, proxy.size.height) * 1.08
            let colors = AmbientStyle.palette(for: state.palette)
            ZStack {
                bloom(color: colors.primary, diameter: diameter, x: 0, y: 0)
                bloom(color: colors.secondary, diameter: diameter * 0.94, x: proxy.size.width, y: 0)
                bloom(color: colors.highlight, diameter: diameter * 0.92, x: 0, y: proxy.size.height)
                bloom(color: colors.primary, diameter: diameter * 1.02, x: proxy.size.width, y: proxy.size.height)

                edgeMist(color: colors.secondary, size: proxy.size, edge: .top)
                edgeMist(color: colors.primary, size: proxy.size, edge: .bottom)
                edgeMist(color: colors.highlight, size: proxy.size, edge: .leading)
                edgeMist(color: colors.secondary, size: proxy.size, edge: .trailing)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .allowsHitTesting(false)
        .opacity(state.visibility)
        .animation(visibilityAnimation, value: state.visibility)
        .animation(phaseAnimation, value: state.phase?.role)
        .animation(arrivalAnimation, value: state.arrivalBoost)
        .animation(.easeOut(duration: 0.7), value: state.palette)
        .accessibilityHidden(true)
    }

    private func bloom(color: Color, diameter: Double, x: Double, y: Double) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [
                        color.opacity(bloomOpacity),
                        color.opacity(bloomOpacity * 0.30),
                        .clear
                    ],
                    center: .center,
                    startRadius: 1,
                    endRadius: diameter * 0.5
                )
            )
            .frame(width: diameter, height: diameter)
            .scaleEffect(phaseScale)
            .blur(radius: 36)
            .position(x: x, y: y)
    }

    private enum MistEdge {
        case top, bottom, leading, trailing
    }

    private func edgeMist(color: Color, size: CGSize, edge: MistEdge) -> some View {
        let isHorizontal = edge == .top || edge == .bottom
        let start: UnitPoint = switch edge {
        case .top: .top
        case .bottom: .bottom
        case .leading: .leading
        case .trailing: .trailing
        }
        let end: UnitPoint = switch edge {
        case .top: .bottom
        case .bottom: .top
        case .leading: .trailing
        case .trailing: .leading
        }

        return LinearGradient(
            colors: [color.opacity(mistOpacity), color.opacity(mistOpacity * 0.24), .clear],
            startPoint: start,
            endPoint: end
        )
        .frame(
            width: isHorizontal ? size.width : min(190, size.width * 0.13),
            height: isHorizontal ? min(150, size.height * 0.16) : size.height
        )
        .position(
            x: edge == .leading ? 0 : edge == .trailing ? size.width : size.width / 2,
            y: edge == .top ? 0 : edge == .bottom ? size.height : size.height / 2
        )
        .blur(radius: 22)
    }

    private var bloomOpacity: Double {
        let arrival = 0.22 + 0.78 * state.arrivalBoost
        return min(0.64, 0.38 * state.intensity.multiplier * phaseOpacity * arrival)
    }

    private var mistOpacity: Double {
        min(0.30, 0.16 * state.intensity.multiplier * phaseOpacity * (0.55 + state.arrivalBoost))
    }

    private var phaseScale: Double {
        switch state.phase?.role {
        case .inhale: 1.08
        case .topUp: 1.16
        case .exhale: 0.88
        case .pause: 0.84
        case .lookFar: 1.04
        case .move: 0.98
        case nil: 0.92
        }
    }

    private var phaseOpacity: Double {
        switch state.phase?.role {
        case .inhale, .topUp: 1
        case .exhale: 0.72
        case .pause: 0.46
        case .lookFar: 0.9
        case .move: 0.74
        case nil: 0.62
        }
    }

    private var phaseAnimation: Animation? {
        guard !reduceMotion else { return nil }
        return .easeInOut(duration: max(0.7, state.phase?.duration ?? 1.2))
    }

    private var arrivalAnimation: Animation? {
        guard !reduceMotion else { return nil }
        return .easeOut(duration: 1.6)
    }

    private var visibilityAnimation: Animation? {
        guard !reduceMotion else { return nil }
        return state.visibility > 0 ? .easeOut(duration: 0.65) : .easeOut(duration: 0.8)
    }
}
