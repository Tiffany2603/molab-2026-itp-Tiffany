import SwiftUI
import CoreText

// MARK: - Colors (Design_Language_Spec.md §2)

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    static let ink = Color(hex: 0x0F2E2A)
    static let inkSecondary = Color(hex: 0x4D6B64)
    static let appBackground = Color(hex: 0xF4FBF8)
    static let bgGlowMint = Color(hex: 0xC9F2DE)
    static let bgGlowSky = Color(hex: 0xD6ECFF)

    static let mint = Color(hex: 0x3DDC97)
    static let mintDeep = Color(hex: 0x0B7A5C)
    static let mintRing = Color(hex: 0x1DBF7E)
    static let mintTint = Color(hex: 0xD4F6E6)
    static let mintStage = Color(hex: 0xBDEBD5)

    static let coralCard = Color(hex: 0xFFE1D6)
    static let coralPill = Color(hex: 0xFF8A65)
    static let coralRing = Color(hex: 0xFF7A52)
    static let coralText = Color(hex: 0xA8341A)
    static let coralTextSecondary = Color(hex: 0x5C3B32)
    static let coralSoft = Color(hex: 0xFFF4EF)
    static let coralSoftBorder = Color(hex: 0xFFD8C9)
    static let coralStage = Color(hex: 0xFF9B7A)

    static let sky = Color(hex: 0x4BA3E3)
    static let skyTint = Color(hex: 0xDCEFFF)
    static let neutralStage = Color(hex: 0xD5DEDA)
}

// MARK: - Typography (§3). Uses Sora when bundled, otherwise the system font.

enum AppFont {
    /// Registers every font file in Resources/Fonts. Call once at launch.
    static func registerBundledFonts() {
        let urls = (Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [])
            + (Bundle.main.urls(forResourcesWithExtension: "otf", subdirectory: nil) ?? [])
        for url in urls {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    static func sora(_ size: CGFloat, _ weight: Font.Weight, relativeTo style: Font.TextStyle) -> Font {
        let name: String
        switch weight {
        case .bold, .heavy, .black: name = "Sora-Bold"
        case .semibold, .medium: name = "Sora-SemiBold"
        default: name = "Sora-Regular"
        }
        if UIFont(name: name, size: size) != nil {
            return .custom(name, size: size, relativeTo: style)
        }
        return .system(style, design: .default, weight: weight)
    }
}

extension Font {
    static let largeTitleApp = AppFont.sora(30, .bold, relativeTo: .largeTitle)
    static let ringNumber = AppFont.sora(26, .bold, relativeTo: .title)
    static let titleL1 = AppFont.sora(19, .semibold, relativeTo: .title3)
    static let section = AppFont.sora(17, .semibold, relativeTo: .headline)
    static let bodyStrong = AppFont.sora(15, .semibold, relativeTo: .subheadline)
    static let bodyApp = AppFont.sora(14, .regular, relativeTo: .body)
    static let labelApp = AppFont.sora(13, .semibold, relativeTo: .footnote)
    static let captionApp = AppFont.sora(12, .regular, relativeTo: .caption)
    static let microApp = AppFont.sora(11, .semibold, relativeTo: .caption2)
}

// MARK: - Layout tokens (§4)

enum Layout {
    static let margin: CGFloat = 18
    static let gap: CGFloat = 14
    static let panelRadius: CGFloat = 30
    static let l1Radius: CGFloat = 26
    static let rowRadius: CGFloat = 22
    static let tileRadius: CGFloat = 14
}

// MARK: - Materials (§5)

extension View {
    /// Liquid Glass: navigation, controls, the Progress panel, mail chip, schedule card.
    func glassCard(radius: CGFloat = Layout.rowRadius) -> some View {
        glassEffect(.regular, in: .rect(cornerRadius: radius))
    }

    /// Surface: every content card (rows, timelines, settings groups).
    func surfaceCard(radius: CGFloat = Layout.rowRadius) -> some View {
        background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(.white.opacity(0.92))
                .shadow(color: Color.ink.opacity(0.04), radius: 1, y: 1)
                .shadow(color: Color.ink.opacity(0.05), radius: 9, y: 6)
        )
        .overlay(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(Color.ink.opacity(0.06), lineWidth: 1)
        )
    }
}

/// Page background with the three soft glows the glass needs to read as glass.
struct AppBackground: View {
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color.appBackground
                Circle().fill(Color.bgGlowMint)
                    .frame(width: 380, height: 380)
                    .blur(radius: 90)
                    .offset(x: -150, y: -200)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                Circle().fill(Color.bgGlowSky)
                    .frame(width: 340, height: 340)
                    .blur(radius: 90)
                    .offset(x: 120, y: 150)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                Circle().fill(Color.bgGlowMint.opacity(0.7))
                    .frame(width: 300, height: 300)
                    .blur(radius: 90)
                    .offset(x: -140, y: 60)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
    }
}
