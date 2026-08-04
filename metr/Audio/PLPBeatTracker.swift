//
//  PLPBeatTracker.swift
//  metr
//
//  A Swift port of the Predominant Local Pulse (PLP) real-time beat tracker
//  from the Python reference implementation (`realtimeplp.py`, adapted from
//  Meier, Chiu & Müller, "A Real-Time Beat Tracking System with Zero Latency
//  and Enhanced Controllability", TISMIR 2024). Each type below mirrors its
//  Python dataclass counterpart one-to-one so the two can be read side by
//  side; deviations from the reference are called out where they occur.
//
//  Runs on the real-time audio thread (see MicrophoneCapture), so every type
//  here is `nonisolated` to opt out of this project's app-wide MainActor
//  default (SWIFT_DEFAULT_ACTOR_ISOLATION) — hopping to the main actor from
//  an audio render callback would risk glitches.
//

import Accelerate
import Foundation

/// A focused reimplementation of `scipy.signal.find_peaks(x, prominence:)`,
/// covering only what `PredominantLocalPulse` needs: local maxima filtered by
/// topographic prominence (height above the higher of its two flanking
/// valleys). Unlike scipy, plateau (flat-top) maxima aren't specially
/// handled, since audio-derived novelty/pulse curves are continuous-valued
/// and exact-equality plateaus don't occur in practice.
nonisolated enum Peaks {
    static func pick(_ signal: [Float], minProminence: Float = 0.01) -> [Int] {
        localMaxima(signal).filter { prominence(signal, peak: $0) >= minProminence }
    }

    private static func localMaxima(_ x: [Float]) -> [Int] {
        guard x.count > 2 else { return [] }
        var maxima: [Int] = []
        for i in 1..<(x.count - 1) where x[i - 1] < x[i] && x[i] > x[i + 1] {
            maxima.append(i)
        }
        return maxima
    }

    private static func prominence(_ x: [Float], peak: Int) -> Float {
        var leftMin = x[peak]
        var i = peak - 1
        while i >= 0 && x[i] <= x[peak] {
            leftMin = min(leftMin, x[i])
            i -= 1
        }
        var rightMin = x[peak]
        var j = peak + 1
        while j < x.count && x[j] <= x[peak] {
            rightMin = min(rightMin, x[j])
            j += 1
        }
        return x[peak] - max(leftMin, rightMin)
    }
}

