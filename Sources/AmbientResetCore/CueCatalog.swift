import Foundation

public enum CueCatalog {
    private static let inhale = CuePhase(
        title: "Breathe in",
        duration: 3,
        role: .inhale,
        symbolName: "circle"
    )
    private static let topUp = CuePhase(
        title: "A little more",
        duration: 1.5,
        role: .topUp,
        symbolName: "circle.fill"
    )
    private static let exhale = CuePhase(
        title: "Long breath out",
        duration: 6,
        role: .exhale,
        symbolName: "circle.dotted"
    )
    private static let rest = CuePhase(
        title: "Easy",
        duration: 0.5,
        role: .pause,
        symbolName: "sparkles"
    )

    public static let firstRunBreathingDemo = CueDefinition(
        kind: .breathing,
        title: "First breathing reset",
        shortTitle: "Breathe",
        phases: Array(repeating: [inhale, topUp, exhale, rest], count: 3).flatMap { $0 }
    )

    public static func cue(for kind: CueKind, breathingLength: BreathingLength = .two) -> CueDefinition {
        switch kind {
        case .breathing:
            // Five complete twelve-second cycles per minute, including the easy phase.
            let easy = CuePhase(title: rest.title, duration: 1.5, role: rest.role, symbolName: rest.symbolName)
            return CueDefinition(
                kind: .breathing,
                title: "Breathing · \(breathingLength.rawValue) min",
                shortTitle: "Breathe",
                phases: Array(repeating: [inhale, topUp, exhale, easy], count: breathingLength.rawValue * 5).flatMap { $0 }
            )
        case .eyes:
            return CueDefinition(
                kind: .eyes,
                title: "Distance focus",
                shortTitle: "Look far",
                phases: [
                    CuePhase(
                        title: "Look into the distance",
                        duration: 20,
                        role: .lookFar,
                        symbolName: "eye"
                    )
                ]
            )
        case .movement:
            return CueDefinition(
                kind: .movement,
                title: "Light movement",
                shortTitle: "Walk 2 min",
                phases: [
                    CuePhase(
                        title: "Stand and walk",
                        duration: 120,
                        role: .move,
                        symbolName: "figure.walk"
                    )
                ]
            )
        case .movementAndEyes:
            return CueDefinition(
                kind: .movementAndEyes,
                title: "Eyes and movement",
                shortTitle: "Move + look far",
                phases: [
                    CuePhase(
                        title: "Stand up and look far",
                        duration: 20,
                        role: .lookFar,
                        symbolName: "eye"
                    ),
                    CuePhase(
                        title: "Keep walking",
                        duration: 100,
                        role: .move,
                        symbolName: "figure.walk"
                    )
                ]
            )
        }
    }
}
