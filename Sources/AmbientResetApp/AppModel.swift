import AmbientResetCore
import AppKit
import Foundation

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var menuBarTitle = ""
    @Published private(set) var menuBarSymbol = "circle.dotted"
    @Published private(set) var activeCue: CueDefinition?
    @Published private(set) var activePhase: CuePhase?
    @Published private(set) var cueProgress = 0.0
    @Published private(set) var secondsRemaining: TimeInterval = 0
    @Published private(set) var statusMessage = "Quietly keeping time"
    @Published private(set) var glowPreviewSequence = 0
    @Published private(set) var soundUnavailable = false

    let preferences: AppPreferences

    private var scheduler: CueScheduler
    private var tonePlayer: (any TonePlaying)?
    private var runTask: Task<Void, Never>?
    private var appStartedAt: Date
    private var cueStartedAt: Date?
    private var lastTickAt: Date
    private var lastPhaseIndex: Int?
    private var isFirstRunCue = false

    init(
        preferences: AppPreferences = AppPreferences(),
        now: Date = Date(),
        startTimer: Bool = true,
        tonePlayer: (any TonePlaying)? = nil
    ) {
        self.tonePlayer = tonePlayer
        appStartedAt = now
        lastTickAt = now
        self.preferences = preferences
        scheduler = CueScheduler(
            configuration: CueScheduleConfiguration(
                breathingInterval: preferences.breathingFrequency.seconds,
                breathingLength: preferences.breathingLength,
                enabledKinds: preferences.enabledKinds
            )
        )

        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("--reset-onboarding") {
            preferences.resetFirstRunCue()
        }

        if arguments.contains("--demo-now") {
            appStartedAt = now.addingTimeInterval(-14)
        }

        if startTimer { startLoop() }
    }

    deinit {
        runTask?.cancel()
    }

    var isCueActive: Bool { activeCue != nil }
    var completedToday: Int { preferences.completedToday }

    var nextCueSummary: String {
        if preferences.isPaused, let pauseUntil = preferences.pauseUntil {
            return "Paused until \(pauseUntil.formatted(date: .omitted, time: .shortened))"
        }

        if !preferences.didShowFirstCue && preferences.breathingEnabled {
            return "Breathing preview starts shortly"
        }

        let enabledCandidates: [(CueKind, String)] = [
            (.eyes, "Distance focus"),
            (.movement, "Movement"),
            (.breathing, "Breathing")
        ]
            .filter { preferences.enabledKinds.contains($0.0) }

        let candidates = enabledCandidates
            .map { (kind: $0.0, label: $0.1, remaining: scheduler.timeRemaining(for: $0.0)) }

        guard let next = candidates.min(by: { $0.remaining < $1.remaining }) else {
            return "All reminders are off"
        }

        let minutes = max(1, Int(ceil(next.remaining / 60)))
        return "\(next.label) in about \(minutes) min"
    }

    func startCue(_ kind: CueKind) {
        guard activeCue == nil else { return }
        start(CueCatalog.cue(for: kind, breathingLength: preferences.breathingLength), firstRun: false)
    }

    func replayFirstCue() {
        guard activeCue == nil else { return }
        start(CueCatalog.firstRunBreathingDemo, firstRun: true)
    }

    func previewScreenGlow() {
        guard activeCue == nil else { return }
        glowPreviewSequence &+= 1
    }

    func previewSound() {
        guard !isCueActive else { return }
        playTone(.inhale)
    }

    func silenceAudio() {
        tonePlayer?.stop()
        soundUnavailable = false
    }

    private func playTone(_ role: CuePhaseRole) {
        guard role != .pause else { return }
        let output = tonePlayer ?? TonePlayer()
        tonePlayer = output
        soundUnavailable = !output.play(for: role)
    }

    func skipActiveCue() {
        guard let cue = activeCue else { return }
        if !isFirstRunCue { scheduler.dismiss(cue) }
        finishPresentation(completed: false)
    }

    func pause(for minutes: Int) {
        pause(until: Date().addingTimeInterval(TimeInterval(minutes * 60)))
    }

    func pauseUntilTomorrow(calendar: Calendar = .current, now: Date = Date()) {
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) else { return }
        pause(until: calendar.startOfDay(for: tomorrow))
    }

    private func pause(until date: Date) {
        preferences.pauseUntil = date
        if activeCue != nil { skipActiveCue() }
        updatePresentation(title: "", symbol: "pause.circle", status: "Paused")
    }

    func resume() {
        preferences.pauseUntil = nil
        statusMessage = "Quietly keeping time"
    }

    func enabledProtocolsChanged() {
        scheduler.updateBreathing(length: preferences.breathingLength, frequency: preferences.breathingFrequency)
        scheduler.updateEnabledKinds(preferences.enabledKinds)
        if !preferences.breathingEnabled {
            preferences.didShowFirstCue = true
            if isFirstRunCue { skipActiveCue() }
        }
        objectWillChange.send()
    }

    private func startLoop() {
        runTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                let interval = self?.activeCue == nil ? 1.0 : 0.05
                try? await Task.sleep(for: .seconds(interval))
                self?.tick()
            }
        }
    }

    func tick(now: Date = Date(), sample: @autoclosure () -> WorkContextSample = WorkContextMonitor.sample()) {
        defer { lastTickAt = now }

        if activeCue != nil {
            updateActiveCue(at: now)
            return
        }

        if preferences.isPaused {
            updatePresentation(title: "", symbol: "pause.circle", status: "Paused")
            return
        }

        if preferences.pauseUntil != nil { preferences.pauseUntil = nil }

        if preferences.breathingEnabled, !preferences.didShowFirstCue,
           now.timeIntervalSince(appStartedAt) >= 15 {
            start(CueCatalog.firstRunBreathingDemo, firstRun: true, at: now)
            return
        }

        let sample = sample()
        // The scheduler applies both thresholds idempotently as one pause grows.
        scheduler.registerNaturalPause(seconds: sample.idleSeconds)

        let elapsed = min(5, max(0, now.timeIntervalSince(lastTickAt)))
        if let cue = scheduler.advance(
            activeSeconds: sample.context.countsAsActive ? elapsed : 0,
            context: sample.context,
            at: now
        ) {
            start(cue, firstRun: false, at: now)
        } else {
            updatePresentation(title: "", symbol: "circle.dotted", status: nextCueSummary)
        }
    }

    private func start(_ cue: CueDefinition, firstRun: Bool, at now: Date = Date()) {
        silenceAudio()
        // Manual starts also settle onboarding, including a quit mid-session.
        if !preferences.didShowFirstCue { preferences.didShowFirstCue = true }
        activeCue = cue
        cueStartedAt = now
        cueProgress = 0
        secondsRemaining = cue.totalDuration
        lastPhaseIndex = nil
        isFirstRunCue = firstRun
        statusMessage = cue.title
        updateActiveCue(at: now)
    }

    private func updateActiveCue(at now: Date) {
        guard let cue = activeCue, let cueStartedAt else { return }
        let elapsed = max(0, now.timeIntervalSince(cueStartedAt))
        let totalDuration = cue.totalDuration

        if elapsed >= totalDuration {
            if !isFirstRunCue {
                scheduler.complete(cue, at: now)
                preferences.recordCompletion()
            }
            finishPresentation(completed: true)
            return
        }

        cueProgress = min(1, elapsed / totalDuration)
        secondsRemaining = max(0, totalDuration - elapsed)

        var phaseStart: TimeInterval = 0
        for (index, phase) in cue.phases.enumerated() {
            let phaseEnd = phaseStart + phase.duration
            if elapsed < phaseEnd {
                if lastPhaseIndex != index {
                    activePhase = phase
                    menuBarTitle = phase.title
                    menuBarSymbol = phase.symbolName
                    lastPhaseIndex = index
                    if preferences.audioEnabled { playTone(phase.role) }
                }
                return
            }
            phaseStart = phaseEnd
        }
    }

    private func updatePresentation(title: String, symbol: String, status: String) {
        if menuBarTitle != title { menuBarTitle = title }
        if menuBarSymbol != symbol { menuBarSymbol = symbol }
        if statusMessage != status { statusMessage = status }
    }

    private func finishPresentation(completed: Bool) {
        tonePlayer?.stop()
        activeCue = nil
        activePhase = nil
        cueStartedAt = nil
        lastPhaseIndex = nil
        cueProgress = 0
        secondsRemaining = 0
        isFirstRunCue = false
        menuBarTitle = completed ? "Done ✓" : ""
        menuBarSymbol = completed ? "checkmark.circle" : "circle.dotted"
        statusMessage = completed ? "Reset complete" : "Skipped for now"
    }
}
