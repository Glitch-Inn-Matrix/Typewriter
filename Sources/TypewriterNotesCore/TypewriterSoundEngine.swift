@preconcurrency import AVFoundation
import Foundation

public enum TypewriterSoundEvent: Sendable {
    case keyStrike
    case spacebar
    case backspace
    case carriageReturn
    case marginBell
    case tabStop
    case paperFeed
}

/// Deterministic seeded PRNG for consistent, organic foley synthesis.
private struct SplitMix64 {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func nextUInt64() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    mutating func nextFloat() -> Float {
        let v = Float(nextUInt64() >> 40) / Float(1 << 24)
        return v * 2.0 - 1.0
    }
}

/// Second-order IIR biquad resonator for modeling physical platen, paper, and chassis modes.
private struct ModalResonator {
    private let b0: Float
    private let b1: Float
    private let b2: Float
    private let a1: Float
    private let a2: Float
    private var x1: Float = 0
    private var x2: Float = 0
    private var y1: Float = 0
    private var y2: Float = 0

    init(centerFreq: Float, q: Float, sampleRate: Float) {
        let omega = 2.0 * Float.pi * min(centerFreq, sampleRate * 0.45) / sampleRate
        let sinW = sinf(omega)
        let cosW = cosf(omega)
        let alpha = sinW / (2.0 * max(0.3, q))

        let a0 = 1.0 + alpha
        self.b0 = (sinW * 0.5) / a0
        self.b1 = 0.0
        self.b2 = (-sinW * 0.5) / a0
        self.a1 = (-2.0 * cosW) / a0
        self.a2 = (1.0 - alpha) / a0
    }

    mutating func process(_ x: Float) -> Float {
        let y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2 = x1
        x1 = x
        y2 = y1
        y1 = y
        return y
    }
}

public enum TypewriterSoundSynthesis {
    public static let sampleRate: Double = 44100.0

