//
//  FitsContentDetent.swift
//  Destinations
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import SwiftUI

/// A `CustomPresentationDetent` used in conjunction with ``PresentationDetent/fitsContent``. Destinations replaces it before the sheet is presented, so its own height is only used if the detent is applied outside of a Destinations sheet.
struct FitsContentDetent: CustomPresentationDetent {
    static func height(in context: Context) -> CGFloat? {
        // Returning nil leaves the detent inactive when the sheet content's height is not valid.
        return nil
    }
}

public extension PresentationDetent {
    /// A custom detent whose height matches the ideal height of a sheet's content. When a sheet is presented by Destinations, the sheet is sized to fit its content and follows the content's height as it changes.
    ///
    /// Include it in the `presentationDetents` of a ``ViewSheetPresentationOptions`` model, optionally alongside other detents like `.large`.
    /// When the sheet is at another detent, such as `.large`, its content is laid out as it would be in any other sheet, so content with a flexible height can fill it.
    ///
    /// - Note: Some container Views like `NavigationStack`, `List`, `Form` and `TabView` don't report a natural height, so a sheet containing one falls back to a `.medium` detent unless the View is given a height, such as with `.frame(height:)`. A `ScrollView` reports the full height of its content, so give it a maximum height to keep the sheet from expanding to its largest size. A `NavigationStack`'s height can also be measured from its root content and applied to the stack with `.frame(height:)`, which lets the sheet follow the content's height. To measure a `NavigationStack`'s content, include the top safe area inset so that the navigation bar's height is included. Avoid setting it directly from the `onGeometryChange` action, as due to a SwiftUI framework bug it can cause SwiftUI to stop responding or crash when the sheet is swiped down quickly from a larger detent like `.large`. Instead set the measured height inside a `Task`, as shown below.
    /// ```swift
    /// @State private var contentHeight: CGFloat?
    ///
    /// NavigationStack {
    ///     content
    ///         .onGeometryChange(for: CGFloat.self) { geometry in
    ///             geometry.size.height + geometry.safeAreaInsets.top
    ///         } action: { height in
    ///             Task { @MainActor in
    ///                 contentHeight = height
    ///             }
    ///         }
    /// }
    /// .frame(height: contentHeight)
    /// ```
    ///
    /// - Important: When debugging on iOS 27 with Xcode 27, sheets containing a `NavigationStack` can lag or stop responding while being dragged when the app is running with the debugger attached. This also affects sheets which aren't presented by Destinations, and doesn't occur when the app runs without the debugger.
    ///
    /// When the sheet is larger than its content, such as when it's expanded to a `.large` detent, use the `contentAlignment` property of ``ViewSheetPresentationOptions`` to position the content, for example to keep a `NavigationStack`'s navigation bar at the top of the sheet.
    static let fitsContent = PresentationDetent.custom(FitsContentDetent.self)
}
