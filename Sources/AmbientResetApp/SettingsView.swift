import AmbientResetCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @ObservedObject private var preferences: AppPreferences
    private let dismiss: () -> Void

    init(model: AppModel, dismiss: @escaping () -> Void) {
        self.model = model
        preferences = model.preferences
        self.dismiss = dismiss
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    rhythmSection
                    lightSection
                    soundSection
                    privacySection
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
            }
            .scrollIndicators(.hidden)
        }
        .foregroundStyle(AmbientStyle.textPrimary)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Button(action: dismiss) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 11, weight: .semibold))
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(AmbientStyle.textSecondary)
            .accessibilityLabel("Back")

            Text("Settings")
                .font(.system(size: 14, weight: .semibold, design: .rounded))

            Spacer()

            Button("Done", action: dismiss)
                .buttonStyle(.plain)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(accent)
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .padding(.bottom, 18)
    }

    private var lightSection: some View {
        settingsSection("LIGHT") {
            settingToggle(
                "Screen glow",
                detail: "Soft peripheral light, never takes focus",
                isOn: $preferences.screenGlowEnabled
            )

            if preferences.screenGlowEnabled {
                VStack(alignment: .leading, spacing: 10) {
                    Text("COLOR")
                        .font(.system(size: 8, weight: .semibold))
                        .tracking(1.1)
                        .foregroundStyle(AmbientStyle.textQuiet)

                    HStack(alignment: .top, spacing: 0) {
                        ForEach(GlowPalette.allCases) { palette in
                            paletteButton(palette)
                        }
                    }

                    HStack(spacing: 5) {
                        ForEach(ScreenGlowIntensity.allCases) { intensity in
                            intensityButton(intensity)
                        }
                    }

                    Button {
                        model.previewScreenGlow()
                    } label: {
                        Label("Preview light", systemImage: "play.fill")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(accent)
                    .disabled(model.isCueActive)
                }
            }
        }
    }

    private var rhythmSection: some View {
        settingsSection("RHYTHM") {
            settingToggle("Breathing reminders", detail: "Count active time at your Mac", isOn: $preferences.breathingEnabled)
            Picker("Session length", selection: $preferences.breathingLength) {
                ForEach(BreathingLength.allCases, id: \.self) { length in
                    Text("\(length.rawValue) min").tag(length)
                }
            }
            .pickerStyle(.segmented)
            .controlSize(.small)
            if preferences.breathingEnabled {
                Picker("Remind me every", selection: $preferences.breathingFrequency) {
                    ForEach(BreathingFrequency.allCases, id: \.self) { frequency in
                        Text(frequency == .halfHour ? "30 min" : "\(frequency.rawValue / 60) h").tag(frequency)
                    }
                }
                .controlSize(.small)
                .help("Changing this interval starts a fresh countdown.")
            }
            settingToggle("Distance focus", detail: "Twenty seconds after active work", isOn: $preferences.eyesEnabled)
            settingToggle("Light movement", detail: "Stand or walk for two minutes", isOn: $preferences.movementEnabled)
        }
    }

    private var soundSection: some View {
        settingsSection("SOUND") {
            settingToggle("Soft audio cues", detail: "Local, non-verbal and off by default", isOn: $preferences.audioEnabled)
                .onChange(of: preferences.audioEnabled) {
                    if !preferences.audioEnabled { model.silenceAudio() }
                }

            Button(action: model.previewSound) {
                Label("Play one sample tone", systemImage: "speaker.wave.2")
                    .font(.system(size: 11, weight: .semibold))
            }
            .buttonStyle(.plain)
            .foregroundStyle(AmbientStyle.textPrimary)
            .disabled(model.isCueActive)
            .help("Plays once, even with audio cues off. Your settings stay the same.")

            if model.soundUnavailable {
                Text("Sound unavailable. Check your Mac’s output and try again.")
                    .font(.system(size: 11))
                    .foregroundStyle(AmbientStyle.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                model.replayFirstCue()
                dismiss()
            } label: {
                Label("Replay 33-second demo", systemImage: "arrow.counterclockwise")
                    .font(.system(size: 10, weight: .semibold))
            }
            .buttonStyle(.plain)
            .foregroundStyle(accent)
            .disabled(model.isCueActive)
        }
    }

    private var privacySection: some View {
        settingsSection("PRIVACY") {
            Label("No account, analytics, screen capture, microphone or camera.", systemImage: "lock.shield")
                .font(.system(size: 10))
                .foregroundStyle(AmbientStyle.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if let evidenceURL = URL(string: "https://pubmed.ncbi.nlm.nih.gov/36630953/") {
                Link(destination: evidenceURL) {
                    Label("Read breathing evidence", systemImage: "arrow.up.right")
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundStyle(accent)
            }
        }
    }

    private func settingsSection<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 13) {
            Text(title)
                .font(.system(size: 8, weight: .semibold))
                .tracking(1.25)
                .foregroundStyle(AmbientStyle.textQuiet)

            VStack(alignment: .leading, spacing: 15) {
                content()
            }
        }
    }

    private func settingToggle(
        _ title: String,
        detail: String,
        isOn: Binding<Bool>
    ) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                Text(detail)
                    .font(.system(size: 9))
                    .foregroundStyle(AmbientStyle.textQuiet)
            }
        }
        .toggleStyle(.switch)
        .controlSize(.mini)
        .tint(accent)
    }

    private func paletteButton(_ palette: GlowPalette) -> some View {
        let colors = AmbientStyle.palette(for: palette)
        let isSelected = preferences.glowPalette == palette

        return Button {
            preferences.glowPalette = palette
        } label: {
            VStack(spacing: 7) {
                ZStack {
                    Circle()
                        .fill(colors.primary.opacity(isSelected ? 0.38 : 0.24))
                        .frame(width: 34, height: 34)
                        .blur(radius: 9)

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [colors.highlight, colors.secondary, colors.primary],
                                center: .topLeading,
                                startRadius: 1,
                                endRadius: 18
                            )
                        )
                        .frame(width: 23, height: 23)
                        .shadow(color: colors.primary.opacity(0.35), radius: 8)

                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.94))
                    }
                }
                .frame(height: 34)

                Text(palette.title)
                    .font(.system(size: 8, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? AmbientStyle.textPrimary : AmbientStyle.textQuiet)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(palette.title) light")
        .accessibilityValue(isSelected ? "Selected" : "")
    }

    private func intensityButton(_ intensity: ScreenGlowIntensity) -> some View {
        let isSelected = preferences.screenGlowIntensity == intensity
        return Button {
            preferences.screenGlowIntensity = intensity
        } label: {
            Text(intensity.title)
                .font(.system(size: 9, weight: isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? accent : AmbientStyle.textQuiet)
                .frame(maxWidth: .infinity)
                .frame(height: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(isSelected ? "Selected" : "")
    }

    private var accent: Color {
        AmbientStyle.palette(for: preferences.glowPalette).primary
    }
}