    public static func makeBuffer(
        event: TypewriterSoundEvent,
        profile: SoundProfile,
        variant: Int = 0
    ) -> AVAudioPCMBuffer? {
        let samples = synthesizeSamples(event: event, profile: profile, variant: variant)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)) else {
            return nil
        }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        if let channel = buffer.floatChannelData?[0] {
            for i in 0..<samples.count {
                channel[i] = samples[i]
            }
        }
        return buffer
    }

    public static func synthesizeSamples(
        event: TypewriterSoundEvent,
        profile: SoundProfile,
        variant: Int = 0
    ) -> [Float] {
        let sr = Float(sampleRate)
        let seed = UInt64(bitPattern: Int64(variant + 17)) &* 0x517CC1B727220A95 ^ UInt64(abs(profile.rawValue.hashValue))
        var rng = SplitMix64(seed: seed)

        let pitchScale: Float
        let crispness: Float
        let decayFactor: Float
        switch profile {
        case .underwoodNo5:
            // Classic heavy cast-iron desktop standard
            pitchScale = 0.94
            crispness = 1.0
            decayFactor = 1.0
        case .olympiaSM3:
            // Snappy precision portable, slightly brighter steel slap
            pitchScale = 1.12
            crispness = 1.24
            decayFactor = 1.15
        case .remingtonQuiet:
            // Muffled rubber platen & dampened keybar return
            pitchScale = 0.84
            crispness = 0.62
            decayFactor = 1.45
        }

        switch event {
        case .keyStrike:
            // 4-stage mechanical keystrike:
            // 1) Keycap linkage trip (0..5ms)
            // 2) Escapement tick (5..10ms)
            // 3) Steel slug impact on paper + hard rubber platen CRACK/CLACK (9..25ms)
            // 4) Typebar settle back onto felt rest (29..52ms)
            let duration: Float = 0.064
            let count = Int(sr * duration)
            var out = [Float](repeating: 0, count: count)

            let varShift = 1.0 + Float((variant % 9) - 4) * 0.038
            let strikeOffset = 0.008 + Float(variant % 3) * 0.0012
            let settleOffset = 0.029 + Float(variant % 4) * 0.0022

            // Physical modal resonators for platen, frame, and paper snap
            var keyTripFilter = ModalResonator(centerFreq: 3100 * pitchScale * varShift, q: 2.2, sampleRate: sr)
            var platenLowRes = ModalResonator(centerFreq: 315 * pitchScale * varShift, q: 2.6, sampleRate: sr)
            var platenMidRes = ModalResonator(centerFreq: 960 * pitchScale * varShift, q: 3.1, sampleRate: sr)
            var slugMetalRes = ModalResonator(centerFreq: 2450 * pitchScale * varShift, q: 3.6, sampleRate: sr)
            var paperSnapRes = ModalResonator(centerFreq: 5200 * varShift, q: 1.8, sampleRate: sr)
            var basketSettleRes = ModalResonator(centerFreq: 680 * pitchScale, q: 2.0, sampleRate: sr)

            for i in 0..<count {
                let t = Float(i) / sr
                let n = rng.nextFloat()

                // Stage 1: dry mechanical linkage click at t=0
                let tripEnv = expf(-t * 480.0 * decayFactor)
                let tripExcite = (i < 6 ? 0.9 : 0.0) + n * tripEnv * 0.65
                let tripSig = keyTripFilter.process(tripExcite) * 0.36 * crispness

                // Stage 2: steel type-slug striking cotton paper on hard rubber platen
                var impactSig: Float = 0
                if t >= strikeOffset {
                    let dt = t - strikeOffset
                    let pulse: Float = dt < 0.00045 ? 1.0 : 0.0
                    let noiseBurst = n * expf(-dt * 340.0 * decayFactor)
                    let excite = pulse * 1.45 + noiseBurst * 0.85

                    let lowBody = platenLowRes.process(excite) * 0.82
                    let midClack = platenMidRes.process(excite) * 0.72
                    let metalSlap = slugMetalRes.process(excite) * 0.54 * crispness
                    let paperCrack = paperSnapRes.process(noiseBurst) * 0.44 * crispness
                    impactSig = lowBody + midClack + metalSlap + paperCrack
                }

                // Stage 3: typebar dropping softly into felt rest
                var settleSig: Float = 0
                if t >= settleOffset {
                    let dt = t - settleOffset
                    let settleNoise = n * expf(-dt * 260.0 * decayFactor)
                    settleSig = basketSettleRes.process(settleNoise) * 0.20
                }

                let raw = tripSig + impactSig + settleSig
                out[i] = tanh(raw * 1.35) * 0.88
            }
            return normalizePeak(out, targetPeak: 0.84)

        case .spacebar:
            // Wide bakelite/wood spacebar: deeper hollow thump + escapement tooth snap + spring return
            let duration: Float = 0.078
            let count = Int(sr * duration)
            var out = [Float](repeating: 0, count: count)

            let varShift = 1.0 + Float((variant % 5) - 2) * 0.03
            var barWoodRes = ModalResonator(centerFreq: 215 * pitchScale * varShift, q: 2.3, sampleRate: sr)
            var barHollowRes = ModalResonator(centerFreq: 520 * pitchScale * varShift, q: 2.5, sampleRate: sr)
            var escapementSnap = ModalResonator(centerFreq: 2150 * pitchScale, q: 3.2, sampleRate: sr)
            var springReturn = ModalResonator(centerFreq: 1380 * pitchScale, q: 2.4, sampleRate: sr)

            for i in 0..<count {
                let t = Float(i) / sr
                let n = rng.nextFloat()

                let impulse: Float = i < 8 ? 1.0 : 0.0
                let thumpExcite = impulse * 1.1 + n * expf(-t * 175.0 * decayFactor) * 0.7
                let barBody = barWoodRes.process(thumpExcite) * 0.92 + barHollowRes.process(thumpExcite) * 0.45

                // Crisp escapement advance tick 4ms in
                var escSig: Float = 0
                if t >= 0.004 {
                    let dt = t - 0.004
                    let eEx = (dt < 0.0003 ? 1.0 : 0.0) + n * expf(-dt * 420.0) * 0.65
                    escSig = escapementSnap.process(eEx) * 0.46 * crispness
                }

                // Spring return click 30ms in
                var retSig: Float = 0
                if t >= 0.030 {
                    let dt = t - 0.030
                    retSig = springReturn.process(n * expf(-dt * 320.0)) * 0.22
                }

                out[i] = tanh((barBody + escSig + retSig) * 1.25)
            }
            return normalizePeak(out, targetPeak: 0.78)

        case .backspace:
            // Heavy steel pawl catching carriage rack & shifting 1 column back
            let duration: Float = 0.068
            let count = Int(sr * duration)
            var out = [Float](repeating: 0, count: count)

            var pawlRes = ModalResonator(centerFreq: 1950 * pitchScale, q: 3.5, sampleRate: sr)
            var rackRes = ModalResonator(centerFreq: 420 * pitchScale, q: 2.4, sampleRate: sr)
            var latchRes = ModalResonator(centerFreq: 3100 * pitchScale, q: 3.0, sampleRate: sr)

            for i in 0..<count {
                let t = Float(i) / sr
                let n = rng.nextFloat()

                let ex1 = (i < 5 ? 1.0 : 0.0) + n * expf(-t * 360.0) * 0.6
                var sig = pawlRes.process(ex1) * 0.55 * crispness + rackRes.process(ex1) * 0.50

                if t >= 0.014 {
                    let dt = t - 0.014
                    let ex2 = (dt < 0.0004 ? 0.9 : 0.0) + n * expf(-dt * 310.0) * 0.5
                    sig += latchRes.process(ex2) * 0.42 * crispness + rackRes.process(ex2) * 0.30
                }
                out[i] = tanh(sig * 1.2)
            }
            return normalizePeak(out, targetPeak: 0.74)

        case .carriageReturn:
            // Classic 3-part Underwood carriage return:
            // 1) Lever slap + line-feed roller pawl CLICK-CLACK (0..45ms)
            // 2) Rapid carriage rail zip/ratchet (40..235ms)
            // 3) Solid iron left-margin stop THUNK + spring settle (235..390ms)
            let duration: Float = 0.40
            let count = Int(sr * duration)
            var out = [Float](repeating: 0, count: count)

            var leverClick = ModalResonator(centerFreq: 2250 * pitchScale, q: 3.2, sampleRate: sr)
            var lineFeedRes = ModalResonator(centerFreq: 780 * pitchScale, q: 2.8, sampleRate: sr)
            var ratchetRes = ModalResonator(centerFreq: 2850 * pitchScale, q: 3.6, sampleRate: sr)
            var railBedRes = ModalResonator(centerFreq: 1180 * pitchScale, q: 1.5, sampleRate: sr)
            var stopBodyRes = ModalResonator(centerFreq: 165 * pitchScale, q: 2.6, sampleRate: sr)
            var stopSteelRes = ModalResonator(centerFreq: 980 * pitchScale, q: 3.0, sampleRate: sr)

            // 16 accelerating-then-decelerating ratchet teeth between 40ms and 230ms
            let tickTimes: [Float] = (0..<16).map { idx in
                let frac = Float(idx) / 15.0
                return 0.040 + frac * 0.188 + sinf(frac * .pi) * 0.004
            }

            for i in 0..<count {
                let t = Float(i) / sr
                let n = rng.nextFloat()
                var sig: Float = 0

                // 1) Lever engagement at t=0 + line feed advance click at t=0.022
                if t < 0.055 {
                    let ex = (i < 6 ? 1.0 : 0.0) + n * expf(-t * 280.0) * 0.65
                    sig += leverClick.process(ex) * 0.55 * crispness
                }
                if t >= 0.020 && t < 0.075 {
                    let dt = t - 0.020
                    let ex = (dt < 0.0005 ? 1.1 : 0.0) + n * expf(-dt * 240.0) * 0.6
                    sig += lineFeedRes.process(ex) * 0.60
                }

                // 2) Carriage slide across steel bearings + ratchet zip
                if t >= 0.036 && t < 0.238 {
                    let env = sinf(.pi * (t - 0.036) / 0.202)
                    sig += railBedRes.process(n) * env * 0.22
                }
                for (idx, tt) in tickTimes.enumerated() where t >= tt && t < tt + 0.015 {
                    let dt = t - tt
                    let impulse: Float = dt < 0.00035 ? 1.0 : 0.0
                    let toothAmp: Float = 0.34 + Float(idx % 2) * 0.10
                    sig += ratchetRes.process(impulse + n * expf(-dt * 420.0) * 0.6) * toothAmp * crispness
                }

                // 3) Solid iron margin-stop THUNK at t=0.236
                if t >= 0.236 {
                    let dt = t - 0.236
                    let impact: Float = dt < 0.0009 ? 1.5 : 0.0
                    let stopEx = impact + n * expf(-dt * 120.0 * decayFactor) * 0.75
                    sig += stopBodyRes.process(stopEx) * 1.15
                    sig += stopSteelRes.process(stopEx) * 0.52 * crispness
                }

                out[i] = tanh(sig * 1.15)
            }
            return normalizePeak(out, targetPeak: 0.86)

        case .marginBell:
            // Classic desk typewriter brass dome bell with crisp clapper ping
            let duration: Float = 0.72
            let count = Int(sr * duration)
            var out = [Float](repeating: 0, count: count)

            let base: Float = profile == .olympiaSM3 ? 2760.0 : (profile == .remingtonQuiet ? 2290.0 : 2520.0)
            var clapperRes = ModalResonator(centerFreq: 4800, q: 2.5, sampleRate: sr)

            for i in 0..<count {
                let t = Float(i) / sr
                let n = rng.nextFloat()

                // Slight beating pair on fundamental for real stamped-bell shimmer
                let p1 = sinf(2 * .pi * base * t) * expf(-t * 4.8) * 0.44
                let p1b = sinf(2 * .pi * (base + 3.2) * t) * expf(-t * 5.1) * 0.22
                let p2 = sinf(2 * .pi * (base * 1.98) * t) * expf(-t * 8.2) * 0.24
                let p3 = sinf(2 * .pi * (base * 2.96) * t) * expf(-t * 13.5) * 0.13
                let p4 = sinf(2 * .pi * (base * 4.12) * t) * expf(-t * 21.0) * 0.07

                let clapperEx = (i < 4 ? 1.2 : 0.0) + n * expf(-t * 520.0) * 0.7
                let clapper = clapperRes.process(clapperEx) * 0.35

                let level: Float = profile == .remingtonQuiet ? 0.62 : 0.90
                out[i] = tanh((p1 + p1b + p2 + p3 + p4 + clapper) * level)
            }
            return normalizePeak(out, targetPeak: 0.76)

        case .tabStop:
            // Short carriage release glide + sharp metal tab stop clack
            let duration: Float = 0.13
            let count = Int(sr * duration)
            var out = [Float](repeating: 0, count: count)

            var glideRes = ModalResonator(centerFreq: 1350 * pitchScale, q: 1.6, sampleRate: sr)
            var stopRes = ModalResonator(centerFreq: 540 * pitchScale, q: 2.8, sampleRate: sr)
            var latchRes = ModalResonator(centerFreq: 2350 * pitchScale, q: 3.4, sampleRate: sr)

            for i in 0..<count {
                let t = Float(i) / sr
                let n = rng.nextFloat()
                var sig: Float = 0

                if t < 0.058 {
                    let env = sinf(.pi * t / 0.058)
                    sig += glideRes.process(n) * env * 0.28
                }
                if t >= 0.056 {
                    let dt = t - 0.056
                    let ex = (dt < 0.0005 ? 1.3 : 0.0) + n * expf(-dt * 260.0) * 0.7
                    sig += stopRes.process(ex) * 0.75 + latchRes.process(ex) * 0.55 * crispness
                }
                out[i] = tanh(sig * 1.2)
            }
            return normalizePeak(out, targetPeak: 0.76)

        case .paperFeed:
            // Crisp cotton sheet sliding around rubber platen + 3 light roller clicks
            let duration: Float = 0.24
            let count = Int(sr * duration)
            var out = [Float](repeating: 0, count: count)

            var paperBrush = ModalResonator(centerFreq: 2900, q: 0.9, sampleRate: sr)
            var paperBody = ModalResonator(centerFreq: 950, q: 1.1, sampleRate: sr)
            var rollerTick = ModalResonator(centerFreq: 1450 * pitchScale, q: 2.8, sampleRate: sr)

            let rollerTimes: [Float] = [0.025, 0.075, 0.125]

            for i in 0..<count {
                let t = Float(i) / sr
                let n = rng.nextFloat()
                let env = sinf(.pi * min(1.0, t / duration)) * expf(-t * 3.8)
                var sig = (paperBrush.process(n) * 0.55 + paperBody.process(n) * 0.35) * env

                for rt in rollerTimes where t >= rt && t < rt + 0.016 {
                    let dt = t - rt
                    let ex = (dt < 0.0004 ? 0.65 : 0.0) + n * expf(-dt * 340.0) * 0.35
                    sig += rollerTick.process(ex) * 0.24
                }
                out[i] = tanh(sig * 1.1)
            }
            return normalizePeak(out, targetPeak: 0.62)
        }
    }

    private static func normalizePeak(_ samples: [Float], targetPeak: Float) -> [Float] {
        var maxVal: Float = 0
        for s in samples {
            let a = abs(s)
            if a > maxVal { maxVal = a }
        }
        guard maxVal > 0.0001 else { return samples }
        let scale = targetPeak / maxVal
        return samples.map { max(-1.0, min(1.0, $0 * scale)) }
    }
}

