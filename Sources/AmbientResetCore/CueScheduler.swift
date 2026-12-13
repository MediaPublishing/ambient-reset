import Foundation

public struct CueScheduler: Sendable {
    public var configuration: CueScheduleConfiguration

    private var eyeActiveSeconds: TimeInterval = 0
    private var movementActiveSeconds: TimeInterval = 0
    private var breathingActiveSeconds: TimeInterval = 0
    private var pendingKinds: Set<CueKind> = []
    private var deferredSince: Date?
    public init(configuration: CueScheduleConfiguration = .standard) {
        self.configuration = configuration
    }

    public mutating func advance(
        activeSeconds: TimeInterval,
        context: WorkContext,
        at date: Date = Date()
    ) -> CueDefinition? {
        guard context.countsAsActive else { return nil }

        let delta = max(0, activeSeconds)
        eyeActiveSeconds += delta
        movementActiveSeconds += delta
        if configuration.enabledKinds.contains(.breathing) { breathingActiveSeconds += delta }

        refreshPending()
        guard !pendingKinds.isEmpty else {
            deferredSince = nil
            return nil
        }

        if context.shouldDefer {
            if deferredSince == nil { deferredSince = date }
            if let deferredSince,
               date.timeIntervalSince(deferredSince) < configuration.maximumBusyDeferral {
                return nil
            }
        }

        deferredSince = nil
        return nextCue()
    }

    public mutating func registerNaturalPause(seconds: TimeInterval) {
        guard seconds >= 20 else { return }

        eyeActiveSeconds = 0
        pendingKinds.remove(.eyes)

        if seconds >= 120 {
            movementActiveSeconds = 0
            pendingKinds.remove(.movement)
        }
    }

    public mutating func complete(_ cue: CueDefinition, at _: Date = Date()) {
        dismiss(cue)
    }

    public mutating func dismiss(_ cue: CueDefinition) {
        for kind in cue.includedKinds {
            switch kind {
            case .eyes:
                eyeActiveSeconds = 0
                pendingKinds.remove(.eyes)
            case .movement:
                movementActiveSeconds = 0
                pendingKinds.remove(.movement)
            case .breathing:
                breathingActiveSeconds = 0
                pendingKinds.remove(.breathing)
            case .movementAndEyes:
                break
            }
        }
        deferredSince = nil
    }

    public mutating func updateEnabledKinds(_ enabledKinds: Set<CueKind>) {
        guard configuration.enabledKinds != enabledKinds else { return }
        configuration.enabledKinds = enabledKinds
        pendingKinds = pendingKinds.filter { enabledKinds.contains($0) }
        if !enabledKinds.contains(.breathing) { breathingActiveSeconds = 0 }
        if pendingKinds.isEmpty { deferredSince = nil }
    }

    public mutating func updateBreathing(length: BreathingLength, frequency: BreathingFrequency) {
        configuration.breathingLength = length
        guard configuration.breathingInterval != frequency.seconds else { return }
        configuration.breathingInterval = frequency.seconds
        breathingActiveSeconds = 0
        pendingKinds.remove(.breathing)
        if pendingKinds.isEmpty { deferredSince = nil }
    }

    public func timeRemaining(for kind: CueKind) -> TimeInterval {
        switch kind {
        case .eyes:
            return max(0, configuration.eyeInterval - eyeActiveSeconds)
        case .movement:
            return max(0, configuration.movementInterval - movementActiveSeconds)
        case .breathing:
            return max(0, configuration.breathingInterval - breathingActiveSeconds)
        case .movementAndEyes:
            return min(timeRemaining(for: .eyes), timeRemaining(for: .movement))
        }
    }

    private mutating func refreshPending() {
        if configuration.enabledKinds.contains(.eyes), eyeActiveSeconds >= configuration.eyeInterval {
            pendingKinds.insert(.eyes)
        }

        if configuration.enabledKinds.contains(.movement),
           movementActiveSeconds >= configuration.movementInterval {
            pendingKinds.insert(.movement)
        }

        if configuration.enabledKinds.contains(.breathing),
           breathingActiveSeconds >= configuration.breathingInterval {
            pendingKinds.insert(.breathing)
        }
    }

    private func nextCue() -> CueDefinition? {
        if pendingKinds.contains(.breathing) {
            return CueCatalog.cue(for: .breathing, breathingLength: configuration.breathingLength)
        }

        if pendingKinds.contains(.eyes), pendingKinds.contains(.movement) {
            return CueCatalog.cue(for: .movementAndEyes)
        }

        if pendingKinds.contains(.movement) {
            return CueCatalog.cue(for: .movement)
        }

        if pendingKinds.contains(.eyes) {
            return CueCatalog.cue(for: .eyes)
        }

        return nil
    }
}
