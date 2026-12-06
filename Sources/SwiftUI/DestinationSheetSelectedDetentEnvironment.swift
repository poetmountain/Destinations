//
//  DestinationSheetSelectedDetentEnvironment.swift
//  Destinations
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import SwiftUI

public extension EnvironmentValues {
    /// A binding to the selected detent of the Destinations sheet containing this view. This allows the sheet's content to read and change the sheet's detent. The value is `nil` when the sheet's selected detent isn't tracked, and the binding itself is `nil` outside of a sheet presented by Destinations.
    ///
    /// Tracking of the selected detent is enabled by providing an `initialDetent` in the sheet's ``ViewSheetPresentationOptions``.
    ///
    /// Views in the sheet can read the binding's value to show the current detent, and set it to move the sheet to another detent:
    /// ```swift
    /// @Environment(\.destinationSheetSelectedDetent) private var selectedDetent
    ///
    /// Button("Expand") {
    ///     selectedDetent?.wrappedValue = .large
    /// }
    /// ```
    ///
    /// When the detent should be chosen by the sheet's state model, for example based on the result of a network request, give the state model a property for the detent it wants and sync it with this value in both directions. Syncing the selected detent back to the state model keeps the two values in agreement when the user drags the sheet, so that the state model choosing the same detent again is still a change which moves the sheet:
    /// ```swift
    /// .onChange(of: stateModel.preferredDetent) { _, detent in
    ///     selectedDetent?.wrappedValue = detent
    /// }
    /// .onChange(of: selectedDetent?.wrappedValue, initial: true) { _, detent in
    ///     stateModel.preferredDetent = detent
    /// }
    /// ```
    @Entry var destinationSheetSelectedDetent: Binding<PresentationDetent?>? = nil
}
