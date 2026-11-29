import SwiftUI
import UIKit
import CoreText

/// A challenge's postmark, drawn in code in the style of the dirah logo:
/// "DIRAH POST · place" around the top of the rim, the date around the bottom,
/// and the challenge's short name in the middle.
///
/// - Below 80 points there's no room for the rim text, so it shows the name only.
/// - `showsWaves` adds the logo's wavy cancellation lines, for big moments.
/// - Always in Arabic, like a real Saudi postmark, whatever the app's language.
///   It's decoration: the challenge's name is always written next to it.
/// - Faded grey until stamped, then in ink.
struct PostmarkBadge: View {
    let postmark: Challenge.Postmark
    var isInked = false
    var size: CGFloat = 60
    /// When it was stamped. Without one, the rim reads the country instead.
    var date: Date? = nil
    var showsWaves = false

    /// Arabic month names and Arabic-Indic digits (٢٩ نوف ٢٠٢٦).
    private static let arabic = Locale(identifier: "ar@numbers=arab")

    private var color: Color { isInked ? Theme.ink : Theme.secondary.opacity(0.55) }
    private var isCompact: Bool { size < 80 }

    var body: some View {
        ZStack {
            Circle().strokeBorder(color, lineWidth: size * 0.034)
                .padding(size * 0.03)
            Circle().strokeBorder(color, lineWidth: size * 0.018)
                .padding(size * (isCompact ? 0.13 : 0.2))

            if isCompact {
                name(fontSize: size * 0.22, width: size * 0.6)
            } else {
                ArcText(text: rimTop, radius: size * 0.355, fontSize: size * 0.1, color: color, onTop: true)
                ArcText(text: rimBottom, radius: size * 0.425, fontSize: size * 0.085, color: color, onTop: false)
                name(fontSize: size * 0.17, width: size * 0.5)
            }
        }
        .frame(width: size, height: size)
        .overlay(alignment: .trailing) {
            if showsWaves {
                Waves(count: 3)
                    .stroke(color, style: StrokeStyle(lineWidth: size * 0.03, lineCap: .round))
                    .frame(width: size * 0.55, height: size * 0.3)
                    .offset(x: size * 0.5)
            }
        }
        .foregroundStyle(color)
        .mask {
            // The same ink grain as the logo, so it looks pressed, not drawn.
            Image("InkGrain").resizable(resizingMode: .tile).padding(-size)
        }
        .environment(\.layoutDirection, .leftToRight)   // the rim reads the same way in both languages
        .rotationEffect(.degrees(-8))
        .accessibilityHidden(true)
    }

    private func name(fontSize: CGFloat, width: CGFloat) -> some View {
        Text(verbatim: postmark.title.ar)
            .font(.system(size: fontSize, weight: .heavy))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .frame(width: width)
    }

    private var rimTop: String {
        "بريد ديرة · \(postmark.place.ar)"
    }

    private var rimBottom: String {
        guard let date else { return "السعودية" }
        return date.formatted(.dateTime.day().month(.abbreviated).year().locale(Self.arabic))
    }
}

/// Text bent around a circle, centred at the top (reading clockwise) or the bottom
/// (reading upright). Core Text shapes the whole line first, so Arabic letters
/// stay joined; then each glyph is placed and turned along the arc.
private struct ArcText: View {
    let text: String
    let radius: CGFloat
    let fontSize: CGFloat
    let color: Color
    let onTop: Bool

    @Environment(\.self) private var environment

    var body: some View {
        Canvas { context, size in
            context.withCGContext { cg in draw(in: cg, size: size) }
        }
    }

    private func draw(in cg: CGContext, size: CGSize) {
        let bold = UIFont.systemFont(ofSize: fontSize, weight: .heavy) as CTFont
        let attributes: [NSAttributedString.Key: Any] = [
            .font: bold,
            NSAttributedString.Key(kCTForegroundColorFromContextAttributeName as String): true,
            .kern: fontSize * 0.08,
        ]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
        let width = CTLineGetTypographicBounds(line, nil, nil, nil)
        let sweep = CGFloat(width) / radius
        let center = CGPoint(x: size.width / 2, y: size.height / 2)

        cg.setFillColor(color.resolve(in: environment).cgColor)

        for run in CTLineGetGlyphRuns(line) as! [CTRun] {
            let count = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: count)
            var positions = [CGPoint](repeating: .zero, count: count)
            var advances = [CGSize](repeating: .zero, count: count)
            CTRunGetGlyphs(run, CFRange(), &glyphs)
            CTRunGetPositions(run, CFRange(), &positions)
            CTRunGetAdvances(run, CFRange(), &advances)
            let runFont = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName as String] as! CTFont

            for index in 0..<count {
                // Where along the line this glyph's middle sits, as an angle on the circle.
                let middle = positions[index].x + advances[index].width / 2
                let angle = onTop
                    ? -.pi / 2 - sweep / 2 + middle / radius
                    : .pi / 2 + sweep / 2 - middle / radius
                cg.saveGState()
                cg.translateBy(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
                cg.rotate(by: onTop ? angle + .pi / 2 : angle - .pi / 2)
                cg.scaleBy(x: 1, y: -1)   // Core Text draws upwards
                var glyph = glyphs[index]
                var origin = CGPoint(x: -advances[index].width / 2, y: 0)
                CTFontDrawGlyphs(runFont, &glyph, &origin, 1, cg)
                cg.restoreGState()
            }
        }
    }
}

/// The logo's wavy cancellation lines.
private struct Waves: Shape {
    let count: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let gap = rect.height / CGFloat(max(count - 1, 1))
        let wavelength = rect.width / 4
        for line in 0..<count {
            let y = rect.minY + CGFloat(line) * gap
            path.move(to: CGPoint(x: rect.minX, y: y))
            var x = rect.minX
            var up = true
            while x < rect.maxX - 0.5 {
                let half = wavelength / 2
                path.addQuadCurve(to: CGPoint(x: x + half, y: y),
                                  control: CGPoint(x: x + half / 2, y: y + (up ? -gap * 0.35 : gap * 0.35)))
                x += half
                up.toggle()
            }
        }
        return path
    }
}

/// Makes a view land like a rubber stamp: it comes down large and soft,
/// presses in, then settles, with a firm haptic at the moment of impact.
struct StampImpact: ViewModifier {
    var delay: Duration = .zero
    @State private var landed = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(landed ? 1 : 1.7)
            .rotationEffect(.degrees(landed ? 0 : 7))
            .opacity(landed ? 1 : 0)
            .blur(radius: landed ? 0 : 4)
            .sensoryFeedback(.impact(weight: .heavy, intensity: 0.9), trigger: landed) { _, new in new }
            .task {
                try? await Task.sleep(for: delay)
                withAnimation(.spring(response: 0.3, dampingFraction: 0.48)) { landed = true }
            }
    }
}

extension View {
    func stampImpact(delay: Duration = .zero) -> some View { modifier(StampImpact(delay: delay)) }
}

#Preview {
    let pm = Challenge.Postmark(title: LocalizedText(en: "HANEENI", ar: "حنيني"),
                                place: LocalizedText(en: "NAJD", ar: "نجد"))
    VStack(spacing: 40) {
        HStack(spacing: 24) {
            PostmarkBadge(postmark: pm)
            PostmarkBadge(postmark: pm, isInked: true).stampImpact(delay: .milliseconds(400))
        }
        PostmarkBadge(postmark: pm, isInked: true, size: 140, date: .now, showsWaves: true)
            .padding(.trailing, 80)
        PostmarkBadge(postmark: pm, isInked: true, size: 100)
    }
    .padding()
    .background(Theme.background)
}
