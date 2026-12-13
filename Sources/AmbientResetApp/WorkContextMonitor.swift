import AmbientResetCore
import CoreGraphics
import Foundation

struct WorkContextSample {
    let idleSeconds: TimeInterval
    let context: WorkContext
}

enum WorkContextMonitor {
    static func sample() -> WorkContextSample {
        let sourceState = CGEventSourceStateID.combinedSessionState
        let keyboardIdle = CGEventSource.secondsSinceLastEventType(sourceState, eventType: .keyDown)
        let mouseIdle = CGEventSource.secondsSinceLastEventType(sourceState, eventType: .mouseMoved)
        let dragIdle = min(
            CGEventSource.secondsSinceLastEventType(sourceState, eventType: .leftMouseDragged),
            CGEventSource.secondsSinceLastEventType(sourceState, eventType: .rightMouseDragged)
        )
        let inputIdle = min(keyboardIdle, mouseIdle, dragIdle)

        if inputIdle >= 20 {
            return WorkContextSample(idleSeconds: inputIdle, context: .inactive)
        }

        if keyboardIdle < 2 || dragIdle < 2 {
            return WorkContextSample(idleSeconds: inputIdle, context: .busy)
        }

        return WorkContextSample(idleSeconds: inputIdle, context: .available)
    }
}
