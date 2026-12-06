//
//  SheetPresentation.swift
//  Destinations
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import SwiftUI

/// Configures the presentation of a SwiftUI sheet.
@Observable
public final class SheetPresentation: SheetPresentationConfiguring {
 
    public var id: UUID = UUID()
        
    public var sheet: (any Sheetable)?
    
    public var systemDismissalClosure: SheetDismissalClosure?
    
    public var dismissedClosure: (@MainActor () -> Void)?
    
    public var shouldPresentSheet = false
    
    public var shouldPresentFullscreen = false
    
    public var presentationMode: ViewSheetPresentationOptions.PresentationMode = .sheet
    
    public var presentationDetents: Set<PresentationDetent> = []

    public var selectedDetent: PresentationDetent?
    
    public var contentInteractionMode: PresentationContentInteraction = .automatic
    
    public var backgroundInteractionMode: PresentationBackgroundInteraction = .automatic

    public var contentAlignment: Alignment = .center
    
    /// The initializer.
    /// - Parameters:
    ///   - sheet: The sheet model to present.
    ///   - dismissedClosure: A closure to be run when a sheet is dismissed.
    public init(sheet: (any Sheetable)? = nil, dismissalClosure: (@MainActor () -> Void)? = nil) {
        if let sheet {
            self.sheet = sheet
        }
        self.dismissedClosure = dismissalClosure
    }
    
    /// Provides a new sheet
    /// - Parameter sheet: A new sheet to be presented.
    public func updateSheet(_ sheet: (any Sheetable)) {        
        self.sheet = sheet
        if let options = sheet.options {
            presentationMode = options.presentationMode
            switch options.presentationMode {
                case .sheet:
                    shouldPresentFullscreen = false
                    shouldPresentSheet = true
                case .fullscreen:
                    shouldPresentFullscreen = true
                    shouldPresentSheet = false
            }
            // When the options don't specify detents, none are applied, so any detents the sheet's content applies itself are used instead of a previous sheet's detents.
            self.presentationDetents = options.presentationDetents ?? []
            self.selectedDetent = initialDetent(for: options)
            self.contentInteractionMode = options.contentInteractionMode
            self.backgroundInteractionMode = options.backgroundInteractionMode
            self.contentAlignment = options.contentAlignment
        }
    }
    
    /// Returns the initial detent of a sheet's options, if it's one of the options' detents. An initial detent which isn't one of the detents is ignored, so that the sheet opens at its default detent.
    /// - Parameter options: The presentation options object containing the detents.
    /// - Returns: The initial PresentationDetent, if one was specified.
    private func initialDetent(for options: ViewSheetPresentationOptions) -> PresentationDetent? {
        guard let initialDetent = options.initialDetent else { return nil }

        guard let presentationDetents = options.presentationDetents, presentationDetents.contains(initialDetent) else {
            let message = "The sheet's initialDetent \(initialDetent) isn't one of its presentationDetents, so it was ignored."
            Task { @MainActor in
                DestinationsSupport.logger.log(message, category: .error, level: .warning)
            }
            return nil
        }

        return initialDetent
    }

    /// Dismisses the current sheet.
    public func dismissSheet() {
        shouldPresentSheet = false
        shouldPresentFullscreen = false
    }
    
    /// Removes the current sheet, resetting this object to a default state.
    public func removeCurrentSheet() {
        self.sheet = nil
        shouldPresentSheet = false
        shouldPresentFullscreen = false
        presentationDetents = []
        selectedDetent = nil
        contentInteractionMode = .automatic
        backgroundInteractionMode = .automatic
        contentAlignment = .center
        systemDismissalClosure = nil
    }

    
    public static func == (lhs: SheetPresentation, rhs: SheetPresentation) -> Bool {
        lhs.id == rhs.id
    }
    
}
