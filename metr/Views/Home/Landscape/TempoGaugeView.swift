//
//  TempoGaugeView.swift
//  metr
//

import SwiftUI

/// A vertical Fast/Slow gauge showing how the current BPM sits relative to
/// the target, used in the landscape home layout.
struct TempoGaugeView: View {
    let currentBPM: Int
    let targetBPM: Int
    /// BPM distance from `targetBPM` to each end of the track.
    var spread: Int = 15

    private var range: ClosedRange<Int> { (targetBPM - spread)...(targetBPM + spread) }

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .trailing, spacing: 2) {
                Text("Target")
                Text("\(targetBPM)")
            }
            .font(.firaMono(11))
            .tracking(1.5)
            .textCase(.uppercase)
            .foregroundStyle(Color.appTextSecondary)

            VStack(spacing: 10) {
                Text("Fast")
                    .font(.firaMono(11))
                    .tracking(1.5)
                    .textCase(.uppercase)
                    .foregroundStyle(Color.appTextSecondary)

                GeometryReader { proxy in
                    ZStack(alignment: .top) {
                        Capsule()
                            .fill(Color.white.opacity(0.08))
                            .frame(width: 6)

                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Color.appPrimary)
                            .frame(width: 14, height: 14)
                            .offset(y: thumbOffset(trackHeight: proxy.size.height))
                    }
                    .frame(maxWidth: .infinity)
                }

                Text("Slow")
                    .font(.firaMono(11))
                    .tracking(1.5)
                    .textCase(.uppercase)
                    .foregroundStyle(Color.appTextSecondary)
            }
        }
    }

    private func thumbOffset(trackHeight: CGFloat) -> CGFloat {
        let clamped = min(max(currentBPM, range.lowerBound), range.upperBound)
        let normalized = Double(range.upperBound - clamped) / Double(range.upperBound - range.lowerBound)
        return trackHeight * normalized - 7
    }
}

#Preview {
    TempoGaugeView(currentBPM: 122, targetBPM: 120)
        .frame(height: 260)
        .padding()
        .background(Color.appBackground)
}
