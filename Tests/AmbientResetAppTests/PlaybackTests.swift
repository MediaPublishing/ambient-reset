import AVFoundation
import Foundation
import Testing
import AmbientResetCore
@testable import AmbientResetApp

@MainActor
private func makeModel(at start: Date = Date(), output: (any TonePlaying)? = nil) throws -> AppModel {
    let suite = "AmbientReset.Tests.\(UUID())"
    let defaults = try #require(UserDefaults(suiteName: suite))
    let preferences = AppPreferences(defaults: defaults)
    return AppModel(preferences: preferences, now: start, startTimer: false, tonePlayer: output)
}

@MainActor
private final class RecordingOutput: TonePlaying {
    var available = true
    var played: [CuePhaseRole] = []
    var playing = false

    func play(for role: CuePhaseRole) -> Bool {
        played.append(role)
        playing = available
        return available
    }

    func stop() { playing = false }
}

@MainActor
@Test func explicitPreviewDoesNotStartAResetOrEnableAudio() throws {
    let output = RecordingOutput()
    let model = try makeModel(output: output)
    model.pause(for: 30)
    let until = model.preferences.pauseUntil
    output.available = false
    model.previewSound()
    #expect(model.soundUnavailable)
    output.available = true
    model.previewSound()
    #expect(!model.soundUnavailable)
    #expect(output.played == [.inhale, .inhale])
    #expect(!model.preferences.audioEnabled)
    #expect(model.preferences.pauseUntil == until)
    #expect(!model.preferences.didShowFirstCue)
    #expect(!model.isCueActive)
    #expect(model.completedToday == 0)
    model.startCue(.eyes)
    #expect(!output.playing)
    model.previewSound()
    #expect(output.played.count == 2)
    #expect(model.activeCue?.kind == .eyes)
}

@MainActor
@Test func phaseAudioCanStopAndFailWithoutStoppingGuidance() throws {
    let output = RecordingOutput()
    let model = try makeModel(output: output)
    model.preferences.audioEnabled = true
    model.replayFirstCue()
    #expect(output.playing)
    model.skipActiveCue()
    #expect(!output.playing)
    output.available = false
    model.replayFirstCue()
    #expect(model.soundUnavailable)
    #expect(model.activePhase?.role == .inhale)
    model.preferences.audioEnabled = false
    model.silenceAudio()
    model.tick(now: Date() + 6, sample: working)
    #expect(model.activePhase?.role == .exhale)
    #expect(output.played == [.inhale, .inhale])
}

@MainActor
@Test func sampleUsesShortNonSilentLocalPCM() throws {
    let player = TonePlayer()
    let sample = try #require(player.buffer(for: .inhale))
    let samples = try #require(sample.floatChannelData?[0])
    let frames = UnsafeBufferPointer(start: samples, count: Int(sample.frameLength))
    #expect(sample.frameLength == 8820)
    #expect(frames.contains { abs($0) > 0.1 })
    #expect(frames.allSatisfy { abs($0) <= 0.161 })
    #expect(player.buffer(for: .pause) == nil)
}

private let working = WorkContextSample(idleSeconds: 1, context: .available)

@MainActor
@Test func skippedDemoDoesNotShowDone() throws {
    let model = try makeModel()
    model.replayFirstCue()
    #expect(model.activePhase?.role == .inhale)
    model.skipActiveCue()
    #expect(model.menuBarTitle != "Done ✓")
    #expect(model.preferences.didShowFirstCue)
    #expect(model.completedToday == 0)
}

@MainActor
@Test func firstRunAndReplayAreSeparateFromDailyProgress() throws {
    let now = Date()
    let model = try makeModel(at: now)
    model.tick(now: now + 14, sample: working)
    #expect(!model.isCueActive)
    model.tick(now: now + 15, sample: working)
    #expect(model.activeCue == CueCatalog.firstRunBreathingDemo)
    model.tick(now: now + 18, sample: working)
    #expect(model.activePhase?.role == .topUp)
    model.tick(now: now + 19.5, sample: working)
    #expect(model.activePhase?.role == .exhale)
    model.tick(now: now + 48, sample: working)
    #expect(!model.isCueActive)
    #expect(model.preferences.didShowFirstCue)
    #expect(model.nextCueSummary.contains("Distance focus"))
    #expect(model.completedToday == 0)
    model.replayFirstCue()
    model.tick(now: now + 100, sample: working)
    #expect(model.nextCueSummary.contains("Distance focus"))
    #expect(model.completedToday == 0)
}

@MainActor
@Test func disabledBreathingSuppressesAutomaticDemo() throws {
    let now = Date()
    let model = try makeModel(at: now)
    model.preferences.breathingEnabled = false
    model.enabledProtocolsChanged()
    model.tick(now: now + 15, sample: working)
    #expect(!model.isCueActive)
}

@MainActor
@Test func manualStartConsumesWelcomeAndResetsInterval() throws {
    let now = Date()
    let model = try makeModel(at: now)
    model.startCue(.breathing)
    model.replayFirstCue()
    #expect(model.activeCue?.totalDuration == 120)
    model.tick(now: now + 121, sample: working)
    #expect(model.completedToday == 1)
    model.tick(now: now + 122, sample: working)
    #expect(!model.isCueActive)
}

@MainActor
@Test func customRhythmPersistsAndAppliesToBothStarts() throws {
    let defaults = try #require(UserDefaults(suiteName: "AmbientReset.Tests.\(UUID())"))
    defaults.set(0, forKey: "breathingLengthMinutes")
    defaults.set(-1, forKey: "breathingFrequencyMinutes")
    defaults.set(Date(), forKey: "lastBreathingCompletion")
    let prefs = AppPreferences(defaults: defaults)
    #expect(prefs.breathingLength == .two)
    #expect(prefs.breathingFrequency == .twoHours)
    prefs.eyesEnabled = false
    prefs.movementEnabled = false
    prefs.didShowFirstCue = true
    let now = Date()
    let model = AppModel(preferences: prefs, now: now, startTimer: false)
    #expect(model.nextCueSummary.contains("120 min"))
    prefs.breathingLength = .one
    prefs.breathingFrequency = .halfHour
    model.enabledProtocolsChanged()
    let restored = AppPreferences(defaults: defaults)
    #expect(restored.breathingLength == .one)
    #expect(restored.breathingFrequency == .halfHour)
    for second in stride(from: 5, through: 1800, by: 5) {
        model.tick(now: now + Double(second), sample: working)
    }
    #expect(model.activeCue?.totalDuration == 60)
    prefs.breathingLength = .three
    model.enabledProtocolsChanged()
    #expect(model.activeCue?.totalDuration == 60)
    model.skipActiveCue()
    #expect(model.nextCueSummary.contains("30 min"))
    model.startCue(.breathing)
    #expect(model.activeCue?.totalDuration == 180)
}

@MainActor
@Test func continuousPauseReachesBothThresholds() throws {
    let now = Date()
    let model = try makeModel(at: now)
    model.preferences.didShowFirstCue = true
    model.preferences.breathingEnabled = false
    model.preferences.eyesEnabled = false
    model.enabledProtocolsChanged()
    for second in stride(from: 5, through: 3595, by: 5) {
        model.tick(now: now + Double(second), sample: working)
    }
    for idle in [20.0, 119, 120] {
        model.tick(now: now + 3595 + idle, sample: WorkContextSample(idleSeconds: idle, context: .inactive))
    }
    model.tick(now: now + 3720, sample: working)
    #expect(!model.isCueActive)
}
