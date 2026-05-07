import SwiftUI

// MARK: - HappyLens Design System

extension Color {
    // Backgrounds
    static let hlBackground     = Color("Background")       // near-black
    static let hlSurface        = Color("Surface")          // dark card
    static let hlSurface2       = Color("Surface2")         // elevated card

    // Brand gradient
    static let hlAccent1        = Color("Accent1")          // vivid purple
    static let hlAccent2        = Color("Accent2")          // electric pink

    // Text
    static let hlTextPrimary    = Color("TextPrimary")
    static let hlTextSecondary  = Color("TextSecondary")
    static let hlTextMuted      = Color("TextMuted")

    // Semantic
    static let hlSuccess        = Color(red: 0.20, green: 0.85, blue: 0.45)
    static let hlWarning        = Color(red: 1.00, green: 0.76, blue: 0.03)
    static let hlDanger         = Color(red: 1.00, green: 0.27, blue: 0.27)
}

extension LinearGradient {
    static let hlBrand = LinearGradient(
        colors: [Color(red: 0.58, green: 0.26, blue: 1.00),
                 Color(red: 1.00, green: 0.27, blue: 0.70)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let hlGoldGradient = LinearGradient(
        colors: [Color(red: 1.00, green: 0.84, blue: 0.30),
                 Color(red: 1.00, green: 0.60, blue: 0.10)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let hlDarkCard = LinearGradient(
        colors: [Color(white: 0.14), Color(white: 0.10)],
        startPoint: .top,
        endPoint: .bottom
    )
}

// MARK: - Typography

extension Font {
    static let hlTitle      = Font.system(size: 32, weight: .black, design: .rounded)
    static let hlHeadline   = Font.system(size: 22, weight: .bold,  design: .rounded)
    static let hlSubheadline = Font.system(size: 16, weight: .semibold)
    static let hlBody       = Font.system(size: 15, weight: .regular)
    static let hlCaption    = Font.system(size: 12, weight: .medium)
    static let hlScore      = Font.system(size: 48, weight: .black, design: .rounded)
}

// MARK: - Button Styles

struct HLPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold, design: .rounded))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(LinearGradient.hlBrand)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25), value: configuration.isPressed)
    }
}

struct HLSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25), value: configuration.isPressed)
    }
}

// MARK: - Card

struct HLCard<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(white: 0.13))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Color.white.opacity(0.07), lineWidth: 1)
                    )
            )
    }
}

// MARK: - Gradient Text

struct GradientText: View {
    let text: String
    let font: Font

    init(_ text: String, font: Font = .hlHeadline) {
        self.text = text
        self.font = font
    }

    var body: some View {
        Text(text)
            .font(font)
            .foregroundStyle(LinearGradient.hlBrand)
    }
}

// MARK: - Score colour helper

extension Double {
    var scoreColor: Color {
        switch self {
        case 85...: return .hlSuccess
        case 65..<85: return .hlWarning
        default: return .hlDanger
        }
    }
}
