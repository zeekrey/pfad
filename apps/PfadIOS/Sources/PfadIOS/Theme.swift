import SwiftUI

enum PfadTheme {
    /// Refined burnished champagne gold for subtle accents & progress tracks.
    static let gold = Color(red: 0.67, green: 0.52, blue: 0.23)
    static let goldLight = Color(red: 0.83, green: 0.70, blue: 0.42)
    static let goldGradient = LinearGradient(
        colors: [
            Color(red: 0.64, green: 0.48, blue: 0.20),
            Color(red: 0.82, green: 0.68, blue: 0.39)
        ],
        startPoint: .leading,
        endPoint: .trailing
    )

    /// Editorial ink & muted warm stone typography.
    static let ink = Color(red: 0.11, green: 0.11, blue: 0.10)
    static let stone = Color(red: 0.43, green: 0.41, blue: 0.38)
    static let hairline = Color(red: 0.67, green: 0.53, blue: 0.26).opacity(0.18)
    static let cardFill = Color.white.opacity(0.78)
}

/// Full-bleed Calacatta Gold white marble background.
struct MarbleBackgroundView: View {
    var body: some View {
        GeometryReader { proxy in
            Image("MarbleBackground")
                .resizable()
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
        }
        .ignoresSafeArea()
    }
}

struct PfadCardStyle: ViewModifier {
    var cornerRadius: CGFloat = 22
    var highlighted: Bool = false

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(PfadTheme.cardFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(
                                highlighted ? PfadTheme.gold.opacity(0.38) : PfadTheme.hairline,
                                lineWidth: highlighted ? 1.0 : 0.75
                            )
                    )
                    .shadow(color: Color.black.opacity(0.04), radius: 14, x: 0, y: 5)
            )
    }
}

extension View {
    func pfadCard(cornerRadius: CGFloat = 22, highlighted: Bool = false) -> some View {
        modifier(PfadCardStyle(cornerRadius: cornerRadius, highlighted: highlighted))
    }
}
