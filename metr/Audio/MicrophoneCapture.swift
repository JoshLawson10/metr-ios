//
//  MicrophoneCapture.swift
//  metr
//
//  Captures microphone audio via AVAudioEngine and delivers fixed-size mono
//  blocks to a callback, mirroring the blocksize-based callback model the
//  Python reference used with sounddevice/ffmpeg — PLPBeatTracker expects to
//  process one fixed-length block per hop, but AVAudioEngine's tap doesn't
//  guarantee it always delivers exactly the requested buffer size, so blocks
//  are accumulated and re-sliced to a fixed length here.
//
//  `nonisolated` because the tap callback runs on AVAudioEngine's real-time
//  render thread, which must never hop to the (default-isolated) main actor.
//

import AVFoundation

nonisolated final class MicrophoneCapture {
    private let engine = AVAudioEngine()
    private let blockSize: Int
    private var accumulator: [Float] = []

    init(blockSize: Int) {
        self.blockSize = blockSize
    }

    /// Configures the audio session, installs the tap, and starts the
    /// engine. Returns the input's native sample rate so callers can size
    /// their DSP pipeline to match what will actually be delivered (iOS
    /// devices commonly run at 48 kHz, not the 44.1 kHz the Python CLI
    /// defaulted to).
    @discardableResult
    func start(onBlock: @escaping ([Float]) -> Void) throws -> Double {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, options: [.defaultToSpeaker, AVAudioSession.CategoryOptions.allowBluetoothHFP])
        try session.setActive(true)

        let input = engine.inputNode
        let format = input.inputFormat(forBus: 0)

        accumulator.removeAll()
        input.installTap(onBus: 0, bufferSize: AVAudioFrameCount(blockSize), format: format) { [weak self] buffer, _ in
            self?.handle(buffer: buffer, onBlock: onBlock)
        }

        engine.prepare()
        try engine.start()
        return format.sampleRate
    }

    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        accumulator.removeAll()
    }

    private func handle(buffer: AVAudioPCMBuffer, onBlock: ([Float]) -> Void) {
        guard let channelData = buffer.floatChannelData else { return }
        let frameLength = Int(buffer.frameLength)
        accumulator.append(contentsOf: UnsafeBufferPointer(start: channelData[0], count: frameLength))

        while accumulator.count >= blockSize {
            onBlock(Array(accumulator.prefix(blockSize)))
            accumulator.removeFirst(blockSize)
        }
    }
}
