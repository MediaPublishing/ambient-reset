import AmbientResetCore
import AppKit
import SwiftUI

struct DashboardView: View {
    @ObservedObject var model: AppModel
    @ObservedObject private var preferences: AppPreferences
    // Select the property wrapper even on SDKs whose CLI tools omit SwiftUIMacros.
    private typealias SettingsVisibility = State<Bool>
    @SettingsVisibility private var showingSettings = false

    init(model: AppModel, startInSettings: Bool = false) {
        self.model = model
        preferences = model.preferences
        _showingSettings = State(initialValue: startInSettings)
    }

    var body: some View {
        Group {
            if showingSettings {
                SettingsView(model: model) { showingSettings = false }
                    .transition(.opacity)
            } else {
                dashboard
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.18), value: showingSettings)
        .onChange(of: preferences.breathingEnabled) { model.enabledProtocolsChanged() }
        .onChange(of: preferences.breathingLength) { model.enabledProtocolsChanged() }
        .onChange(of: preferences.breathingFrequency) { model.enabledProtocolsChanged() }
        .onChange(of: preferences.eyesEnabled) { model.enabledProtocolsChanged() }
        .onChange(of: preferences.movementEnabled) { model.enabledProtocolsChanged() }
        .frame(width: AmbientStyle.panelSize.width, height: AmbientStyle.panelSize.height)
        .background { LuminousPanelBackground(palette: preferences.glowPalette) }
        .foregroundStyle(AmbientStyle.textPrimary)
        .environment(\.colorScheme, .light)
    }

