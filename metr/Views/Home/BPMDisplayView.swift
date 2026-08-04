//
//  BPMDisplayView.swift
//  metr
//

import SwiftUI

/// The large current-BPM readout with a trend indicator underneath.
struct BPMDisplayView: View {
    let bpm: Int
    let trend: TempoTrend

    var body: some View {
        VStack(spacing: 8) {
            BPMNumberText(bpm: bpm)

            HStack(spacing: 6) {
                Image(systemName: trend.systemImage)
                    .font(.system(size: 11, weight: .semibold))
                Text(trend.label)
                    .font(.firaMono(13))
                    .tracking(1.5)
            }
            .foregroundStyle(Color.appTextSecondary)
        }
    }
}

#Preview {
    BPMDisplayView(bpm: 122, trend: .speedingUp)
        .padding()
        .background(Color.appBackground)
}
