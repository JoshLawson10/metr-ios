//
//  BPMNumberText.swift
//  metr
//

import SwiftUI

/// The large, tightly-kerned BPM digit readout shared by the portrait and
/// landscape home layouts, sized differently in each.
struct BPMNumberText: View {
    let bpm: Int
    var size: CGFloat = 180

    var body: some View {
        Text("\(bpm)")
            .font(.firaMono(size, weight: .bold))
            .kerning(-4)
            .foregroundStyle(Color.appTextPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.4)
    }
}

#Preview {
    BPMNumberText(bpm: 122)
        .padding()
        .background(Color.appBackground)
}
