//
//  TempoDetector.swift
//  metr
//
//  Bridges the nonisolated audio-thread beat tracker to the main-actor UI:
//  owns the microphone capture and PLPBeatTracker, and publishes the tempo
//  state HomeView displays. Replaces the static placeholder values HomeView
//  used before live detection was implemented.
//

import AVFoundation
import Observation

@Observable
@MainActor
final class TempoDetector {
    private(set) var isListening = false
    private(set) var currentBPM = 0
    private(set) var stability: Double = 0
    private(set) var trend: TempoTrend = .steady
    /// Recent detected BPM values, oldest first.
    private(set) var bpmHistory: [Int] = []
    /// Set when the user has denied (or not yet granted) microphone access.
    private(set) var permissionDenied = false

    /// The loaded song's target BPM, or `nil` when no song is loaded. Also
    /// narrows the tracker's tempo search range around this value once
    /// listening starts — see `beginCapture`.
    var targetBPM: Int?

    private var displayTargetBPM: Int { targetBPM ?? 120 }

    /// Deviation of each `bpmHistory` sample from the target BPM, for the
    /// sparkline chart.
    var history: [Double] {
        bpmHistory.map { Double($0 - displayTargetBPM) }
    }

    var highBPM: Int { bpmHistory.max() ?? displayTargetBPM }
    var lowBPM: Int { bpmHistory.min() ?? displayTargetBPM }
    var averageBPM: Int {
        guard !bpmHistory.isEmpty else { return displayTargetBPM }
        return Int((Double(bpmHistory.reduce(0, +)) / Double(bpmHistory.count)).rounded())
    }

    /// Candidate tempo range to search: ±30 BPM around the loaded song's
    /// target when one's loaded, otherwise a broad general-purpose default.
    private var tempoSearchRange: ClosedRange<Int> {
        guard let targetBPM else { return 60...180 }
        return max(1, targetBPM - 30)...(targetBPM + 30)
    }

    private let maxHistory = 40
    private let blockSize = 1024
    private var previousBPM: Int?

    /// Raw per-hop tempo picks, most recent last, capped at `maxWindowSize`.
    /// `PredominantLocalPulse` re-picks the strongest tempogram bin on every
    /// single hop with no continuity between hops, so a one-off transient
    /// can briefly win and produce a spike (e.g. 120 → 150 → 120). Reporting
    /// the rolling median of this buffer is robust to that: a single
    /// outlier can never become the median, but a genuine sustained tempo
    /// change still comes through once enough of the window shifts — unlike
    /// a fixed calibrate-once lock, this keeps tracking real
    /// speeding-up/slowing-down.
    ///
    /// The window itself is adaptive rather than fixed-size: how much
    /// dispersion (median absolute deviation) is in the buffer decides how
    /// much of it to actually use for the reported median. Tightly
    /// clustered recent readings (steady playing) widen the window for
    /// maximum noise rejection; spread-out readings (mid-transition, or
    /// just noisy) narrow it so a real tempo change isn't lagged behind a
    /// large window built for a different, steadier passage. This is the
    /// same idea as an adaptive median filter in image denoising — window
    /// size grows in "flat" regions and shrinks near "edges" — applied here
    /// to a tempo curve instead of pixels.
    private let minWindowSize = 5
    private let maxWindowSize = 25
    /// Median absolute deviation, in BPM, at/below which readings count as
    /// "steady" and get the widest window.
    private let steadyMAD = 1.0
    /// Median absolute deviation, in BPM, at/above which readings count as
    /// "volatile" and get the narrowest window.
    private let volatileMAD = 8.0
    private var rawBPMWindow: [Int] = []

    private var capture: MicrophoneCapture?
    // Read from the nonisolated audio-thread callback (`process(_:)` below),
    // so it can't be actor-isolated like the rest of this class's state.
    // Safe by construction: it's set before the tap can fire its first
    // callback and cleared only after `capture.stop()` has removed the tap.
    nonisolated(unsafe) private var tracker: PLPBeatTracker?

    func toggleListening() {
        isListening ? stop() : start()
    }

    func start() {
        guard !isListening else { return }
        Task {
            guard await requestMicrophonePermission() else {
                permissionDenied = true
                return
            }
            beginCapture()
        }
    }

    func stop() {
        capture?.stop()
        capture = nil
        tracker = nil
        previousBPM = nil
        rawBPMWindow.removeAll()
        isListening = false
    }

    private func beginCapture() {
        let capture = MicrophoneCapture(blockSize: blockSize)
        do {
            let sampleRate = try capture.start { [weak self] block in
                self?.process(block)
            }
            tracker = PLPBeatTracker(blockSize: blockSize, sampleRate: sampleRate, tempoRange: tempoSearchRange)
            self.capture = capture
            isListening = true
            permissionDenied = false
        } catch {
            // An engine start failure leaves the app just as unable to
            // listen as a denied permission would, so it's surfaced the
            // same way rather than adding a separate error state.
            permissionDenied = true
        }
    }

    /// Runs on the audio thread via MicrophoneCapture's callback — hops to
    /// the main actor only for the parts of a beat that are actually
    /// published to the UI.
    private nonisolated func process(_ block: [Float]) {
        guard let tracker else { return }
        let beatDetected = tracker.process(block)
        guard beatDetected else { return }
        let tempo = tracker.currentTempo
        let stability = tracker.stability
        Task { @MainActor in
            self.recordBeat(tempo: tempo, stability: stability)
        }
    }

    private func recordBeat(tempo: Float, stability: Float) {
        self.stability = Double(stability)

        let rawBPM = Int(tempo.rounded())
        rawBPMWindow.append(rawBPM)
        if rawBPMWindow.count > maxWindowSize {
            rawBPMWindow.removeFirst(rawBPMWindow.count - maxWindowSize)
        }
        let window = rawBPMWindow.suffix(adaptiveWindowSize())
        let bpm = median(of: Array(window))

        if let previousBPM {
            trend = bpm == previousBPM ? .steady : (bpm > previousBPM ? .speedingUp : .slowingDown)
        }
        previousBPM = bpm
        currentBPM = bpm

        bpmHistory.append(bpm)
        if bpmHistory.count > maxHistory {
            bpmHistory.removeFirst(bpmHistory.count - maxHistory)
        }
    }

    /// How much of `rawBPMWindow` the reported median should actually use,
    /// based on how steady its readings currently are.
    private func adaptiveWindowSize() -> Int {
        guard rawBPMWindow.count >= 3 else { return minWindowSize }

        let mad = Double(medianAbsoluteDeviation(of: rawBPMWindow))
        let clampedMAD = min(max(mad, steadyMAD), volatileMAD)
        // 1 when at/below steadyMAD, 0 when at/above volatileMAD.
        let steadiness = (volatileMAD - clampedMAD) / (volatileMAD - steadyMAD)

        let size = Double(minWindowSize) + steadiness * Double(maxWindowSize - minWindowSize)
        return Int(size.rounded())
    }

    private func median(of values: [Int]) -> Int {
        values.sorted()[values.count / 2]
    }

    private func medianAbsoluteDeviation(of values: [Int]) -> Int {
        let center = median(of: values)
        return median(of: values.map { abs($0 - center) })
    }

    private func requestMicrophonePermission() async -> Bool {
        switch AVAudioApplication.shared.recordPermission {
        case .granted: return true
        case .denied: return false
        case .undetermined:
            return await withCheckedContinuation { continuation in
                AVAudioApplication.requestRecordPermission { granted in
                    continuation.resume(returning: granted)
                }
            }
        @unknown default: return false
        }
    }
}
