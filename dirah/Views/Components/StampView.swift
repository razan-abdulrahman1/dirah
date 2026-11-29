import SwiftUI

/// A region stamp that fills with colour from left to right, one fifth per
/// finished challenge. Grey parts stay readable, so people see what they're collecting.
struct StampView: View {
    let region: Region
    let done: Int
    var showsCompleteSeal = true

    private var fraction: CGFloat {
        CGFloat(min(done, Region.challengesToComplete)) / CGFloat(Region.challengesToComplete)
    }

    var body: some View {
        ZStack {
            Image(region.stampImage)
                .resizable()
                .scaledToFit()
                .grayscale(1)
                .opacity(0.4)
            Image(region.stampImage)
                .resizable()
                .scaledToFit()
                // Fills from the reading start: left in English, right in Arabic.
                .mask {
                    GeometryReader { proxy in
                        HStack(spacing: 0) {
                            Rectangle().frame(width: proxy.size.width * fraction)
                            Spacer(minLength: 0)
                        }
                    }
                }
        }
        .overlay(alignment: .bottomTrailing) {
            if showsCompleteSeal && done >= Region.challengesToComplete {
                CompleteSeal().offset(x: 8, y: 8)
            }
        }
        .shadow(color: .black.opacity(0.15), radius: 6, y: 4)
        .accessibilityElement()
        .accessibilityLabel(Text("\(region.name.text), \(done) of \(Region.challengesToComplete) postmarks"))
    }
}

struct CompleteSeal: View {
    var body: some View {
        Text("Complete")
            .font(.caption.weight(.bold))
            .textCase(.uppercase)
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Theme.surface, in: .capsule)
            .overlay(Capsule().strokeBorder(Theme.ink, lineWidth: 2))
            .rotationEffect(.degrees(-8))
    }
}

#Preview {
    let region = AppDependencies.preview().catalog.region(.central)!
    HStack(spacing: 16) {
        ForEach([0, 2, 5], id: \.self) { done in
            StampView(region: region, done: done).frame(height: 140)
        }
    }
    .padding()
    .background(Theme.background)
}