@MainActor
public final class TypewriterSoundEngine {
    public static let shared = TypewriterSoundEngine()

    private let engine = AVAudioEngine()
    private var strikePlayers: [AVAudioPlayerNode] = []
    private var nextStrikeIndex = 0
    private let returnPlayer = AVAudioPlayerNode()
    private let bellPlayer = AVAudioPlayerNode()

    private var cachedProfile: SoundProfile?
    private var cachedBuffers: [TypewriterSoundEvent: [AVAudioPCMBuffer]] = [:]
    private var isStarted = false

    public var isEnabled: Bool = true
    public var volume: Double = 0.78 {
        didSet {
            engine.mainMixerNode.outputVolume = Float(max(0.0, min(1.0, volume)))
        }
    }
    public var profile: SoundProfile = .underwoodNo5 {
        didSet {
            if cachedProfile != profile {
                rebuildBuffers(for: profile)
            }
        }
    }

    private init() {
        setupEngine()
        rebuildBuffers(for: profile)
    }

    private func setupEngine() {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: TypewriterSoundSynthesis.sampleRate, channels: 1) else {
            return
        }
        let mixer = engine.mainMixerNode
        for _ in 0..<14 {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: mixer, format: format)
            strikePlayers.append(player)
        }

        engine.attach(returnPlayer)
        engine.connect(returnPlayer, to: mixer, format: format)

        engine.attach(bellPlayer)
        engine.connect(bellPlayer, to: mixer, format: format)

        mixer.outputVolume = Float(volume)
        do {
            try engine.start()
            isStarted = true
        } catch {
            isStarted = false
        }
    }

    private func rebuildBuffers(for profile: SoundProfile) {
        cachedProfile = profile
        var map: [TypewriterSoundEvent: [AVAudioPCMBuffer]] = [:]
        map[.keyStrike] = (0..<10).compactMap {
            TypewriterSoundSynthesis.makeBuffer(event: .keyStrike, profile: profile, variant: $0)
        }
        map[.spacebar] = (0..<4).compactMap {
            TypewriterSoundSynthesis.makeBuffer(event: .spacebar, profile: profile, variant: $0)
        }
        map[.backspace] = (0..<3).compactMap {
            TypewriterSoundSynthesis.makeBuffer(event: .backspace, profile: profile, variant: $0)
        }
        if let ret = TypewriterSoundSynthesis.makeBuffer(event: .carriageReturn, profile: profile) {
            map[.carriageReturn] = [ret]
        }
        if let bell = TypewriterSoundSynthesis.makeBuffer(event: .marginBell, profile: profile) {
            map[.marginBell] = [bell]
        }
        if let tab = TypewriterSoundSynthesis.makeBuffer(event: .tabStop, profile: profile) {
            map[.tabStop] = [tab]
        }
        if let feed = TypewriterSoundSynthesis.makeBuffer(event: .paperFeed, profile: profile) {
            map[.paperFeed] = [feed]
        }
        cachedBuffers = map
    }

    public func play(_ event: TypewriterSoundEvent) {
        guard isEnabled, volume > 0.01 else { return }
        if !isStarted || !engine.isRunning {
            try? engine.start()
            isStarted = engine.isRunning
        }
        guard isStarted else { return }
        guard let variants = cachedBuffers[event], !variants.isEmpty else { return }

        let buffer = variants[Int.random(in: 0..<variants.count)]

        switch event {
        case .marginBell:
            if bellPlayer.isPlaying { bellPlayer.stop() }
            bellPlayer.volume = 0.95
            bellPlayer.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
            bellPlayer.play()

        case .carriageReturn:
            if returnPlayer.isPlaying { returnPlayer.stop() }
            returnPlayer.volume = 1.0
            returnPlayer.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
            returnPlayer.play()

        default:
            guard !strikePlayers.isEmpty else { return }
            let player = strikePlayers[nextStrikeIndex]
            nextStrikeIndex = (nextStrikeIndex + 1) % strikePlayers.count

            if event == .keyStrike || event == .spacebar {
                player.volume = Float.random(in: 0.84...1.02)
            } else {
                player.volume = 0.95
            }

            if player.isPlaying {
                player.stop()
            }
            player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
            player.play()
        }
    }
}
