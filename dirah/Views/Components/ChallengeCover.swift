import SwiftUI
import UIKit

/// A challenge's picture, with a fallback so a missing image never shows a blank box:
/// 1. The challenge's own cover.
/// 2. Missing? Its region's wide picture, so it still feels like the place.
/// 3. Missing too? The region's stamp on paper, which every region has.
///
/// The caller sets the size and the corner shape.
struct ChallengeCover: View {
    let challenge: Challenge

    private var regionHero: String { "region_hero_\(challenge.region.rawValue)" }
    private var regionStamp: String {
        "\(challenge.region.rawValue.prefix(1).uppercased())\(challenge.region.rawValue.dropFirst())-ar"
    }

    var body: some View {
        if UIImage(named: challenge.image) != nil {
            picture(challenge.image)
        } else if UIImage(named: regionHero) != nil {
            picture(regionHero)
        } else {
            Theme.surface
                .overlay {
                    Image(regionStamp).resizable().scaledToFit()
                        .padding(12)
                        .rotationEffect(.degrees(-4))
                }
        }
    }

    private func picture(_ name: String) -> some View {
        Color.clear
            .overlay { Image(name).resizable().scaledToFill() }
            .clipped()
    }
}

#Preview {
    let real = BundledChallengeCatalog().challenges[0]
    let noPicture = Challenge(id: real.id, region: real.region, kind: real.kind, minutes: real.minutes,
                              energy: real.energy, image: "missing", postmark: real.postmark, place: real.place,
                              title: real.title, summary: real.summary, steps: real.steps)
    VStack {
        ChallengeCover(challenge: real).frame(height: 140).clipShape(.rect(cornerRadius: 14))
        ChallengeCover(challenge: noPicture).frame(height: 140).clipShape(.rect(cornerRadius: 14))
    }
    .padding()
    .background(Theme.background)
}
