//
//  SheetContentContainerView.swift
//  Destinations
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import SwiftUI

/// This View wraps the content of a sheet, allowing a ``PresentationDetent/fitsContent`` detent to match the measured height of the content.
@MainActor public struct SheetContentContainerView<Content: View>: View {

    /// The detents to apply to the sheet.
    public let detents: Set<PresentationDetent>

    /// The sheet's selected detent. When the value is `nil`, the selected detent isn't tracked.
    public let selection: Binding<PresentationDetent?>

    /// The alignment of the content when the sheet is larger than its content.
    public let contentAlignment: Alignment

    /// The sheet's content.
    public let content: Content

    /// Applies the sheet's presentation sizing and placement to a view.
    let applyPresentationModifiers: (AnyView) -> AnyView

    /// The most recently measured natural height of the sheet's content. This is `nil` until the content is measured, and when the content has no natural height, such as a `NavigationStack`.
    @State private var contentHeight: CGFloat?

    /// Convenience property that represents whether the `detents` collection contains a `.fitsContent` detent.
    private var shouldFitContent: Bool {
        detents.contains(.fitsContent)
    }

    public var body: some View {
        SheetContentLayout(alignment: contentAlignment) {
            // The layout treats each view in a multi-view root as a separate subview, so the content is wrapped to keep it as the layout's first and only content subview. This stacks a multi-view root vertically, as a sheet does.
            VStack {
                content
            }

            // The layout sizes this view to the content's natural height, so the content can be measured without changing how it's laid out.
            Color.clear
                .accessibilityHidden(true)
                .onGeometryChange(for: CGFloat.self) { geometry in
                    geometry.size.height
                } action: { height in
                    // The height is measured even when the detents don't include `.fitsContent`, so it's already current if they change to include it while the sheet is presented.

                    // Some container Views like NavigationStack have no natural height, so they're measured as zero height, and flexible Views like GeometryReader report a fixed placeholder height (10). In these cases the sheet falls back to a medium detent and the content fills it.
                    guard height > SheetContentLayout.placeholderHeight else {
                        contentHeight = nil
                        return
                    }

                    // Ignore sub-point changes. Content whose height depends on the sheet's size or position, such as a measured NavigationStack, can report slightly different heights as the sheet moves, which could make the detent switch rapidly between nearly identical heights.
                    if let contentHeight, abs(height - contentHeight) < 1 {
                        return
                    }

                    withAnimation {
                        contentHeight = height
                    }
                }
                // The detents are applied to this view rather than to the content. Whether detents are applied changes the identity of the view they're applied to, so this keeps the content's identity and state intact if that changes while the sheet is presented.
                .modifier(SheetDetentsModifier(detents: adjustedDetents, selection: adjustedSelection))
                // Like the detents, the presentation sizing and placement are applied to this view rather than to the content.
                .modifier(SheetPresentationOptionsModifier(applyPresentationModifiers: applyPresentationModifiers))
        }
    }

    /// Adjusts the height of a ``PresentationDetent/fitsContent`` detent if it is present in the `detents` Set, using the reported height of the content as its height value.
    private var adjustedDetents: Set<PresentationDetent> {
        guard shouldFitContent else { return detents }

        var detentsToAdjust = detents
        detentsToAdjust.remove(.fitsContent)

        detentsToAdjust.insert(fittedDetent)

        return detentsToAdjust
    }

    /// The detent applied in place of a ``PresentationDetent/fitsContent`` detent, which has the measured height of the content. Until the content has a measured height, this falls back to a medium detent.
    private var fittedDetent: PresentationDetent {
        contentHeight.map { .height($0) } ?? .medium
    }

    /// A binding to the selected detent, which translates a ``PresentationDetent/fitsContent`` selection to and from the detent applied in its place. This is `nil` when the selected detent isn't tracked.
    private var adjustedSelection: Binding<PresentationDetent>? {
        guard let selectedDetent = selection.wrappedValue else { return nil }

        return Binding(
            get: {
                let detent = selection.wrappedValue ?? selectedDetent
                return (shouldFitContent && detent == .fitsContent) ? fittedDetent : detent
            },
            set: { appliedDetent in
                // The only applied detent which isn't one of the specified detents is the one applied in place of `.fitsContent`.
                selection.wrappedValue = (shouldFitContent && !detents.contains(appliedDetent)) ? .fitsContent : appliedDetent
            }
        )
    }
}

