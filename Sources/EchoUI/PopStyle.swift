import SwiftUI
import AppKit

/// The look shared with the website: near-black, bright pills and cards with solid drop shadows, heavy headings,
/// and small spaced-out labels.
public extension View {
    /// A rounded card. `pop` adds the solid drop shadow used on bright cards.
    func popCard(_ fill: Color = Tokens.panel.color, radius: CGFloat = Tokens.Radius.card, edge: Color = Tokens.cream.color.opacity(0.09),
                 lineWidth: CGFloat = 1, pop: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        // The solid shadow is a second shape rather than `.shadow`, so it always falls downwards, on screen and in renders.
        return background(ZStack {
                if pop { shape.fill(Color.black).offset(y: 5) }
                shape.fill(fill)
            })
            .overlay(shape.strokeBorder(edge, lineWidth: lineWidth).allowsHitTesting(false))
    }
    /// A pill-shaped text field.
    func popField() -> some View {
        textFieldStyle(.plain)
            .padding(.horizontal, 13).padding(.vertical, 7)
            .background(Capsule(style: .circular).fill(Tokens.raised.color))
            .overlay(Capsule(style: .circular).strokeBorder(Tokens.cream.color.opacity(0.16), lineWidth: 1).allowsHitTesting(false))
    }
    /// Root styling for a whole window.
    func popRoot() -> some View {
        buttonStyle(PopButtonStyle())
            .tint(Tokens.pink.color)
            .foregroundStyle(Tokens.cream.color)
            .background(Tokens.ink.color)
            .preferredColorScheme(.dark)
    }
}

public extension Font {
    /// Big headings. Pair with `.tracking(-0.5)`.
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy) }
}

/// The small, spaced-out capitals above a section.
public struct PopLabel: View {
    let text: String
    var color: Color
    public init(_ text: String, color: Color = Tokens.pink.color) { self.text = text; self.color = color }
    public var body: some View {
        Text(text.uppercased()).font(.system(size: 10.5, weight: .semibold, design: .monospaced)).tracking(1.1).foregroundStyle(color)
    }
}

/// Pill button with a solid drop shadow that it presses down into. Cream by default, pink when `prominent`.
public struct PopButtonStyle: ButtonStyle {
    var prominent: Bool
    public init(prominent: Bool = false) { self.prominent = prominent }
    public func makeBody(configuration: Configuration) -> some View { Face(configuration: configuration, prominent: prominent) }
    private struct Face: View {
        let configuration: ButtonStyleConfiguration, prominent: Bool
        @Environment(\.isEnabled) private var enabled
        var body: some View {
            let down = configuration.isPressed
            configuration.label
                .font(.system(.callout).weight(.semibold))
                .padding(.horizontal, 15).padding(.vertical, 6)
                .foregroundStyle(Tokens.ink.color)
                .background(ZStack {
                    Capsule(style: .circular).fill(Color.black).offset(y: down ? 1 : 3)
                    Capsule(style: .circular).fill(prominent ? Tokens.pink.color : Tokens.cream.color)
                })
                .offset(y: down ? 2 : 0)
                .opacity(enabled ? 1 : 0.4)
                .contentShape(Capsule(style: .circular))
        }
    }
}

/// A row of pills where one is selected.
public struct PopSegmented<Value: Hashable>: View {
    let label: String
    let options: [(Value, String)]
    @Binding var selection: Value
    public init(_ label: String, options: [(Value, String)], selection: Binding<Value>) {
        self.label = label; self.options = options; _selection = selection
    }
    public var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.0) { value, title in
                let on = value == selection
                Button { selection = value } label: {
                    Text(title).font(.system(.callout).weight(.semibold)).lineLimit(1).fixedSize()
                        .frame(maxWidth: .infinity).padding(.horizontal, 10).padding(.vertical, 5)
                        .foregroundStyle(on ? Tokens.ink.color : Tokens.muted.color)
                        .background(Capsule(style: .circular).fill(on ? Tokens.pink.color : Color.clear))
                        .contentShape(Capsule(style: .circular))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Capsule(style: .circular).fill(Tokens.raised.color))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}

/// Dark title bar in the same near-black as the content.
@MainActor
public enum PopWindow {
    public static func apply(to window: NSWindow) {
        window.appearance = NSAppearance(named: .darkAqua)
        window.titlebarAppearsTransparent = true
        window.backgroundColor = Tokens.ink.nsColor
    }
}
