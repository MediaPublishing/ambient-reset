import AmbientResetCore
import AVFoundation
import Foundation

@MainActor
protocol TonePlaying {
    func play(for role: CuePhaseRole) -> Bool
    func stop()
}

@MainActor
final class TonePlayer: TonePlaying {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var playbackID: UUID?
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!

    init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0.18
    }

    func stop() {
        playbackID = nil
        player.stop()
        engine.stop()
    }

    func play(for role: CuePhaseRole) -> Bool {
        guard let buffer = buffer(for: role) else { return false }
        let id = UUID()
        playbackID = id
        do {
            if !engine.isRunning { try engine.start() }
            player.stop()
            player.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { @Sendable [weak self] _ in
                Task { @MainActor in
                    guard let self, self.playbackID == id else { return }
                    self.stop()
                }
            }
            player.play()
            return true
        } catch {
            stop()
            return false
        }
    }

    func buffer(for role: CuePhaseRole) -> AVAudioPCMBuffer? {
        let sampleRate = format.sampleRate
        let frequency: Double
        let duration: Double

        switch role {
        case .inhale:
            frequency = 392
            duration = 0.20
        case .topUp:
            frequency = 523
            duration = 0.13
        case .exhale:
            frequency = 262
            duration = 0.26
        case .lookFar:
            frequency = 440
            duration = 0.16
        case .move:
            frequency = 330
            duration = 0.16
        case .pause:
            return nil
        }

        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let samples = buffer.floatChannelData?[0] else { return nil }

        buffer.frameLength = frameCount
        for frame in 0..<Int(frameCount) {
            let progress = Double(frame) / Double(frameCount)
            let envelope = sin(.pi * progress)
            samples[frame] = Float(sin(2 * .pi * frequency * Double(frame) / sampleRate) * envelope * 0.16)
        }

        return buffer
    }
}