/// Beat Activation (spectral flux novelty curve) from audio input.
///
/// Every call to `process` slides a fresh `H`-sample block into an
/// `N`-sample analysis window, takes its magnitude spectrum, and reduces it
/// to a single novelty scalar via log-compressed spectral flux with an
/// adaptive local-average baseline. One call in, one `Float?` novelty value
/// out — matching the 1:1 block-to-scalar cadence of the Python reference.
nonisolated final class BeatActivation {
    private let N: Int
    private let H: Int
    private let gamma: Float = 1000
    private let M = 10

    private var windowBuffer: [Float]
    private var laBuffer: [Float]
    private var yLast: [Float]?

    private let hannWindow: [Float]
    private let log2N: vDSP_Length
    private let fftSetup: FFTSetup

    init(N: Int, H: Int) {
        precondition(N > 0 && (N & (N - 1)) == 0, "N must be a power of two for vDSP_fft_zrip")
        self.N = N
        self.H = H
        windowBuffer = [Float](repeating: 0, count: N)
        laBuffer = [Float](repeating: 0, count: M)
        hannWindow = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized, count: N, isHalfWindow: false)
        log2N = vDSP_Length(log2(Float(N)))
        fftSetup = vDSP_create_fftsetup(log2N, FFTRadix(kFFTRadix2))!
    }

    deinit {
        vDSP_destroy_fftsetup(fftSetup)
    }

    /// Processes one `H`-sample audio block. Returns `nil` on the very first
    /// call only — there's no previous spectrum yet to diff against, exactly
    /// mirroring the reference's one-hop warm-up (there, `_Y_last` starts as
    /// numpy's `_NoValue` sentinel, which makes the first `np.diff` produce
    /// an empty array).
    func process(_ audioFrame: [Float]) -> Float? {
        rollWindowBuffer(audioFrame)
        let magnitude = magnitudeSpectrum()
        let yFrame = magnitude.map { log(1 + gamma * $0) }

        guard let previous = yLast else {
            yLast = yFrame
            return nil
        }
        yLast = yFrame

        var nov: Float = 0
        for k in 0..<yFrame.count {
            let diff = yFrame[k] - previous[k]
            if diff > 0 { nov += diff }
        }

        let la = localAverage(nov)
        return max(nov - la, 0)
    }

    private func rollWindowBuffer(_ frame: [Float]) {
        precondition(frame.count == H)
        windowBuffer.removeFirst(H)
        windowBuffer.append(contentsOf: frame)
    }

    private func localAverage(_ nov: Float) -> Float {
        laBuffer.removeFirst()
        laBuffer.append(nov)
        return laBuffer.reduce(0, +) / Float(M)
    }

    private func magnitudeSpectrum() -> [Float] {
        var windowed = [Float](repeating: 0, count: N)
        vDSP.multiply(windowBuffer, hannWindow, result: &windowed)

        // Pack the real signal into split-complex form (the standard trick
        // vDSP's real FFT expects): adjacent sample pairs become the
        // real/imaginary parts of N/2 complex bins.
        var real = [Float](repeating: 0, count: N / 2)
        var imag = [Float](repeating: 0, count: N / 2)
        for i in 0..<(N / 2) {
            real[i] = windowed[2 * i]
            imag[i] = windowed[2 * i + 1]
        }

        var magnitudes = [Float](repeating: 0, count: N / 2 + 1)
        real.withUnsafeMutableBufferPointer { realPtr in
            imag.withUnsafeMutableBufferPointer { imagPtr in
                var split = DSPSplitComplex(realp: realPtr.baseAddress!, imagp: imagPtr.baseAddress!)
                vDSP_fft_zrip(fftSetup, &split, 1, log2N, FFTDirection(FFT_FORWARD))

                // vDSP_fft_zrip folds DC and Nyquist into realp[0]/imagp[0];
                // unpack them and halve the remaining bins to match a
                // standard (unscaled) FFT magnitude.
                magnitudes[0] = abs(realPtr[0]) / 2
                magnitudes[N / 2] = abs(imagPtr[0]) / 2
                for k in 1..<(N / 2) {
                    let re = realPtr[k] / 2
                    let im = imagPtr[k] / 2
                    magnitudes[k] = (re * re + im * im).squareRoot()
                }
            }
        }
        return magnitudes
    }
}

/// Complex value for one candidate tempo bin, produced once per hop.
nonisolated struct TempogramFrame {
    var real: [Float]
    var imag: [Float]
}

