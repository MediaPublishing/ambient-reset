import Foundation
import AmbientResetCore

private struct CheckFailure: Error, CustomStringConvertible {
    let description: String
}

private func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else { throw CheckFailure(description: message) }
}

private func runChecks() throws {
    let demo = CueCatalog.firstRunBreathingDemo
    try check(demo.phases.filter { $0.role == .inhale }.count == 3, "demo must contain three inhale phases")
    try check(demo.phases.filter { $0.role == .topUp }.count == 3, "demo must contain three top-up phases")
    try check(demo.phases.filter { $0.role == .exhale }.count == 3, "demo must contain three exhale phases")
    try check((30...45).contains(demo.totalDuration), "demo must take 30-45 seconds")

    try check(CueCatalog.cue(for: .breathing).totalDuration == 120, "default breathing must take two minutes")
    for length in BreathingLength.allCases {
        let cue = CueCatalog.cue(for: .breathing, breathingLength: length)
        try check(cue.totalDuration == Double(length.rawValue * 60), "breathing duration must match selection")
        try check(cue.phases.last?.role == .pause, "finish a whole cycle")
    }

    let start = Date(timeIntervalSince1970: 1_800_000_000)
    var activeOnly = CueScheduler(configuration: .test)
    try check(activeOnly.advance(activeSeconds: 20, context: .inactive, at: start) == nil, "inactive time must not count")
    try check(activeOnly.advance(activeSeconds: 19, context: .available, at: start) == nil, "eye cue must not fire early")
    try check(activeOnly.advance(activeSeconds: 1, context: .available, at: start)?.kind == .eyes, "eye cue must fire on active threshold")

    var grouped = CueScheduler(configuration: .test)
    let groupedCue = grouped.advance(activeSeconds: 40, context: .available, at: start)
    try check(groupedCue?.kind == .movementAndEyes, "eye and movement cues must group")
    try check(groupedCue?.includedKinds == [.eyes, .movement], "grouped cue must include both protocols")

    var dismissConfig = CueScheduleConfiguration.test
    dismissConfig.enabledKinds = [.eyes]
    var dismissed = CueScheduler(configuration: dismissConfig)
    guard let dismissedCue = dismissed.advance(activeSeconds: 20, context: .available, at: start) else {
        throw CheckFailure(description: "eye cue missing before dismiss check")
    }
    dismissed.dismiss(dismissedCue)
    try check(dismissed.advance(activeSeconds: 0, context: .available, at: start) == nil, "dismissed cue must not immediately repeat")
    try check(dismissed.advance(activeSeconds: 19, context: .available, at: start) == nil, "dismissed cue must wait for a new interval")
    try check(dismissed.advance(activeSeconds: 1, context: .available, at: start)?.kind == .eyes, "dismissed cue must return after a new interval")

    var deferred = CueScheduler(configuration: .test)
    try check(deferred.advance(activeSeconds: 20, context: .busy, at: start) == nil, "busy work must defer")
    try check(deferred.advance(activeSeconds: 0, context: .busy, at: start.addingTimeInterval(9)) == nil, "busy deferral must hold")
    try check(deferred.advance(activeSeconds: 0, context: .busy, at: start.addingTimeInterval(10))?.kind == .eyes, "busy deferral must be bounded")

    var naturalPause = CueScheduler(configuration: .test)
    _ = naturalPause.advance(activeSeconds: 19, context: .available, at: start)
    naturalPause.registerNaturalPause(seconds: 120)
    try check(naturalPause.advance(activeSeconds: 1, context: .available, at: start) == nil, "natural pause must clear eye and movement debt")
    try check(naturalPause.advance(activeSeconds: 40, context: .available, at: start)?.kind == .breathing, "natural pause must not fake breathing completion")

    var repeating = CueScheduler(configuration: CueScheduleConfiguration(enabledKinds: [.breathing]))
    try check(repeating.advance(activeSeconds: 7199, context: .available, at: start) == nil, "breathing too early")
    guard let firstBreath = repeating.advance(activeSeconds: 1, context: .available, at: start) else {
        throw CheckFailure(description: "missing two-hour cue")
    }
    try check(firstBreath.totalDuration == 120, "scheduled breathing duration")
    repeating.complete(firstBreath, at: start)
    try check(repeating.advance(activeSeconds: 7200, context: .inactive, at: start) == nil, "idle must not count")
    try check(repeating.advance(activeSeconds: 7199, context: .available, at: start) == nil, "fresh interval required")
    try check(repeating.advance(activeSeconds: 1, context: .available, at: start)?.kind == .breathing, "repeat same day")
    repeating.dismiss(firstBreath)
    try check(repeating.advance(activeSeconds: 7200, context: .busy, at: start) == nil, "defer busy breathing")
    repeating.updateBreathing(length: .one, frequency: .halfHour)
    try check(repeating.advance(activeSeconds: 1799, context: .available, at: start) == nil, "old pending cue must clear")
    try check(repeating.advance(activeSeconds: 1, context: .available, at: start)?.totalDuration == 60, "custom cue")

    var eyeOnlyConfig = CueScheduleConfiguration.test
    eyeOnlyConfig.enabledKinds = [.eyes]
    var eyeOnly = CueScheduler(configuration: eyeOnlyConfig)
    try check(eyeOnly.advance(activeSeconds: 60, context: .available, at: start)?.kind == .eyes, "disabled protocols must stay disabled")
}

do {
    try runChecks()
    print("AmbientResetCoreChecks: PASS")
} catch {
    fputs("AmbientResetCoreChecks: FAIL — \(error)\n", stderr)
    exit(1)
}
