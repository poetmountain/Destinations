//
//  GroupDestinationInternalState.swift
//  Destinations
//
//  Copyright © 2025 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import Foundation

#if canImport(UIKit)
import UIKit
#endif

#if canImport(SwiftUI)
import SwiftUI
#endif

/// This class holds internal state specific to the ``GroupedDestinationable`` protocol.
public final class GroupDestinationInternalState<DestinationType: RoutableDestinations, ContentType: ContentTypeable, TabType: TabTypeable>: GroupDestinationInternalStateable {
       
    public var childDestinations: [any Destinationable<DestinationType, ContentType, TabType>] = []
    public var currentChildDestination: (any Destinationable<DestinationType, ContentType, TabType>)?
    
    public var childWasRemovedClosure: GroupChildRemovedClosure?
    public var currentDestinationChangedClosure: GroupCurrentDestinationChangedClosure?
    
    public var supportsIgnoringCurrentDestinationStatus: Bool = false

#if canImport(SwiftUI)
    /// A closure which is called when a column of a collapsed `NavigationSplitView` disappears, such as when the user goes back to the previous column. This is used internally by Destinations.
    internal var columnDisappearedClosure: ((NavigationSplitViewColumn) -> Void)?

    /// A closure which is called when SwiftUI changes the column shown in a collapsed `NavigationSplitView`, such as when the user goes back to a previous column. This is used internally by Destinations.
    internal var compactColumnChangedClosure: ((NavigationSplitViewColumn) -> Void)?
#endif

#if canImport(UIKit)
    /// A closure which is called with the identifier of the Destination that's visible in a collapsed `UISplitViewController` after the user navigates between its columns. This is used internally by Destinations.
    internal var visibleDestinationChangedClosure: ((UUID) -> Void)?
#endif

    public init() {}

}