/// Tempogram from beat-activation input: a Fourier-style correlation of the
/// recent novelty curve against a bank of candidate tempi (`Theta`, in BPM).
///
/// Optimization vs. the Python reference: there, the complex exponential
/// kernel `win[n] * exp(-2πi·(Theta[k]/60)·(n/framerate))` is recomputed from
/// scratch on every call. Since `Theta`, `win`, and `framerate` are all fixed
/// at construction, this port precomputes that (K × N) kernel matrix once and
/// reduces each hop to a matrix-vector multiply — mathematically identical,
/// but the difference between "recompute ~100k complex exponentials per hop"
/// and "one vDSP matrix multiply per hop", which real-time operation on a
/// phone needs.
nonisolated final class Tempogram {
    let N: Int
    private let K: Int
    private var tempoBuffer: [Float]
    private let expReal: [Float]  // (K x N), row-major
    private let expImag: [Float]

    private(set) var tempogramFrame: TempogramFrame

    init(nTime: Double, framerate: Double, theta: [Float]) {
        N = Int((nTime * framerate).rounded())
        K = theta.count
        tempoBuffer = [Float](repeating: 0, count: N)
        tempogramFrame = TempogramFrame(real: [Float](repeating: 0, count: K), imag: [Float](repeating: 0, count: K))

        let win = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized, count: N, isHalfWindow: false)
        var eReal = [Float](repeating: 0, count: K * N)
        var eImag = [Float](repeating: 0, count: K * N)
        for k in 0..<K {
            let omega = Double(theta[k]) / 60.0  // candidate tempo in Hz
            for n in 0..<N {
                let t = Double(n) / framerate  // seconds
                let angle = -2.0 * .pi * omega * t
                let w = Double(win[n])
                eReal[k * N + n] = Float(w * cos(angle))
                eImag[k * N + n] = Float(w * sin(angle))
            }
        }
        expReal = eReal
        expImag = eImag
    }

    /// Advances the tempo buffer by one novelty-frame and recomputes the
    /// tempogram. Passing `nil` (the activation's one-hop warm-up) leaves the
    /// buffer untouched, mirroring the reference's `if len(activation_frame)
    /// != 0` guard.
    func process(_ activation: Float?) {
        halfWindowMethod(activation)

        var xReal = [Float](repeating: 0, count: K)
        var xImag = [Float](repeating: 0, count: K)
        expReal.withUnsafeBufferPointer { erPtr in
            tempoBuffer.withUnsafeBufferPointer { tbPtr in
                xReal.withUnsafeMutableBufferPointer { outPtr in
                    vDSP_mmul(erPtr.baseAddress!, 1, tbPtr.baseAddress!, 1, outPtr.baseAddress!, 1, vDSP_Length(K), 1, vDSP_Length(N))
                }
            }
        }
        expImag.withUnsafeBufferPointer { eiPtr in
            tempoBuffer.withUnsafeBufferPointer { tbPtr in
                xImag.withUnsafeMutableBufferPointer { outPtr in
                    vDSP_mmul(eiPtr.baseAddress!, 1, tbPtr.baseAddress!, 1, outPtr.baseAddress!, 1, vDSP_Length(K), 1, vDSP_Length(N))
                }
            }
        }
        tempogramFrame = TempogramFrame(real: xReal, imag: xImag)
    }

    /// Only the left half of the buffer ever holds real data; the right half
    /// stays zero forever, standing in for "the future", which real-time
    /// operation can't know yet. This is the core trick that lets a
    /// classically offline, whole-signal PLP analysis run causally.
    private func halfWindowMethod(_ activation: Float?) {
        guard let activation else { return }
        let half = N / 2
        for i in 0..<(half - 1) {
            tempoBuffer[i] = tempoBuffer[i + 1]
        }
        tempoBuffer[half - 1] = activation
    }
}

