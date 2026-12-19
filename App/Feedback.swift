import AVFoundation
import GameCore
import UIKit

/// `FeedbackCue` を端末の振動にする。部品は使い回し、次に備えて温めておく。
@MainActor
final class Haptics {
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)

    func play(_ cue: FeedbackCue) {
        let generator = switch cue {
        case .light: light
        case .medium: medium
        case .heavy: heavy
        }
        generator.impactOccurred()
        generator.prepare()
    }
}

/// `SoundCue` を鳴らす。音は仮の物で、短く減衰する波をその場で作る。
///
/// 端末の消音スイッチに従い、ほかのアプリの音楽を止めない。
@MainActor
final class SoundPlayer {
    /// 音 1 つの中身。`notes` を順に重ねて鳴らす。
    private struct Tone {
        var notes: [Double]
        /// 次の音までの間（秒）。
        var spacing = 0.06
        /// 1 音の長さ（秒）。
        var length = 0.12
        var volume = 0.25
    }

    private static let sampleRate = 44_100.0
    /// 同時に鳴らせる数。前の音が残っていても次を重ねられる。
    private static let voiceCount = 4

    private let engine = AVAudioEngine()
    private let voices: [AVAudioPlayerNode]
    private let format: AVAudioFormat?
    private var buffers: [SoundCue: AVAudioPCMBuffer] = [:]
    private var nextVoice = 0

    init() {
        voices = (0 ..< Self.voiceCount).map { _ in AVAudioPlayerNode() }
        format = AVAudioFormat(standardFormatWithSampleRate: Self.sampleRate, channels: 1)
        voices.forEach(engine.attach)
    }

    /// 鳴らす。端末の都合で鳴らせなければ、その音は飛ばす。起きたことは目でも分かる。
    func play(_ cue: SoundCue) {
        guard let buffer = buffer(for: cue) else { return }
        do {
            try startEngine()
            let voice = voices[nextVoice]
            nextVoice = (nextVoice + 1) % voices.count
            voice.scheduleBuffer(buffer, at: nil, options: .interrupts)
            try voice.playAudio()
        } catch {
            engine.stop()
        }
    }

    /// 最初の音と、電話などで止まったあとの次の音で動かし直す。
    private func startEngine() throws {
        guard !engine.isRunning else { return }
        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.ambient)
        try audioSession.setActive(true)
        for voice in voices {
            try engine.connectNode(voice, to: engine.mainMixerNode, format: format)
        }
        try engine.start()
    }

    private func buffer(for cue: SoundCue) -> AVAudioPCMBuffer? {
        if let ready = buffers[cue] {
            return ready
        }
        let made = Self.makeBuffer(Self.tone(for: cue), format: format)
        buffers[cue] = made
        return made
    }

    /// 珍しい出来事ほど、音の数が増えて長くなる。
    private static func tone(for cue: SoundCue) -> Tone {
        switch cue {
        case .row: Tone(notes: [880], length: 0.07, volume: 0.15)
        case .batch(.small): Tone(notes: [660, 880], spacing: 0.03)
        case .batch(.medium): Tone(notes: [523, 659, 784], spacing: 0.035)
        case .batch(.large): Tone(notes: [392, 523, 659, 784], spacing: 0.04, volume: 0.3)
        case .purchase: Tone(notes: [587, 880], spacing: 0.08)
        case .gold: Tone(notes: [988, 1_319, 1_568], spacing: 0.06, length: 0.25)
        case .trash: Tone(notes: [294, 440, 587], spacing: 0.05, length: 0.2, volume: 0.3)
        case .milestone: Tone(notes: [523, 659, 784, 1_047], spacing: 0.09, length: 0.3)
        case .inboxZero:
            Tone(notes: [392, 523, 659, 784, 1_047], spacing: 0.11, length: 0.6, volume: 0.3)
        case .completed:
            Tone(notes: [392, 523, 659, 784, 1_047, 1_319], spacing: 0.15, length: 1, volume: 0.3)
        }
    }

    private static func makeBuffer(_ tone: Tone, format: AVAudioFormat?) -> AVAudioPCMBuffer? {
        let seconds = Double(tone.notes.count - 1) * tone.spacing + tone.length
        let frameCount = AVAudioFrameCount(seconds * sampleRate)
        guard let format,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let samples = buffer.floatChannelData?[0]
        else { return nil }
        buffer.frameLength = frameCount
        for frame in 0 ..< Int(frameCount) {
            let time = Double(frame) / sampleRate
            samples[frame] = Float(sample(of: tone, at: time))
        }
        return buffer
    }

    /// 立ち上がりを 3 ミリ秒でならし、終わりに向けて減衰させる。どちらも雑音を防ぐため。
    private static func sample(of tone: Tone, at time: Double) -> Double {
        tone.notes.enumerated().reduce(0) { sum, note in
            let age = time - Double(note.offset) * tone.spacing
            guard age >= 0, age < tone.length else { return sum }
            let attack = min(age / 0.003, 1)
            let decay = exp(-4 * age / tone.length) * (1 - age / tone.length)
            return sum + sin(2 * .pi * note.element * age) * attack * decay * tone.volume
        }
    }
}
