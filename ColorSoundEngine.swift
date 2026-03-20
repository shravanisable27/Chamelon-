@preconcurrency import AVFoundation

@MainActor
final class ColorSoundEngine {


    static let shared = ColorSoundEngine()

  
    private let engine = AVAudioEngine()
    private let mixer  = AVAudioMixerNode()

 
    private var lastAuraFamily: String = ""


    private init() {
        engine.attach(mixer)
        engine.connect(mixer, to: engine.mainMixerNode, format: nil)

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)

        try? engine.start()
    }

    func play(for data: ColorEmotionData) {
        let profile = SoundProfile.profile(for: data.colorName)
        scheduleNote(profile: profile, volume: 0.55, duration: 0.9)
    }

    func playAura(for data: ColorEmotionData) {
        let family = colorFamily(data.colorName)
        guard family != lastAuraFamily else { return }
        lastAuraFamily = family
        let profile = SoundProfile.profile(for: data.colorName)
        scheduleNote(profile: profile, volume: 0.22, duration: 0.55)
    }

    func playHuntSuccess() {
        let notes: [(freq: Float, delay: Double)] = [
            (523.25, 0.00),
            (659.26, 0.18),
            (783.99, 0.36),
        ]
        Task { @MainActor in
            for note in notes {
                if note.delay > 0 {
                    try? await Task.sleep(nanoseconds: UInt64(note.delay * 1_000_000_000))
                }
                self.scheduleNote(
                    profile: SoundProfile(
                        frequency: note.freq,
                        harmonics: [1.0, 0.3],
                        attack: 0.04,
                        decay: 0.35
                    ),
                    volume: 0.65,
                    duration: 0.45
                )
            }
        }
    }

    func playFilterToggle() {
        scheduleNote(
            profile: SoundProfile(
                frequency: 880,
                harmonics: [1.0, 0.2],
                attack: 0.02,
                decay: 0.25
            ),
            volume: 0.30,
            duration: 0.30
        )
    }

    private func scheduleNote(profile: SoundProfile, volume: Float, duration: Double) {
        guard engine.isRunning else { return }

        let sampleRate: Double = 44_100
        let frameCount = AVAudioFrameCount(sampleRate * duration)

        guard
            let format      = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
            let buffer      = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
            let channelData = buffer.floatChannelData?[0]
        else { return }

        buffer.frameLength = frameCount

        let attackFrames  = Int(sampleRate * Double(profile.attack))
        let decayFrames   = Int(sampleRate * Double(profile.decay))
        let totalFrames   = Int(frameCount)
        let releaseStart  = attackFrames + decayFrames

        for frame in 0 ..< totalFrames {

            let env: Float
            if frame < attackFrames {
            
                env = Float(frame) / Float(max(1, attackFrames))
            } else if frame < releaseStart {
                
                let t = Float(frame - attackFrames) / Float(max(1, decayFrames))
                env = 1.0 - t * 0.6
            } else {
              
                let tailFrames = totalFrames - releaseStart
                let t = Float(frame - releaseStart) / Float(max(1, tailFrames))
                env = 0.4 * (1.0 - t)
            }

            let tSec: Float = Float(frame) / Float(sampleRate)
            var sample: Float = 0

            for (idx, amplitude) in profile.harmonics.enumerated() {
                let harmonic = Float(idx + 1)
                let pitchMod: Float = profile.vibratoDepth > 0
                    ? 1.0 + profile.vibratoDepth * sin(2.0 * .pi * profile.vibratoRate * tSec)
                    : 1.0
                sample += amplitude * sin(2.0 * .pi * profile.frequency * harmonic * pitchMod * tSec)
            }

            channelData[frame] = sample * env * volume
        }

        let playerNode = AVAudioPlayerNode()
        engine.attach(playerNode)
        engine.connect(playerNode, to: mixer, format: format)

        playerNode.scheduleBuffer(buffer) {
            Task { @MainActor [weak self] in
                self?.engine.detach(playerNode)
            }
        }

        playerNode.play()
    }

    private func colorFamily(_ name: String) -> String {
        switch name {
        case "Red", "Dark Red":                         return "red"
        case "Pink", "Light Pink", "Peach":             return "pink"
        case "Orange":                                   return "orange"
        case "Yellow", "Gold", "Cream":                 return "yellow"
        case "Green", "Bright Green", "Mint", "Olive":  return "green"
        case "Blue", "Sky Blue", "Dark Blue", "Teal":   return "blue"
        case "Purple", "Lavender", "Violet":             return "purple"
        default:                                         return "neutral"
        }
    }
}

struct SoundProfile {

    let frequency: Float
    let harmonics: [Float]
    let attack: Float
    let decay: Float
    var vibratoRate: Float = 0
    var vibratoDepth: Float = 0