/// Applies a sheet's presentation sizing and placement, as configured in its ``ViewSheetPresentationOptions``.
private struct SheetPresentationOptionsModifier: ViewModifier {

    /// Applies the sheet's presentation sizing and placement to a view.
    let applyPresentationModifiers: (AnyView) -> AnyView

    func body(content: Content) -> some View {
        applyPresentationModifiers(AnyView(content))
    }
}

/// Applies detents to a sheet only when some are specified. An empty set means the sheet's options didn't specify any detents, so none are applied, and detents applied by the sheet's own content are used instead.
private struct SheetDetentsModifier: ViewModifier {

    /// The detents to apply to the sheet.
    let detents: Set<PresentationDetent>

    /// The sheet's selected detent, when it's tracked.
    let selection: Binding<PresentationDetent>?

    func body(content: Content) -> some View {
        if detents.isEmpty {
            content
        } else if let selection {
            content.presentationDetents(detents, selection: selection)
        } else {
            content.presentationDetents(detents)
        }
    }
}

/// Lays out a sheet's content at the size the sheet offers, positioned with an alignment. A second subview is sized to the content's natural height, which allows the content to be measured without affecting its layout.
private struct SheetContentLayout: Layout {

    /// The alignment of the content when the sheet is larger than its content.
    let alignment: Alignment
    
    static let placeholderHeight: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let content = subviews.first else { return .zero }

        // Fill the space the sheet offers, so the content can be aligned within it.
        let contentSize = content.sizeThatFits(proposal)
        return CGSize(width: proposal.width ?? contentSize.width, height: proposal.height ?? contentSize.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let content = subviews.first else { return }

        // The content is laid out at the size the sheet offers, as in any other sheet.
        let contentProposal = ProposedViewSize(width: bounds.width, height: bounds.height)
        let contentSize = content.sizeThatFits(contentProposal)
        let origin = CGPoint(
            x: bounds.minX + (bounds.width - contentSize.width) * horizontalFraction,
            y: bounds.minY + (bounds.height - contentSize.height) * verticalFraction
        )
        content.place(at: origin, anchor: .topLeading, proposal: contentProposal)

        // The measuring view is sized to the content's natural height: the height the content takes when it isn't offered a height.
        if subviews.count > 1 {
            let naturalHeight = content.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil)).height
            let measuredHeight = hasPlaceholderHeight(content, width: bounds.width, naturalHeight: naturalHeight) ? 0 : naturalHeight
            subviews[1].place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(width: 0, height: measuredHeight))
        }
    }

    /// Returns whether the content's natural height includes the placeholder height that SwiftUI gives flexible Views which have no natural height of their own, such as a `GeometryReader` or a `Color`. That placeholder is 10 points, so the content's natural height is 10 points more than its minimum height, while the content can still grow to any height.
    private func hasPlaceholderHeight(_ content: LayoutSubview, width: CGFloat, naturalHeight: CGFloat) -> Bool {
        let minimumHeight = content.sizeThatFits(ProposedViewSize(width: width, height: 0)).height
        let maximumHeight = content.sizeThatFits(ProposedViewSize(width: width, height: .infinity)).height

        return maximumHeight == .infinity && abs(naturalHeight - minimumHeight - Self.placeholderHeight) < 0.5
    }

    /// The horizontal position of the content within any extra width, from 0 (leading) to 1 (trailing).
    private var horizontalFraction: CGFloat {
        switch alignment.horizontal {
            case .leading: 0
            case .trailing: 1
            default: 0.5
        }
    }

    /// The vertical position of the content within any extra height, from 0 (top) to 1 (bottom).
    private var verticalFraction: CGFloat {
        switch alignment.vertical {
            case .top: 0
            case .bottom: 1
            default: 0.5
        }
    }
}