/// Real-time Predominant Local Pulse: turns the tempogram's strongest
/// candidate tempo each hop into a phase-aligned cosine kernel, and
/// continuously re-lays that kernel across a rolling pulse-curve buffer.
/// Peaks in the accumulated buffer, read at a fixed `cursor` position, are
/// the detected beats.
nonisolated final class PredominantLocalPulse {
    private let N: Int
    private let theta: [Float]
    private let framerate: Double
    private let cursor: Int
    private let win: [Float]

    private var pulseBuffer: [Float]
    private var lastBeatDistance = 1_000_000_000
    private var maxPeakAmplitude: Float = -1

    private(set) var currentTempo: Float = 0
    private(set) var stability: Float = 0

    init(nTime: Double, framerate: Double, theta: [Float], lookahead: Int) {
        N = Int((nTime * framerate).rounded())
        self.theta = theta
        self.framerate = framerate
        cursor = N / 2 + lookahead
        win = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized, count: N, isHalfWindow: false)
        pulseBuffer = [Float](repeating: 0, count: N)
    }

    /// Consumes this hop's tempogram frame: shifts the pulse buffer by one
    /// novelty-frame, then adds a fresh full-length kernel built from
    /// whichever candidate tempo currently has the strongest tempogram
    /// magnitude (its phase comes along for free from that bin's complex
    /// value). Repeated across hops, kernels built from stable, correct
    /// tempo/phase estimates reinforce each other at the true beat
    /// positions; the Hann taper lets stale ones fade out as the buffer
    /// rolls on.
    func process(_ tempogram: TempogramFrame) {
        for i in 0..<(N - 1) {
            pulseBuffer[i] = pulseBuffer[i + 1]
        }
        pulseBuffer[N - 1] = 0

        var bestK = 0
        var bestMagnitude: Float = -.infinity
        for k in 0..<theta.count {
            let re = tempogram.real[k]
            let im = tempogram.imag[k]
            let magnitude = (re * re + im * im).squareRoot()
            if magnitude > bestMagnitude {
                bestMagnitude = magnitude
                bestK = k
            }
        }

        let tempo = theta[bestK]
        let omega = Double(tempo) / 60.0 / framerate  // cycles per novelty-frame
        let phase = -atan2(Double(tempogram.imag[bestK]), Double(tempogram.real[bestK])) / (2 * .pi)

        for n in 0..<N {
            let angle = 2 * .pi * (Double(n) * omega - phase)
            pulseBuffer[n] += win[n] * Float(cos(angle))
        }

        currentTempo = tempo
    }

    /// Checks whether a beat has just been confirmed at the cursor position.
    /// A beat is reported once the distance from the cursor to the nearest
    /// upcoming peak grows relative to the last check — meaning a peak was
    /// just passed — rather than at the peak itself, which real-time
    /// operation can't identify as a peak until the curve starts falling
    /// away from it.
    func detectBeat() -> Bool {
        let peaks = Peaks.pick(pulseBuffer)
        let futureBeats = peaks.filter { $0 > cursor }
        let closestFutureBeat = futureBeats.first ?? 0
        let distance = closestFutureBeat - cursor
        let beatDetected = distance > lastBeatDistance
        lastBeatDistance = distance
        if beatDetected {
            let amplitude = pulseBuffer[cursor]
            maxPeakAmplitude = max(maxPeakAmplitude, amplitude)
            stability = amplitude / maxPeakAmplitude
        }
        return beatDetected
    }
}

/// Combines `BeatActivation`, `Tempogram`, and `PredominantLocalPulse` into
/// the same single-call-per-block interface as the Python reference's
/// `RealTimeBeatTracker`.
nonisolated final class PLPBeatTracker {
    private let activation: BeatActivation
    private let tempogram: Tempogram
    private let plp: PredominantLocalPulse

    var currentTempo: Float { plp.currentTempo }
    var stability: Float { plp.stability }

    /// - Parameters:
    ///   - blockSize: samples per audio block (power of two — halved/doubled
    ///     into the STFT window size, same as the reference's `N=2*blocksize, H=blocksize`).
    ///   - sampleRate: the input's actual sample rate, in Hz.
    ///   - kernelSeconds: PLP analysis window length, in seconds.
    ///   - tempoRange: candidate tempo range to search, in BPM.
    ///   - lookahead: novelty-frames to shift the read cursor forward by, to
    ///     trade detection confidence for lower latency.
    init(
        blockSize: Int,
        sampleRate: Double,
        kernelSeconds: Double = 6,
        tempoRange: ClosedRange<Int> = 60...180,
        lookahead: Int = 0
    ) {
        let framerate = sampleRate / Double(blockSize)
        let theta = tempoRange.map { Float($0) }
        activation = BeatActivation(N: 2 * blockSize, H: blockSize)
        tempogram = Tempogram(nTime: kernelSeconds, framerate: framerate, theta: theta)
        plp = PredominantLocalPulse(nTime: kernelSeconds, framerate: framerate, theta: theta, lookahead: lookahead)
    }

    /// Processes one block of mono audio samples (length must equal
    /// `blockSize`) and returns whether a beat was detected at this hop.
    func process(_ audioFrame: [Float]) -> Bool {
        let activationValue = activation.process(audioFrame)
        tempogram.process(activationValue)
        plp.process(tempogram.tempogramFrame)
        return plp.detectBeat()
    }
}
