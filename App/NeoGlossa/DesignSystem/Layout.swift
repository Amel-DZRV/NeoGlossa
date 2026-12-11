import SwiftUI

/// Size-class driven layout, so a component draws the iPhone design on a
/// phone and the same design ~1.35x on iPad (regular width).
public enum Layout {
    /// iPad is the iPhone design scaled about 1.35x.
    public static let padScale: CGFloat = 1.35
    /// Review, Session start, Summary and Why? sit in a centred column.
    public static let columnMaxWidth: CGFloat = 640

    public static func scale(for sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        sizeClass == .regular ? padScale : 1
    }

    /// A value the boards draw differently on iPad rather than at exactly
    /// 1.35x (icon buttons 44 -> 52, mode tiles 118 -> 188).
    public static func pick(_ phone: CGFloat, _ pad: CGFloat, _ scale: CGFloat) -> CGFloat {
        scale > 1 ? pad : phone
    }

    /// Side padding: 24 on iPhone, 48 on iPad.
    public static func pageSide(_ scale: CGFloat) -> CGFloat { scale > 1 ? 48 : 24 }
    /// Extra top padding beyond the safe area (boards: 60 / 56 minus the status bar).
    public static func pageTop(_ scale: CGFloat) -> CGFloat { scale > 1 ? 24 : 16 }
    /// Extra bottom padding beyond the safe area (boards: 34 / 48).
    public static func pageBottom(_ scale: CGFloat) -> CGFloat { scale > 1 ? 32 : 16 }
}

private struct LayoutScaleKey: EnvironmentKey {
    static let defaultValue: CGFloat = 1
}

extension EnvironmentValues {
    /// 1 on iPhone / compact width, 1.35 on iPad / regular width. Set by
    /// `.layoutScaled()`; defaults to 1 so previews and sheets still work.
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

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: column ? Layout.columnMaxWidth : .infinity)
            .padding(.horizontal, Layout.pageSide(k))
            .padding(.top, Layout.pageTop(k))
            .padding(.bottom, Layout.pageBottom(k))
            .frame(maxWidth: .infinity)
    }
}

extension View {
    /// Apply once at the root: every component below scales with the size
    /// class. Reading the size class here (not in each component) keeps all
    /// of them in step.
    func layoutScaled() -> some View { modifier(LayoutScaled()) }

    /// Page padding from the boards (24 / 48 sides, safe area on top and
    /// bottom). `column: true` also centres a 640pt-max column, for Review,
    /// Session start, Summary and Why?.
    func pageFrame(column: Bool = false) -> some View { modifier(PageFrame(column: column)) }
}
