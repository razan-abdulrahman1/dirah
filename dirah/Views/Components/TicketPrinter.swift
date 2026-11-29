import SwiftUI

/// The printer with its ticket. While printing, everything under the slot line is
/// cut off, so the ticket really comes out of the slot.
///
/// Used by Discover and the onboarding demo, so both print exactly the same way:
/// once printed, the printer steps away and the ticket takes the stage.
/// (`handsOverTicket: false` keeps the ticket part-way out of the slot instead.)
struct TicketPrinter: View {
    let ticket: Challenge?
    let region: Region?
    let state: DiscoverViewModel.PrinterState
    var handsOverTicket = true
    /// How far the ticket comes out when the printer keeps it (onboarding), so part of
    /// it is still inside the slot and its top never runs off the stage.
    var keptOutFraction: CGFloat = 0.7

    @State private var progress: CGFloat = 0        // 0 = inside the printer, 1 = fully out
    @State private var ticketHeight: CGFloat = 300
    private let lineFromBottom = PrinterView.height - PrinterView.slotCenter
    /// The slot is inset 28 pt from each side of the printer. The ticket is inset a bit
    /// more, so it's narrower than the slot and clearly comes out of it, not from behind.
    private let slotInset: CGFloat = 28
    private let ticketInset: CGFloat = 36

    private var isHandedOver: Bool { handsOverTicket && state == .ready }
    private var outFraction: CGFloat { handsOverTicket ? 1 : keptOutFraction }

    var body: some View {
        ZStack(alignment: .bottom) {
            PrinterView(isPrinting: state == .printing)
                .modifier(StepAway(isAway: isHandedOver))

            ZStack(alignment: isHandedOver ? .center : .bottom) {
                if let ticket {
                    TicketCardView(challenge: ticket, region: region, compact: !isHandedOver)
                        .padding(.horizontal, isHandedOver ? 0 : ticketInset)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { ticketHeight = $0 }
                        .offset(y: (1 - progress) * (ticketHeight + 8))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: isHandedOver ? .center : .bottom)
            .clipped()   // the slot line: nothing below it shows
            .padding(.bottom, isHandedOver ? 0 : lineFromBottom)

            // The slot's lip sits over the ticket's bottom edge.
            Capsule()
                .fill(Theme.slot)
                .frame(height: 10)
                .padding(.horizontal, slotInset)
                .padding(.bottom, lineFromBottom - 5)
                .modifier(StepAway(isAway: isHandedOver))
                .accessibilityHidden(true)
        }
        .onChange(of: state, initial: true) { _, state in
            switch state {
            case .printing:
                progress = 0
                withAnimation(.timingCurve(0.3, 0, 0.2, 1, duration: 1.4)) { progress = outFraction }
            case .ready: progress = outFraction
            case .idle: progress = 0
            }
        }
    }
}

/// The printer fades and drops away once it has handed over the ticket.
private struct StepAway: ViewModifier {
    let isAway: Bool
    func body(content: Content) -> some View {
        content
            .opacity(isAway ? 0 : 1)
            .scaleEffect(isAway ? 0.9 : 1, anchor: .bottom)
            .offset(y: isAway ? 60 : 0)
    }
}

#Preview("Half out (onboarding)") {
    let deps = AppDependencies.preview()
    let ticket = deps.catalog.challenge(id: "central5")
    TicketPrinter(ticket: ticket, region: deps.catalog.region(.central), state: .ready, handsOverTicket: false)
        .frame(height: 340)
        .padding()
        .background(Theme.background)
}
