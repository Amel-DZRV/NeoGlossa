import SwiftUI

/// The Why? sheet over the dimmed back of a card: the rule behind the
/// article, with example and exception chips. iPhone draws a bottom sheet,
/// iPad a centred 640pt card; both sit on a 50% dim that closes it.
struct ReviewWhyOverlay: View {
    @Environment(\.layoutScale) private var k
    let why: ReviewModel.Why
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.overlay
                .contentShape(Rectangle())
                .onTapGesture(perform: onClose)
                .accessibilityHidden(true)
            sheet
        }
        .ignoresSafeArea()
    }

    private var sheet: some View {
        let phone = UnevenRoundedRectangle(
            topLeadingRadius: Theme.Radius.hero, bottomLeadingRadius: 0,
            bottomTrailingRadius: 0, topTrailingRadius: Theme.Radius.hero
        )
        return ViewThatFits(in: .vertical) {
            content
            ScrollView { content }.scrollBounceBehavior(.basedOnSize)
        }
        .frame(maxWidth: k > 1 ? Layout.columnMaxWidth : .infinity)
        .background {
            if k > 1 {
                RoundedRectangle(cornerRadius: 43).fill(Theme.bg)
            } else {
                phone.fill(Theme.bg)
            }
        }
        // Measured from the screen edge, as the boards are: 34 on iPhone,
        // where the sheet runs to the bottom, 65 on iPad, where it floats.
        .padding(.bottom, k > 1 ? 65 : 0)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Why \(why.word)")
        .accessibilityAddTraits(.isModal)
    }

    private var content: some View {
        VStack(spacing: Layout.pick(14, 19, k)) {
            SheetGrabber()
            HStack(spacing: Layout.pick(12, 16, k)) {
                Text("Why “\(why.word)”?")
                    .typeStyle(TypeScale.heading, color: Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                GenderPill(why.gender, label: why.gender.label)
            }
            ruleCard("Pattern") {
                Text(why.pattern).typeStyle(TypeScale.example.padded(23, lineHeight: 32), color: Theme.ink)
                ChipFlow(spacing: Layout.pick(8, 11, k)) {
                    ForEach(Array(why.examples.enumerated()), id: \.offset) { _, chip in
                        ArticleChip(gender: chip.gender, noun: chip.noun)
                    }
                }
            }
            if !why.exceptions.isEmpty {
                ruleCard("Exceptions") {
                    ChipFlow(spacing: Layout.pick(8, 11, k)) {
                        ForEach(Array(why.exceptions.enumerated()), id: \.offset) { _, chip in
                            ArticleChip(gender: chip.gender, noun: chip.noun)
                        }
                    }
                }
            }
            Text(why.tip)
                .typeStyle(TypeScale.secondary.padded(19), color: Theme.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            PrimaryButton("Got it", action: onClose)
        }
        .padding(.top, Layout.pick(12, 16, k))
        .padding(.horizontal, Layout.pick(20, 27, k))
        .padding(.bottom, Layout.pick(34, 46, k))
    }

    private func ruleCard<Content: View>(
        _ title: String, @ViewBuilder content: () -> Content
    ) -> some View {
        SurfaceCard(padding: 16, padPadding: 22) {
            VStack(alignment: .leading, spacing: Layout.pick(10, 14, k)) {
                Text(title).typeStyle(TypeScale.label.padded(20), color: Theme.secondary)
                content()
            }
        }
    }
}

/// Chips that run left to right and wrap onto the next line.
private struct ChipFlow: SwiftUI.Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(in: proposal.width ?? .infinity, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let arranged = arrange(in: bounds.width, subviews: subviews)
        for (subview, origin) in zip(subviews, arranged.origins) {
            subview.place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y), proposal: .unspecified)
        }
    }

    private func arrange(in width: CGFloat, subviews: Subviews) -> (size: CGSize, origins: [CGPoint]) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            widest = max(widest, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return (CGSize(width: widest, height: y + rowHeight), origins)
    }
}
