//
//  ViewSheetPresentationOptions.swift
//  Destinations
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import SwiftUI

/// A model providing configuration options for SwiftUI sheet presentations.
public struct ViewSheetPresentationOptions {
    /// An enum defining the presentation modes for a SwiftUI sheet presentation.
    public enum PresentationMode: String {
        /// A `View` presented as a sheet.
        case sheet
        
        /// A `View` presented fullscreen over the current content.
        case fullscreen
    }

    /// The presentation mode of the sheet.
    public var presentationMode: PresentationMode = .sheet
    
    /// Specifies detents to the be used for the sheet.
    public var presentationDetents: Set<PresentationDetent>?

    /// The detent the sheet is initially presented at. Providing this enables tracking of the sheet's selected detent with the `selectedDetent` property of the ``SheetPresentation`` that presents the sheet, and with the `destinationSheetSelectedDetent` environment value inside the sheet. It must be one of the `presentationDetents`, otherwise it's ignored and the sheet opens at its default detent.
    public var initialDetent: PresentationDetent?
    
    /// Specifies the content interaction mode of the sheet. This is useful if you have content which needs to scroll inside your sheet.
    public var contentInteractionMode: PresentationContentInteraction = .automatic
    
    /// Specifies whether a user can interact with the content behind the sheet.
    public var backgroundInteractionMode: PresentationBackgroundInteraction = .automatic

    /// The alignment of the sheet's content when the sheet is larger than its content, such as a sheet with a `.medium` detent, or a sheet using the `.fitsContent` detent which is expanded to a larger detent. The default value is `.center`. This doesn't apply to fullscreen presentations.
    public var contentAlignment: Alignment = .center

    /// Applies the sheet's presentation sizing and placement to a view. This does nothing unless a presentation sizing or placement is provided with the iOS 18 or iOS 27 initializers, as `presentationSizing` and `presentationPlacement` aren't available in earlier versions.
    private(set) var applyPresentationModifiers: (AnyView) -> AnyView = { $0 }
    
    /// The initializer.
    /// - Parameters:
    ///   - presentationMode: The presentation mode of the sheet.
    ///   - presentationDetents: A set of PresentationDetent to the be used for the sheet. If you wish for the sheet to conform to the height of its content, include the custom `.fitsContent` detent.
    ///   - initialDetent: The detent the sheet is initially presented at, which must be one of the `presentationDetents`. Providing this enables tracking of the sheet's selected detent, which views inside the sheet can read and change with the `destinationSheetSelectedDetent` environment value.
    ///   - contentInteractionMode: Specifies the content interaction mode of the sheet.
    ///   - backgroundInteractionMode: Specifies whether a user can interact with the content behind the sheet.
    ///   - contentAlignment: The alignment of the sheet's content when the sheet is larger than its content.
    public init(presentationMode: PresentationMode? = nil, presentationDetents: Set<PresentationDetent>? = nil, initialDetent: PresentationDetent? = nil, contentInteractionMode: PresentationContentInteraction? = nil, backgroundInteractionMode: PresentationBackgroundInteraction? = nil, contentAlignment: Alignment? = nil) {
        if let presentationMode {
            self.presentationMode = presentationMode
        }
        self.presentationDetents = presentationDetents
        self.initialDetent = initialDetent
        if let initialDetent {
            assert(presentationDetents?.contains(initialDetent) == true, "📍⚠️ The initialDetent \(String(describing: initialDetent)) was not found in the supplied presentationDetents: \((presentationDetents ?? []).map { String(describing: $0)}).")
        }
        if let contentInteractionMode {
            self.contentInteractionMode = contentInteractionMode
        }
        if let backgroundInteractionMode {
            self.backgroundInteractionMode = backgroundInteractionMode
        }
        if let contentAlignment {
            self.contentAlignment = contentAlignment
        }
    }

