//
//  HistoryCardView.swift
//  metr
//

import SwiftUI

/// Card containing the "History" heading and the tempo sparkline.
struct HistoryCardView: View {
    let targetBPM: Int
    let samples: [Double]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("History")
                .font(.roboto(16, weight: .medium))
                .foregroundStyle(Color.appTextPrimary)

            TempoHistoryChart(targetBPM: targetBPM, samples: samples)
                .frame(height: 140)
        }
        .padding(20)
        .cardBackground()
    }
}

#Preview {
    HistoryCardView(targetBPM: 120, samples: [0, 0.5, 1.5, 1, 2, 1.5, 0.5, 0, -0.5, 0, 0.5, 1, 0.5, -0.5, -1, -0.5, 0.5])
        .padding()
        .background(Color.appBackground)
}
