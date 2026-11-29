import SwiftUI

/// The printed ticket: picture, title, details, and a tear-off stub that
/// shows which region stamp you fill.
struct TicketCardView: View {
    let challenge: Challenge
    let region: Region?
    var compact = false

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                ChallengeCover(challenge: challenge)
                    .frame(height: compact ? 76 : 140)
                    .frame(maxWidth: .infinity)
                    .clipShape(.rect(cornerRadius: 14))
                    .accessibilityHidden(true)
                // Where it happens if the team named a place, otherwise the region.
                Label(challenge.place?.text ?? region?.name.text ?? "", systemImage: "mappin")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Text(challenge.title.text)
                    .font(.serifTitle(24))
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                MetaRow(challenge: challenge)
            }
            .padding(16)

            TearLine()

            HStack(spacing: 14) {
                // The team's stamp for this region, the one this ticket fills.
                if let region {
                    Image(region.stampImage).resizable().scaledToFit().frame(width: 40)
                        .rotationEffect(.degrees(-4))
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Finish it to earn").font(.caption).foregroundStyle(Theme.secondary)
                    Text(region?.name.text ?? "").font(.system(.headline, design: .serif)).foregroundStyle(Theme.ink)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Theme.stub)
        }
        .background(Theme.surface)
        .clipShape(.rect(cornerRadius: Theme.cardRadius))
        .shadow(color: .black.opacity(0.12), radius: 18, y: 10)
        .accessibilityElement(children: .contain)
    }
}

struct MetaRow: View {
    let challenge: Challenge
    var body: some View {
        HStack(spacing: 16) {
            Label(challenge.durationText, systemImage: "clock")
            Label(challenge.kindName, systemImage: challenge.kindSymbol)
            Label(challenge.energyName, systemImage: "bolt")
        }
        .font(.subheadline)
        .foregroundStyle(Theme.secondary)
        .labelStyle(.titleAndIcon)
    }
}

/// Dashed line with two half-circle notches, like a real ticket.
private struct TearLine: View {
    var body: some View {
        ZStack {
            Line()
                .stroke(Theme.separator, style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                .padding(.horizontal, 20)
            HStack {
                Circle().fill(Theme.background).frame(width: 24, height: 24).offset(x: -12)
                Spacer()
                Circle().fill(Theme.background).frame(width: 24, height: 24).offset(x: 12)
            }
        }
        .frame(height: 24)
        .accessibilityHidden(true)
    }

    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            Path { $0.move(to: CGPoint(x: 0, y: rect.midY)); $0.addLine(to: CGPoint(x: rect.maxX, y: rect.midY)) }
        }
    }
}

#Preview {
    let deps = AppDependencies.preview()
    let ticket = deps.catalog.challenge(id: "east1")!
    TicketCardView(challenge: ticket, region: deps.catalog.region(ticket.region))
        .padding()
        .background(Theme.background)
}
