import AVFoundation
import UIKit

/// Plays short, cartoon-y sound effects and light haptics for game events.
///
/// Sounds are synthesised in-memory (simple sine tones with an envelope) so the
/// app needs no bundled audio files. A single `AVAudioEngine` + player node is
/// reused for every effect.
final class SoundManager {
    static let shared = SoundManager()

    enum Effect {
        case select
        case move
        case capture
        case check
        case castle
        case promote
        case win
        case lose
        case draw
    }

    /// Toggles sound effects. Haptics follow the same switch.
    var isEnabled: Bool = true

    /// Toggles the looping background music independently of effects.
    var isMusicEnabled: Bool = true {
        didSet {
            guard isMusicEnabled != oldValue else { return }
            if isMusicEnabled { startMusic() } else { stopMusic() }
        }
    }

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let musicPlayer = AVAudioPlayerNode()
    private let sampleRate: Double = 44_100
    private let format: AVAudioFormat
    private var buffers: [Effect: AVAudioPCMBuffer] = [:]
    private var musicBuffer: AVAudioPCMBuffer?
    private var didConfigureSession = false
    private var isMusicPlaying = false

    private init() {
        format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        engine.attach(player)
        engine.attach(musicPlayer)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.connect(musicPlayer, to: engine.mainMixerNode, format: format)
        musicPlayer.volume = 0.35
        buildBuffers()
        musicBuffer = buildMusicBuffer()
    }

    // MARK: - Public

    func play(_ effect: Effect) {
        guard isEnabled, let buffer = buffers[effect] else { return }
        startEngineIfNeeded()
        if !player.isPlaying { player.play() }
        player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        haptic(for: effect)
    }

    /// Starts the looping background music if enabled and not already playing.
    func startMusic() {
        guard isMusicEnabled, !isMusicPlaying, let musicBuffer else { return }
        startEngineIfNeeded()
        musicPlayer.scheduleBuffer(musicBuffer, at: nil, options: [.loops], completionHandler: nil)
        musicPlayer.play()
        isMusicPlaying = true
    }

    /// Stops the background music.
    func stopMusic() {
        guard isMusicPlaying else { return }
        musicPlayer.stop()
        isMusicPlaying = false
    }

    // MARK: - Engine lifecycle

    private func startEngineIfNeeded() {
        configureSessionIfNeeded()
        guard !engine.isRunning else { return }
        do {
            try engine.start()
        } catch {
            // Audio is non-essential; silently ignore failures.
        }
    }

