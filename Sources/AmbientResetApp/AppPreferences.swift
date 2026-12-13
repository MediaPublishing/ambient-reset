import AmbientResetCore
import Foundation

enum ScreenGlowIntensity: String, CaseIterable, Identifiable {
    case subtle
    case balanced
    case vivid

    var id: Self { self }

    var title: String {
        switch self {
        case .subtle: "Subtle"
        case .balanced: "Balanced"
        case .vivid: "Vivid"
        }
    }

    var multiplier: Double {
        switch self {
        case .subtle: 0.64
        case .balanced: 0.92
        case .vivid: 1.16
        }
    }
}

enum GlowPalette: String, CaseIterable, Identifiable {
    case arctic
    case pearl
    case sage
    case dawn
    case dusk

    var id: Self { self }

    var title: String {
        switch self {
        case .arctic: "Arctic"
        case .pearl: "Pearl"
        case .sage: "Sage"
        case .dawn: "Dawn"
        case .dusk: "Dusk"
        }
    }
}

@MainActor
final class AppPreferences: ObservableObject {
    private static let maximumRecordedCompletions = 9_999

    private enum Key {
        static let breathingEnabled = "breathingEnabled"
        static let eyesEnabled = "eyesEnabled"
        static let movementEnabled = "movementEnabled"
        static let audioEnabled = "audioEnabled"
        static let screenGlowEnabled = "screenGlowEnabled"
        static let screenGlowIntensity = "screenGlowIntensity"
        static let glowPalette = "glowPalette"
        static let didShowFirstCue = "didShowFirstCue"
        static let pauseUntil = "pauseUntil"
        static let completedToday = "completedToday"
        static let completedDay = "completedDay"
        static let breathingLength = "breathingLengthMinutes"
        static let breathingFrequency = "breathingFrequencyMinutes"
    }

    private let defaults: UserDefaults

    @Published var breathingEnabled: Bool { didSet { defaults.set(breathingEnabled, forKey: Key.breathingEnabled) } }
    @Published var eyesEnabled: Bool { didSet { defaults.set(eyesEnabled, forKey: Key.eyesEnabled) } }
    @Published var movementEnabled: Bool { didSet { defaults.set(movementEnabled, forKey: Key.movementEnabled) } }
    @Published var audioEnabled: Bool { didSet { defaults.set(audioEnabled, forKey: Key.audioEnabled) } }
    @Published var screenGlowEnabled: Bool { didSet { defaults.set(screenGlowEnabled, forKey: Key.screenGlowEnabled) } }
    @Published var screenGlowIntensity: ScreenGlowIntensity {
        didSet { defaults.set(screenGlowIntensity.rawValue, forKey: Key.screenGlowIntensity) }
    }
    @Published var glowPalette: GlowPalette {
        didSet { defaults.set(glowPalette.rawValue, forKey: Key.glowPalette) }
    }
    @Published var pauseUntil: Date? { didSet { defaults.set(pauseUntil, forKey: Key.pauseUntil) } }
    @Published private(set) var completedToday: Int

    var didShowFirstCue: Bool {
        get { defaults.bool(forKey: Key.didShowFirstCue) }
        set { defaults.set(newValue, forKey: Key.didShowFirstCue) }
    }

    @Published var breathingLength: BreathingLength {
        didSet { defaults.set(breathingLength.rawValue, forKey: Key.breathingLength) }
    }
    @Published var breathingFrequency: BreathingFrequency {
        didSet { defaults.set(breathingFrequency.rawValue, forKey: Key.breathingFrequency) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Key.breathingEnabled: true,
            Key.eyesEnabled: true,
            Key.movementEnabled: true,
            Key.audioEnabled: false,
            Key.screenGlowEnabled: true,
            Key.screenGlowIntensity: ScreenGlowIntensity.balanced.rawValue,
            Key.glowPalette: GlowPalette.arctic.rawValue
        ])

        breathingEnabled = defaults.bool(forKey: Key.breathingEnabled)
        breathingLength = BreathingLength(rawValue: defaults.integer(forKey: Key.breathingLength)) ?? .two
        breathingFrequency = BreathingFrequency(rawValue: defaults.integer(forKey: Key.breathingFrequency)) ?? .twoHours
        eyesEnabled = defaults.bool(forKey: Key.eyesEnabled)
        movementEnabled = defaults.bool(forKey: Key.movementEnabled)
        audioEnabled = defaults.bool(forKey: Key.audioEnabled)
        screenGlowEnabled = defaults.bool(forKey: Key.screenGlowEnabled)
        screenGlowIntensity = ScreenGlowIntensity(
            rawValue: defaults.string(forKey: Key.screenGlowIntensity) ?? ""
        ) ?? .balanced
        glowPalette = GlowPalette(
            rawValue: defaults.string(forKey: Key.glowPalette) ?? ""
        ) ?? .arctic
        pauseUntil = defaults.object(forKey: Key.pauseUntil) as? Date

        let storedDay = defaults.object(forKey: Key.completedDay) as? Date
        if let storedDay, Calendar.current.isDateInToday(storedDay) {
            let storedCompletions = defaults.integer(forKey: Key.completedToday)
            completedToday = min(max(0, storedCompletions), Self.maximumRecordedCompletions)
            if completedToday != storedCompletions {
                defaults.set(completedToday, forKey: Key.completedToday)
            }
        } else {
            completedToday = 0
            defaults.set(Date(), forKey: Key.completedDay)
            defaults.set(0, forKey: Key.completedToday)
        }
    }

    var enabledKinds: Set<CueKind> {
        var kinds: Set<CueKind> = []
        if breathingEnabled { kinds.insert(.breathing) }
        if eyesEnabled { kinds.insert(.eyes) }
        if movementEnabled { kinds.insert(.movement) }
        return kinds
    }

    var isPaused: Bool {
        guard let pauseUntil else { return false }
        return pauseUntil > Date()
    }

    func recordCompletion() {
        if let storedDay = defaults.object(forKey: Key.completedDay) as? Date,
           !Calendar.current.isDateInToday(storedDay) {
            completedToday = 0
        }
        completedToday = min(completedToday + 1, Self.maximumRecordedCompletions)
        defaults.set(completedToday, forKey: Key.completedToday)
        defaults.set(Date(), forKey: Key.completedDay)
    }

    func resetFirstRunCue() {
        didShowFirstCue = false
    }
}
