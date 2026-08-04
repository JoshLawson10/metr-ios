//
//  TempoStatsColumn.swift
//  metr
//

import SwiftUI

/// The High / Average / Low BPM summary shown beside the landscape
/// layout's BPM readout.
struct TempoStatsColumn: View {
    let high: Int
    let average: Int
    let low: Int

    var body: some View {
        VStack(spacing: 28) {
            TempoStatView(value: high, label: "High")
            TempoStatView(value: average, label: "Avg")
            TempoStatView(value: low, label: "Low")
        }
    }
}

#Preview {
    TempoStatsColumn(high: 125, average: 118, low: 108)
        .padding()
        .background(Color.appBackground)
}
