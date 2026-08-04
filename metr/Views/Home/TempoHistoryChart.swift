//
//  TempoHistoryChart.swift
//  metr
//

import SwiftUI

/// A sparkline showing recent BPM deviation from `targetBPM`, with a
/// labeled axis whose center gridline reads as the absolute target BPM
/// rather than "0".
struct TempoHistoryChart: View {
    let targetBPM: Int
    /// Deviation from `targetBPM`, in BPM. Expected to fall within `valueRange`.
    let samples: [Double]

    private let axisSteps: [Double] = [10, 5, 0, -5, -10]
    private let valueRange: ClosedRange<Double> = -10...10
    private let axisColumnWidth: CGFloat = 30
    private let axisGap: CGFloat = 10

    var body: some View {
        GeometryReader { proxy in
            let plotWidth = max(proxy.size.width - axisColumnWidth - axisGap, 0)
            let plotOriginX = axisColumnWidth + axisGap
            let height = proxy.size.height

            ZStack(alignment: .topLeading) {
                ForEach(axisSteps, id: \.self) { step in
                    axisLabel(for: step)
                        .position(x: axisColumnWidth / 2, y: yPosition(step, height: height))
                }

                referenceLine(originX: plotOriginX, width: plotWidth, height: height)
                tempoLine(originX: plotOriginX, width: plotWidth, height: height)
            }
        }
    }

    @ViewBuilder
    private func axisLabel(for step: Double) -> some View {
        let isTarget = step == 0
        Text(isTarget ? "\(targetBPM)" : (step > 0 ? "+\(Int(step))" : "\(Int(step))"))
            .font(.firaMono(11, weight: isTarget ? .medium : .regular))
            .foregroundStyle(isTarget ? Color.appPrimary : Color.appTextSecondary)
            .frame(width: axisColumnWidth, alignment: .trailing)
    }

    private func referenceLine(originX: CGFloat, width: CGFloat, height: CGFloat) -> some View {
        Path { path in
            let y = yPosition(0, height: height)
            path.move(to: CGPoint(x: originX, y: y))
            path.addLine(to: CGPoint(x: originX + width, y: y))
        }
        .stroke(Color.white.opacity(0.1), lineWidth: 1)
    }

    private func tempoLine(originX: CGFloat, width: CGFloat, height: CGFloat) -> some View {
        Path { path in
            guard samples.count > 1 else { return }
            let stepX = width / CGFloat(samples.count - 1)
            for (index, value) in samples.enumerated() {
                let point = CGPoint(x: originX + CGFloat(index) * stepX, y: yPosition(value, height: height))
                if index == 0 {
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
            }
        }
        .stroke(Color.appPrimary, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
    }

    private func yPosition(_ value: Double, height: CGFloat) -> CGFloat {
        let clamped = min(max(value, valueRange.lowerBound), valueRange.upperBound)
        let normalized = (clamped - valueRange.lowerBound) / (valueRange.upperBound - valueRange.lowerBound)
        return height * (1 - normalized)
    }
}

#Preview {
    TempoHistoryChart(targetBPM: 120, samples: [0, 0.5, 1.5, 1, 2, 1.5, 0.5, 0, -0.5, 0, 0.5, 1, 0.5, -0.5, -1, -0.5, 0.5])
        .frame(height: 140)
        .padding()
        .background(Color.appBackground)
}