    /// An initializer which also sets the sizing of the sheet with a `PresentationSizing`, such as `.form`, `.page`, or `.fitted`, including sizings modified with `fitted(horizontal:vertical:)` or `sticky(horizontal:vertical:)`, and custom sizings. Presentation sizing affects sheets in regular size classes, such as on iPad. This doesn't apply to fullscreen presentations.
    /// - Parameters:
    ///   - presentationMode: The presentation mode of the sheet.
    ///   - presentationDetents: A set of PresentationDetent to the be used for the sheet. If you wish for the sheet to conform to the height of its content, include the custom `.fitsContent` detent.
    ///   - initialDetent: The detent the sheet is initially presented at, which must be one of the `presentationDetents`. Providing this enables tracking of the sheet's selected detent, which views inside the sheet can read and change with the `destinationSheetSelectedDetent` environment value.
    ///   - contentInteractionMode: Specifies the content interaction mode of the sheet.
    ///   - backgroundInteractionMode: Specifies whether a user can interact with the content behind the sheet.
    ///   - contentAlignment: The alignment of the sheet's content when the sheet is larger than its content.
    ///   - presentationSizing: The sizing of the sheet. (Only available on iOS/iPadOS 18 and above)
    @available(iOS 18.0, macOS 15.0, *)
    public init<Sizing: PresentationSizing>(presentationMode: PresentationMode? = nil, presentationDetents: Set<PresentationDetent>? = nil, initialDetent: PresentationDetent? = nil, contentInteractionMode: PresentationContentInteraction? = nil, backgroundInteractionMode: PresentationBackgroundInteraction? = nil, contentAlignment: Alignment? = nil, presentationSizing: Sizing) {
        self.init(presentationMode: presentationMode, presentationDetents: presentationDetents, initialDetent: initialDetent, contentInteractionMode: contentInteractionMode, backgroundInteractionMode: backgroundInteractionMode, contentAlignment: contentAlignment)
        self.applyPresentationModifiers = { view in
            AnyView(view.presentationSizing(presentationSizing))
        }
    }

    #if swift(>=6.4)
    /// An initializer which also sets the sizing of the sheet with a `PresentationSizing`, and the placement of the sheet within the presenting view with a `PresentationPlacement`, such as `.leading`, `.center`, or `.trailing`. Presentation sizing and placement affect sheets in regular size classes, such as on iPad. These don't apply to fullscreen presentations.
    /// - Parameters:
    ///   - presentationMode: The presentation mode of the sheet.
    ///   - presentationDetents: A set of PresentationDetent to the be used for the sheet. If you wish for the sheet to conform to the height of its content, include the custom `.fitsContent` detent.
    ///   - initialDetent: The detent the sheet is initially presented at, which must be one of the `presentationDetents`. Providing this enables tracking of the sheet's selected detent, which views inside the sheet can read and change with the `destinationSheetSelectedDetent` environment value.
    ///   - contentInteractionMode: Specifies the content interaction mode of the sheet.
    ///   - backgroundInteractionMode: Specifies whether a user can interact with the content behind the sheet.
    ///   - contentAlignment: The alignment of the sheet's content when the sheet is larger than its content.
    ///   - presentationSizing: The sizing of the sheet. The default value is `.automatic`.
    ///   - presentationPlacement: The placement of the sheet within the presenting view. The default value is `.automatic`. (Only available on iOS/iPadOS 27 and above)
    @available(iOS 27.0, macOS 27.0, *)
    public init<Sizing: PresentationSizing>(presentationMode: PresentationMode? = nil, presentationDetents: Set<PresentationDetent>? = nil, initialDetent: PresentationDetent? = nil, contentInteractionMode: PresentationContentInteraction? = nil, backgroundInteractionMode: PresentationBackgroundInteraction? = nil, contentAlignment: Alignment? = nil, presentationSizing: Sizing = .automatic, presentationPlacement: PresentationPlacement = .automatic) {
        self.init(presentationMode: presentationMode, presentationDetents: presentationDetents, initialDetent: initialDetent, contentInteractionMode: contentInteractionMode, backgroundInteractionMode: backgroundInteractionMode, contentAlignment: contentAlignment)
        self.applyPresentationModifiers = { view in
            AnyView(
                view
                    .presentationSizing(presentationSizing)
                    .presentationPlacement(presentationPlacement)
            )
        }
    }
    #endif
}
