//
//  LandscapeHomeView.swift
//  metr
//

import SwiftUI

/// Landscape layout for the Home tab: a glanceable "stage view" pairing the
/// BPM readout with session stats and a Fast/Slow target gauge, for use
/// while a phone is propped up during a performance.
struct LandscapeHomeView: View {
    let currentBPM: Int
    let targetBPM: Int
    let high: Int
    let average: Int
    let low: Int

    var body: some View {
        ZStack {
            AmbientBackground()

            HStack(spacing: 0) {
                TempoStatsColumn(high: high, average: average, low: low)
                    .frame(width: 100, alignment: .leading)

                Spacer(minLength: 0)

                BPMNumberText(bpm: currentBPM, size: 200)

                Spacer(minLength: 0)

                TempoGaugeView(currentBPM: currentBPM, targetBPM: targetBPM)
                    .frame(width: 110)
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 24)
        }
    }
}

#Preview {
    LandscapeHomeView(currentBPM: 122, targetBPM: 120, high: 125, average: 118, low: 108)
}
