//
//  PortraitHomeView.swift
//  metr
//

import SwiftUI

/// Portrait layout for the Home tab: live BPM readout, transport controls,
/// and tempo history.
struct PortraitHomeView: View {
    let currentBPM: Int
    let targetBPM: Int
    let trend: TempoTrend
    let songName: String
    let history: [Double]
    let canGoPrevious: Bool
    let canGoNext: Bool
    let onPrevious: () -> Void
    let onNext: () -> Void

    @Binding var isListening: Bool

    var body: some View {
        ZStack {
            AmbientBackground()

            VStack(spacing: 0) {
                StatusHeaderView(isLive: isListening)

                // The BPM readout is the hero element: most of the screen's
                // slack collects here rather than being spread evenly.
                Spacer()

                BPMDisplayView(bpm: currentBPM, trend: trend)

                Spacer().frame(height: 36)

                TransportControlsView(
                    songName: songName,
                    isPlaying: isListening,
                    canGoPrevious: canGoPrevious,
                    canGoNext: canGoNext,
                    onPrevious: onPrevious,
                    onPlayPause: { isListening.toggle() },
                    onNext: onNext
                )

                Spacer().frame(height: 32)

                HistoryCardView(targetBPM: targetBPM, samples: history)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 8)
            .padding(.bottom, 24)
        }
    }
}

#Preview {
    PortraitHomeView(
        currentBPM: 122,
        targetBPM: 120,
        trend: .speedingUp,
        songName: "Song Name",
        history: [0, 0.5, 1.5, 1, 2, 1.5, 0.5, 0, -0.5, 0, 0.5, 1, 0.5, -0.5, -1, -0.5, 0.5],
        canGoPrevious: true,
        canGoNext: true,
        onPrevious: {},
        onNext: {},
        isListening: .constant(false)
    )
}
