import SwiftUI

/// The ticket printer from the original design: a warm body, a dark slot,
/// and a light that blinks orange while printing.
struct PrinterView: View {
    static let height: CGFloat = 132
    /// Distance from the printer's top edge to the middle of its slot.
    static let slotCenter: CGFloat = 31

    let isPrinting: Bool
    @State private var blink = false

    var body: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .fill(LinearGradient(colors: [Theme.printerTop, Theme.printerBottom], startPoint: .top, endPoint: .bottom))
                .shadow(color: .black.opacity(0.18), radius: 20, y: 14)
            Capsule()
                .fill(Theme.slot)
                .frame(height: 10)
                .padding(.horizontal, 28)
                .padding(.top, 26)
            HStack {
                Circle()
                    .fill(isPrinting ? Color.orange : Color.green)
                    .frame(width: 10, height: 10)
                    .opacity(isPrinting && blink ? 0.3 : 1)
                Spacer()
                Text("dirah")   // "ديرة" in Arabic
                    .font(.system(.subheadline, design: .serif).weight(.semibold))
                    .foregroundStyle(Theme.secondary)
            }
            .padding(.horizontal, 30)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .padding(.bottom, 24)
        }
        .frame(height: Self.height)
        .accessibilityElement()
        .accessibilityLabel(Text(isPrinting ? "Printing…" : "Ticket printer"))
        .onChange(of: isPrinting, initial: true) { _, printing in
            withAnimation(printing ? .easeInOut(duration: 0.35).repeatForever() : .default) { blink = printing }
        }
    }
}

#Preview {
    VStack(spacing: 30) {
        PrinterView(isPrinting: false)
        PrinterView(isPrinting: true)
    }
    .padding()
    .background(Theme.background)
}