    static func profile(for colorName: String) -> SoundProfile {
        switch colorName {
        case "Red":
            return SoundProfile(frequency: 196.00,
                                harmonics: [1.0, 0.70, 0.45, 0.25, 0.12],
                                attack: 0.01, decay: 0.18)

        case "Dark Red":
            return SoundProfile(frequency: 164.81,
                                harmonics: [1.0, 0.65, 0.38, 0.18],
                                attack: 0.02, decay: 0.22)
        case "Pink":
            return SoundProfile(frequency: 880.00,
                                harmonics: [1.0, 0.28, 0.08],
                                attack: 0.03, decay: 0.30,
                                vibratoRate: 6.0, vibratoDepth: 0.005)

        case "Light Pink":
            return SoundProfile(frequency: 783.99,
                                harmonics: [1.0, 0.22, 0.06],
                                attack: 0.03, decay: 0.28,
                                vibratoRate: 5.5, vibratoDepth: 0.004)

        case "Orange":
            return SoundProfile(frequency: 261.63,
                                harmonics: [1.0, 0.55, 0.28, 0.10],
                                attack: 0.02, decay: 0.20)

        case "Peach":
            return SoundProfile(frequency: 293.66,
                                harmonics: [1.0, 0.38, 0.14],
                                attack: 0.04, decay: 0.26)

        case "Yellow":
            return SoundProfile(frequency: 659.26,
                                harmonics: [1.0, 0.40, 0.15],
                                attack: 0.02, decay: 0.22,
                                vibratoRate: 5.0, vibratoDepth: 0.003)

        case "Gold":
            return SoundProfile(frequency: 587.33,
                                harmonics: [1.0, 0.50, 0.22, 0.08],
                                attack: 0.02, decay: 0.30)

        case "Cream":
            return SoundProfile(frequency: 523.25,
                                harmonics: [1.0, 0.30, 0.08],
                                attack: 0.05, decay: 0.35)

        case "Green":
            return SoundProfile(frequency: 392.00,
                                harmonics: [1.0, 0.18, 0.42, 0.08],
                                attack: 0.04, decay: 0.28)

        case "Bright Green":
            return SoundProfile(frequency: 440.00,
                                harmonics: [1.0, 0.22, 0.38, 0.10],
                                attack: 0.03, decay: 0.24)

        case "Mint":
            return SoundProfile(frequency: 493.88,
                                harmonics: [1.0, 0.14, 0.06],
                                attack: 0.04, decay: 0.30,
                                vibratoRate: 4.5, vibratoDepth: 0.003)

        case "Olive":
            return SoundProfile(frequency: 329.63,
                                harmonics: [1.0, 0.35, 0.52, 0.15],
                                attack: 0.05, decay: 0.32)

        case "Blue":
            return SoundProfile(frequency: 440.00,
                                harmonics: [1.0, 0.08, 0.55, 0.04],
                                attack: 0.01, decay: 0.45)

        case "Sky Blue":
            return SoundProfile(frequency: 587.33,
                                harmonics: [1.0, 0.06, 0.42],
                                attack: 0.02, decay: 0.50,
                                vibratoRate: 3.5, vibratoDepth: 0.003)

        case "Dark Blue":
            return SoundProfile(frequency: 196.00,
                                harmonics: [1.0, 0.12, 0.28],
                                attack: 0.03, decay: 0.55)

        case "Teal":
            return SoundProfile(frequency: 349.23,
                                harmonics: [1.0, 0.10, 0.44, 0.06],
                                attack: 0.02, decay: 0.40)

        case "Purple":
            return SoundProfile(frequency: 880.00,
                                harmonics: [1.0, 0.35, 0.12],
                                attack: 0.06, decay: 0.50,
                                vibratoRate: 5.8, vibratoDepth: 0.008)

        case "Lavender":
            return SoundProfile(frequency: 783.99,
                                harmonics: [1.0, 0.25, 0.08],
                                attack: 0.07, decay: 0.55,
                                vibratoRate: 5.2, vibratoDepth: 0.007)

        case "Violet":
            return SoundProfile(frequency: 466.16,
                                harmonics: [1.0, 0.40, 0.18, 0.06],
                                attack: 0.05, decay: 0.45,
                                vibratoRate: 6.2, vibratoDepth: 0.009)
        case "Brown":
            return SoundProfile(frequency: 130.81,
                                harmonics: [1.0, 0.55, 0.30, 0.12],
                                attack: 0.03, decay: 0.35)

        case "Grey":
            return SoundProfile(frequency: 146.83,
                                harmonics: [1.0, 0.30, 0.12],
                                attack: 0.04, decay: 0.40)

        case "White":
            return SoundProfile(frequency: 523.25,
                                harmonics: [1.0, 0.05],
                                attack: 0.06, decay: 0.60)

        case "Black":
            return SoundProfile(frequency: 110.00,
                                harmonics: [1.0, 0.20, 0.08],
                                attack: 0.02, decay: 0.50)

        default:
            return SoundProfile(frequency: 261.63,
                                harmonics: [1.0, 0.30],
                                attack: 0.03, decay: 0.30)
        }
    }
}
