import SwiftUI
import AppKit

/// Single source of truth for Chitter's look, shared with the website.
public enum Tokens {
    public struct Hex { public let r, g, b: Double
        public init(_ v: UInt32) { r = Double((v >> 16) & 255) / 255; g = Double((v >> 8) & 255) / 255; b = Double(v & 255) / 255 }
        public var color: Color { Color(.sRGB, red: r, green: g, blue: b) }
        public var nsColor: NSColor { NSColor(srgbRed: r, green: g, blue: b, alpha: 1) }
        /// WCAG relative luminance.
        public var luminance: Double {
            func f(_ c: Double) -> Double { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
            return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b)
        }
        public func contrast(with o: Hex) -> Double {
            let a = max(luminance, o.luminance), b = min(luminance, o.luminance)
            return (a + 0.05) / (b + 0.05)
        }
    }
    // The same palette as the website: near-black, hot pink, lime, violet and cream. Dark only.
    public static let ink = Hex(0x0D0B12), panel = Hex(0x17131F), raised = Hex(0x221C2E)
    public static let cream = Hex(0xFFF6EC), muted = Hex(0xA9A2B8)
    /// Primary actions, selection and the pulled thread.
    public static let pink = Hex(0xFF5DB1)
    /// Pink dark enough for small text on cream.
    public static let pinkDeep = Hex(0xB3135F)
    /// Translated text and "healthy".
    public static let lime = Hex(0xDCFF4F)
    public static let violet = Hex(0x9C82FF), sky = Hex(0x5CD6FF), orange = Hex(0xFF9A3D), yellow = Hex(0xFFD84D), red = Hex(0xFF6475)

    /// Speaker thread order. Never rely on colour alone: pair with `speakerInitial`.
    public static let speakerThreads: [Hex] = [pink, lime, violet, sky, orange, yellow]
    public static func thread(_ speaker: Int) -> Hex { speakerThreads[((speaker % 6) + 6) % 6] }

    /// Corner radii. Controls are full pills; cards are generously rounded.
    public enum Radius { public static let small: CGFloat = 14, card: CGFloat = 22, panel: CGFloat = 30 }
    public static func speakerInitial(_ speaker: Int) -> String { String(UnicodeScalar(UInt8(65 + ((speaker % 26) + 26) % 26))) }
}

/// F17: windows that show meeting content are hidden from screen sharing / recording by default.
public enum ScreenShareSafety {
    public static func apply(to window: NSWindow, hidden: Bool) { window.sharingType = hidden ? .none : .readOnly }
}