    private func configureSessionIfNeeded() {
        guard !didConfigureSession else { return }
        didConfigureSession = true
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    // MARK: - Haptics

    private func haptic(for effect: Effect) {
        switch effect {
        case .select:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .move, .castle, .promote:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .capture:
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        case .check:
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case .win:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .lose, .draw:
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
    }

    // MARK: - Synthesis

    private func buildBuffers() {
        // Each note is (frequency Hz, duration seconds).
        buffers[.select]  = makeBuffer([(880, 0.05)], volume: 0.18)
        buffers[.move]    = makeBuffer([(523.25, 0.07)], volume: 0.25)
        buffers[.capture] = makeBuffer([(196, 0.10), (130.81, 0.10)], volume: 0.32)
        buffers[.check]   = makeBuffer([(987.77, 0.10), (0, 0.04), (987.77, 0.12)], volume: 0.30)
        buffers[.castle]  = makeBuffer([(392, 0.08), (523.25, 0.10)], volume: 0.26)
        buffers[.promote] = makeBuffer([(523.25, 0.08), (659.25, 0.08), (783.99, 0.12)], volume: 0.28)
        buffers[.win]     = makeBuffer([(523.25, 0.12), (659.25, 0.12), (783.99, 0.12), (1046.5, 0.22)], volume: 0.30)
        buffers[.lose]    = makeBuffer([(440, 0.14), (349.23, 0.14), (261.63, 0.28)], volume: 0.30)
        buffers[.draw]    = makeBuffer([(523.25, 0.16), (523.25, 0.20)], volume: 0.26)
    }

    /// Builds a PCM buffer from a list of notes, applying a short attack/decay
    /// envelope to each note so it sounds soft rather than clicky.
    private func makeBuffer(_ notes: [(Double, Double)], volume: Double) -> AVAudioPCMBuffer? {
        let totalDuration = notes.reduce(0) { $0 + $1.1 }
        let totalFrames = AVAudioFrameCount(totalDuration * sampleRate)
        guard totalFrames > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: totalFrames) else {
            return nil
        }
        buffer.frameLength = totalFrames
        guard let channel = buffer.floatChannelData?[0] else { return nil }

        var frame = 0
        for (freq, dur) in notes {
            let noteFrames = Int(dur * sampleRate)
            let attack = Int(0.005 * sampleRate)
            let release = max(1, Int(0.4 * Double(noteFrames)))
            for i in 0..<noteFrames {
                guard frame < Int(totalFrames) else { break }
                var amp = 1.0
                if i < attack {
                    amp = Double(i) / Double(attack)
                } else if i > noteFrames - release {
                    amp = Double(noteFrames - i) / Double(release)
                }
                let t = Double(i) / sampleRate
                let value = freq > 0 ? sin(2 * .pi * freq * t) : 0
                channel[frame] = Float(value * amp * volume)
                frame += 1
            }
        }
        return buffer
    }

    // MARK: - Background music synthesis

    /// Builds one seamless loop of gentle, cartoon-y background music: a soft
    /// triangle-wave melody over a simple chord progression, rendered into a
    /// single buffer that `musicPlayer` loops forever.
    private func buildMusicBuffer() -> AVAudioPCMBuffer? {
        let beat = 0.5                       // seconds per beat (120 BPM)
        // Melody: (frequency Hz, beats). 0 == rest. A cheerful little C-major tune.
        let melody: [(Double, Double)] = [
            (523.25, 1), (659.25, 1), (783.99, 1), (659.25, 1),   // C E G E
            (587.33, 1), (698.46, 1), (587.33, 2),                 // D F D
            (493.88, 1), (587.33, 1), (698.46, 1), (587.33, 1),   // B D F D
            (523.25, 2), (0, 2),                                   // C  rest
            (783.99, 1), (880.00, 1), (783.99, 1), (659.25, 1),   // G A G E
            (698.46, 1), (659.25, 1), (587.33, 2),                 // F E D
            (523.25, 1), (659.25, 1), (587.33, 1), (493.88, 1),   // C E D B
            (523.25, 2), (0, 2)                                    // C  rest
        ]
        // Bass line: one root note per bar (4 beats), matching the harmony.
        let bass: [(Double, Double)] = [
            (130.81, 4),  // C
            (146.83, 4),  // D
            (123.47, 4),  // B
            (130.81, 4),  // C
            (196.00, 4),  // G
            (174.61, 4),  // F
            (130.81, 4),  // C
            (130.81, 4)   // C
        ]

        let totalBeats = melody.reduce(0) { $0 + $1.1 }
        let totalFrames = AVAudioFrameCount(totalBeats * beat * sampleRate)
        guard totalFrames > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: totalFrames) else {
            return nil
        }
        buffer.frameLength = totalFrames
        guard let channel = buffer.floatChannelData?[0] else { return nil }

        // Clear, then layer melody and bass.
        for i in 0..<Int(totalFrames) { channel[i] = 0 }
        renderVoice(melody, beat: beat, into: channel, totalFrames: Int(totalFrames),
                    volume: 0.22, harmonic: triangleSample)
        renderVoice(bass, beat: beat, into: channel, totalFrames: Int(totalFrames),
                    volume: 0.16, harmonic: { sin($0) })
        return buffer
    }

    /// Renders a sequence of notes into an existing channel buffer (additive),
    /// using the given waveform and a soft per-note envelope.
    private func renderVoice(_ notes: [(Double, Double)],
                             beat: Double,
                             into channel: UnsafeMutablePointer<Float>,
                             totalFrames: Int,
                             volume: Double,
                             harmonic: (Double) -> Double) {
        var frame = 0
        for (freq, beats) in notes {
            let noteFrames = Int(beats * beat * sampleRate)
            let attack = Int(0.02 * sampleRate)
            let release = max(1, Int(0.25 * Double(noteFrames)))
            for i in 0..<noteFrames {
                guard frame < totalFrames else { return }
                if freq > 0 {
                    var amp = 1.0
                    if i < attack {
                        amp = Double(i) / Double(attack)
                    } else if i > noteFrames - release {
                        amp = Double(noteFrames - i) / Double(release)
                    }
                    let t = Double(i) / sampleRate
                    let value = harmonic(2 * .pi * freq * t)
                    channel[frame] += Float(value * amp * volume)
                }
                frame += 1
            }
        }
    }

    /// A soft triangle wave for the melody voice.
    private func triangleSample(_ phase: Double) -> Double {
        let x = phase / (2 * .pi)
        let frac = x - floor(x)
        return 4 * abs(frac - 0.5) - 1
    }
}
