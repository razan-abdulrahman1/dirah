import SwiftUI

/// Colours come from the asset catalog, so each one already has a dark-mode value.
enum Theme {
    static let background = Color("Background")
    static let surface = Color("Surface")
    static let ink = Color("Ink")
    static let accent = Color("BrandAccent")
    static let text = Color("TextPrimary")
    static let secondary = Color("TextSecondary")
    static let separator = Color("Hairline")
    static let slot = Color("PrinterSlot")
    static let printerTop = Color("PrinterTop")
    static let printerBottom = Color("PrinterBottom")
    static let stub = Color("TicketStub")

    static let gutter: CGFloat = 24
    static let cardRadius: CGFloat = 20
}

extension Font {
    /// Big titles use the serif design (New York in English; the system Arabic face in Arabic).
    static func serifTitle(_ size: CGFloat) -> Font { .system(size: size, weight: .bold, design: .serif) }
}

/// Small section label above a group, e.g. "STEPS".
struct SectionLabel: View {
    let text: LocalizedStringKey
    var body: some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.secondary)
            .textCase(.uppercase)
    }
}

// MARK: - Liquid Glass buttons (iOS 26)

extension View {
    /// The one main action on a screen: prominent Liquid Glass tinted with the accent.
    func primaryAction() -> some View {
        buttonStyle(.glassProminent).controlSize(.large).tint(Theme.accent)
    }

    /// A quieter action under the main one: text only, so one button leads (HIG).
    func secondaryAction() -> some View {
        buttonStyle(.borderless).controlSize(.large).fontWeight(.semibold)
    }
}

/// A full-width label for primary and secondary buttons.
struct WideLabel: View {
    let title: LocalizedStringKey
    var systemImage: String? = nil
    var body: some View {
        Group {
            if let systemImage { Label(title, systemImage: systemImage) } else { Text(title) }
        }
        .font(.body.weight(.semibold))
        .frame(maxWidth: .infinity)
    }
}

/// A round glass button, e.g. replay over content.
struct GlassCircleButton: View {
    let systemImage: String
    let label: LocalizedStringKey
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage).font(.body.weight(.semibold)).frame(width: 30, height: 30)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel(Text(label))
    }
}

extension Challenge {
    var durationText: String {
        let formatter = DateComponentsFormatter()
        // Follow the language picked inside the app, not only the phone's.
        var calendar = Calendar.current
        calendar.locale = AppLanguage.current.locale
        formatter.calendar = calendar
        formatter.unitsStyle = .abbreviated
        formatter.allowedUnits = minutes >= 60 ? [.hour, .minute] : [.minute]
        return formatter.string(from: TimeInterval(minutes * 60)) ?? "\(minutes)"
    }
    var kindName: LocalizedStringKey { kind == .craft ? "Craft" : "Outing" }
    var kindSymbol: String { kind == .craft ? "hand.raised" : "figure.walk" }
    var energyName: LocalizedStringKey {
        switch energy {
        case .low: "Low energy"
        case .medium: "Medium energy"
        case .high: "High energy"
        }
    }
}
