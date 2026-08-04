//
//  TempoStatView.swift
//  metr
//

import SwiftUI

/// A single labeled BPM statistic (e.g. "125 / High") shown in the
/// landscape layout's summary column.
struct TempoStatView: View {
    let value: Int
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            Text("\(value)")
                .font(.firaMono(26, weight: .bold))
                .foregroundStyle(Color.appTextPrimary)
            Text(label)
                .font(.firaMono(10))
                .tracking(1.5)
                .textCase(.uppercase)
                .foregroundStyle(Color.appTextSecondary)
        }
    }
}

#Preview {
    TempoStatView(value: 125, label: "High")
        .padding()
        .background(Color.appBackground)
}
