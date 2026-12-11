import SwiftUI

/// Size-class driven layout. The iPad boards are not a uniform scale-up of
/// the iPhone ones, so every component reads one value per device class
/// (`Layout.pick(phone, pad, k)`, `TypeStyle.padSize`) taken from the boards;
/// see `design/ipad-scale.md`. `padScale` survives only as the fallback for a
/// value no iPad board draws.
public enum Layout {
    /// Fallback multiplier for a value the iPad boards do not show.
    public static let padScale: CGFloat = 1.35
    /// Review, Session start, Summary and Why? sit in a centred column.
    public static let columnMaxWidth: CGFloat = 640

    public static func scale(for sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        sizeClass == .regular ? padScale : 1
    }

    /// One value per device class: the iPhone board's, or the iPad board's.
    /// `scale` is the environment's `layoutScale` (above 1 means iPad).
    public static func pick(_ phone: CGFloat, _ pad: CGFloat, _ scale: CGFloat) -> CGFloat {
        scale > 1 ? pad : phone
    }

    /// The iPad board's corner radius for an iPhone radius token: cards
    /// 24 -> 32, hero 32 -> 40, buttons 20 -> 24, input 22 -> 28, search and
    /// summary tile 18 -> 20, mic 16 -> 20, icon buttons 14 -> 16, tile icon
    /// chips 12 -> 18. Other values fall back to the 1.35x multiplier.
    public static func radius(_ phone: CGFloat, _ scale: CGFloat) -> CGFloat {
        guard scale > 1 else { return phone }
        switch phone {
        case 12: return 18
        case 14: return 16
        case 16: return 20
        case 18: return 20
        case 20: return 24
        case 22: return 28
        case 24: return 32
        case 32: return 40
        default: return (phone * padScale).rounded()
        }
    }

    /// Side padding: 24 on iPhone, 48 on iPad.
    public static func pageSide(_ scale: CGFloat) -> CGFloat { scale > 1 ? 48 : 24 }
    /// Top of the content, measured from the screen edge (boards: 60 on iPhone,
    /// where it stands in for the status bar; 56 on iPad). The safe area counts
    /// toward it rather than adding to it.
    public static func pageTop(_ scale: CGFloat) -> CGFloat { scale > 1 ? 56 : 60 }
    /// Bottom of the content, from the screen edge (boards: 34 on iPhone, the
    /// home indicator area; 48 on iPad).
    public static func pageBottom(_ scale: CGFloat) -> CGFloat { scale > 1 ? 48 : 34 }
}

private struct LayoutScaleKey: EnvironmentKey {
    static let defaultValue: CGFloat = 1
}

extension EnvironmentValues {
    /// 1 on iPhone / compact width, 1.35 on iPad / regular width. Set by
    /// `.layoutScaled()`; defaults to 1 so previews and sheets still work.
    /// Read it as a device flag (`Layout.pick`); components no longer
    /// multiply their metrics by it.
    var layoutScale: CGFloat {
        get { self[LayoutScaleKey.self] }
        set { self[LayoutScaleKey.self] = newValue }
    }
}

private struct LayoutScaled: ViewModifier {
    @Environment(\.horizontalSizeClass) private var sizeClass
    func body(content: Content) -> some View {
        content.environment(\.layoutScale, Layout.scale(for: sizeClass))
    }
}

private struct PageFrame: ViewModifier {
    @Environment(\.layoutScale) private var k
    var column: Bool
    @State private var inset = EdgeInsets()

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: column ? Layout.columnMaxWidth : .infinity)
            .padding(.horizontal, Layout.pageSide(k))
            // The design value is measured from the screen edge, so only what
            // the safe area does not already cover is added.
            .padding(.top, max(0, Layout.pageTop(k) - inset.top))
            .padding(.bottom, max(0, Layout.pageBottom(k) - inset.bottom))
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: EdgeInsets.self) { $0.safeAreaInsets } action: { inset = $0 }
    }
}

extension View {
    /// Apply once at the root: every component below picks its iPhone or
    /// iPad value from the size class. Reading it here (not in each
    /// component) keeps all of them in step.
    func layoutScaled() -> some View { modifier(LayoutScaled()) }

    /// Page padding from the boards (24 / 48 sides; top and bottom are the
    /// larger of the safe area and the design value, from the screen edge). `column: true` also centres a 640pt-max column, for Review,
    /// Session start, Summary and Why?.
    func pageFrame(column: Bool = false) -> some View { modifier(PageFrame(column: column)) }
}
