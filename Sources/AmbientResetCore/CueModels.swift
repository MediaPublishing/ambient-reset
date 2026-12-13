import Foundation

public enum CueKind: String, Codable, CaseIterable, Hashable, Sendable {
    case breathing
    case eyes
    case movement
    case movementAndEyes

    public var includedKinds: Set<CueKind> {
        switch self {
        case .movementAndEyes:
            return [.eyes, .movement]
        default:
            return [self]
        }
    }
}

public enum CuePhaseRole: String, Codable, Equatable, Sendable {
    case inhale
    case topUp
    case exhale
    case pause
    case lookFar
    case move
}

public struct CuePhase: Codable, Equatable, Sendable {
    public let title: String
    public let duration: TimeInterval
    public let role: CuePhaseRole
    public let symbolName: String

    public init(title: String, duration: TimeInterval, role: CuePhaseRole, symbolName: String) {
        self.title = title
        self.duration = duration
        self.role = role
        self.symbolName = symbolName
    }
}

public struct CueDefinition: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let kind: CueKind
    public let title: String
    public let shortTitle: String
    public let phases: [CuePhase]

    public init(
        id: UUID = UUID(),
        kind: CueKind,
        title: String,
        shortTitle: String,
        phases: [CuePhase]
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.shortTitle = shortTitle
        self.phases = phases
    }

    public var includedKinds: Set<CueKind> { kind.includedKinds }
    public var totalDuration: TimeInterval { phases.reduce(0) { $0 + $1.duration } }
}

public enum WorkContext: Equatable, Sendable {
    case inactive
    case available
    case busy

    public var countsAsActive: Bool { self != .inactive }
    public var shouldDefer: Bool { self == .busy }
}

public enum BreathingLength: Int, CaseIterable, Sendable {
    case one = 1, two = 2, three = 3, five = 5
}

public enum BreathingFrequency: Int, CaseIterable, Sendable {
    case halfHour = 30, hourly = 60, twoHours = 120, threeHours = 180, fourHours = 240
    public var seconds: TimeInterval { TimeInterval(rawValue * 60) }
}

public struct CueScheduleConfiguration: Equatable, Sendable {
    public var eyeInterval: TimeInterval
    public var movementInterval: TimeInterval
    public var breathingInterval: TimeInterval
    public var breathingLength: BreathingLength
    public var maximumBusyDeferral: TimeInterval
    public var enabledKinds: Set<CueKind>

    public init(
        eyeInterval: TimeInterval = 30 * 60,
        movementInterval: TimeInterval = 60 * 60,
        breathingInterval: TimeInterval = BreathingFrequency.twoHours.seconds,
        breathingLength: BreathingLength = .two,
        maximumBusyDeferral: TimeInterval = 10 * 60,
        enabledKinds: Set<CueKind> = [.breathing, .eyes, .movement]
    ) {
        self.eyeInterval = eyeInterval
        self.movementInterval = movementInterval
        self.breathingInterval = breathingInterval
        self.breathingLength = breathingLength
        self.maximumBusyDeferral = maximumBusyDeferral
        self.enabledKinds = enabledKinds
    }

    public static let standard = CueScheduleConfiguration()

    public static let test = CueScheduleConfiguration(
        eyeInterval: 20,
        movementInterval: 40,
        breathingInterval: 60,
        maximumBusyDeferral: 10
    )
}