    private var dashboard: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 18)
                .padding(.top, 16)

            Group {
                if let cue = model.activeCue {
                    activeMoment(cue)
                } else {
                    idleMoment
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 16)

            modes
                .padding(.horizontal, 23)
                .padding(.bottom, 15)

            footer
                .padding(.horizontal, 18)
                .padding(.bottom, 15)
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text("Ambient Reset")
                .font(.system(size: 13, weight: .semibold, design: .rounded))

            Spacer()

            Text("\(model.completedToday) today")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(AmbientStyle.textQuiet)
                .contentTransition(.numericText())
                .accessibilityLabel("\(model.completedToday) resets completed today")

            Button {
                showingSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 11, weight: .medium))
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(AmbientStyle.textSecondary)
            .accessibilityLabel("Open settings")
            .help("Settings")
        }
    }

    private func activeMoment(_ cue: CueDefinition) -> some View {
        ZStack {
            AmbientBreathField(
                palette: preferences.glowPalette,
                phase: model.activePhase,
                intensity: 1
            )

            VStack(spacing: 7) {
                Spacer(minLength: 22)

                Text(model.activePhase?.title ?? cue.title)
                    .font(.system(size: 24, weight: .medium, design: .rounded))
                    .foregroundStyle(AmbientStyle.textPrimary)
                    .contentTransition(.opacity)

                Text(durationText(model.secondsRemaining))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(phaseColor)
                    .contentTransition(.numericText())

                if cue.kind == .breathing {
                    Text("Stop if you feel dizzy or uncomfortable.")
                        .font(.system(size: 11))
                        .foregroundStyle(AmbientStyle.textSecondary)
                }

                Spacer(minLength: 18)

                Button("Skip") { model.skipActiveCue() }
                    .buttonStyle(.plain)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(AmbientStyle.textQuiet)
                    .padding(.bottom, 4)
            }
        }
        .frame(height: 240)
        .accessibilityElement(children: .contain)
    }

    private var idleMoment: some View {
        ZStack {
            AmbientBreathField(
                palette: preferences.glowPalette,
                phase: nil,
                intensity: 0.54
            )

            VStack(spacing: 7) {
                Spacer(minLength: 26)

                Text(preferences.isPaused ? "Resets paused" : "Quietly in rhythm")
                    .font(.system(size: 22, weight: .medium, design: .rounded))
                    .foregroundStyle(AmbientStyle.textPrimary)

                Text(model.nextCueSummary)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(AmbientStyle.textSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)

                Spacer(minLength: 14)

                if preferences.isPaused {
                    Button("Resume") { model.resume() }
                        .buttonStyle(.plain)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(accent)
                        .padding(.bottom, 4)
                } else {
                    Menu {
                        Button("30 minutes") { model.pause(for: 30) }
                        Button("1 hour") { model.pause(for: 60) }
                        Button("Until tomorrow") { model.pauseUntilTomorrow() }
                    } label: {
                        Label("Pause", systemImage: "pause.fill")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(AmbientStyle.textQuiet)
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                    .padding(.bottom, 4)
                }
            }
        }
        .frame(height: 240)
    }

    private var modes: some View {
        HStack(spacing: 6) {
            modeButton("Breathe", kind: .breathing)
            modeButton("Focus", kind: .eyes)
            modeButton("Move", kind: .movement)
        }
        .opacity(model.isCueActive ? 0.84 : 1)
    }

    private func modeButton(_ title: String, kind: CueKind) -> some View {
        let isCurrent = model.activeCue?.kind == kind
        return Button {
            model.startCue(kind)
        } label: {
            Text(title)
                .font(.system(size: 11, weight: isCurrent ? .semibold : .medium))
                .foregroundStyle(isCurrent ? accent : AmbientStyle.textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(QuietActionButtonStyle(tint: accent))
        .disabled(model.isCueActive)
        .accessibilityLabel("Start \(title.lowercased()) reset")
    }

    private var footer: some View {
        HStack {
            Label("Local only", systemImage: "lock")
            Spacer()
            Button("Quit") { NSApp.terminate(nil) }
                .buttonStyle(.plain)
        }
        .font(.system(size: 9, weight: .medium))
        .foregroundStyle(AmbientStyle.textQuiet.opacity(0.84))
    }

    private var accent: Color {
        AmbientStyle.palette(for: preferences.glowPalette).primary
    }

    private var phaseColor: Color {
        AmbientStyle.phaseColor(for: model.activePhase?.role, palette: preferences.glowPalette)
    }

    private func durationText(_ seconds: TimeInterval) -> String {
        let rounded = max(0, Int(ceil(seconds)))
        return rounded >= 60
            ? "\(rounded / 60):\(String(format: "%02d", rounded % 60))"
            : "\(rounded) seconds"
    }
}

private struct AmbientBreathField: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let palette: GlowPalette
    let phase: CuePhase?
    let intensity: Double

    var body: some View {
        let colors = AmbientStyle.palette(for: palette)
        ZStack {
            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [colors.primary.opacity(0.46 * intensity), colors.wash.opacity(0.18 * intensity), .clear],
                        center: .center,
                        startRadius: 1,
                        endRadius: 122
                    )
                )
                .frame(width: 266, height: 190)
                .offset(x: 14, y: -4)
                .blur(radius: 18)

            Ellipse()
                .fill(colors.secondary.opacity(0.20 * intensity))
                .frame(width: 176, height: 122)
                .offset(x: -54, y: 24)
                .blur(radius: 38)

            Ellipse()
                .fill(colors.highlight.opacity(0.34 * intensity))
                .frame(width: 138, height: 112)
                .offset(x: 66, y: -38)
                .blur(radius: 34)
        }
        .scaleEffect(phaseScale)
        .opacity(phaseOpacity)
        .animation(phaseAnimation, value: phase?.role)
        .animation(.easeOut(duration: 0.5), value: palette)
        .accessibilityHidden(true)
    }

    private var phaseScale: Double {
        switch phase?.role {
        case .inhale: 1.08
        case .topUp: 1.16
        case .exhale: 0.88
        case .pause: 0.82
        case .lookFar, .move: 1.02
        case nil: 0.94
        }
    }

    private var phaseOpacity: Double {
        switch phase?.role {
        case .inhale, .topUp: 1
        case .exhale: 0.70
        case .pause: 0.46
        case .lookFar, .move: 0.82
        case nil: 0.76
        }
    }

    private var phaseAnimation: Animation? {
        guard !reduceMotion else { return nil }
        return .easeInOut(duration: max(0.8, phase?.duration ?? 1.2))
    }
}
