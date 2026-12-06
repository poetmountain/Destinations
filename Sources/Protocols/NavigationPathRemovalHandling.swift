//
//  NavigationPathRemovalHandling.swift
//  Destinations
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import Foundation

/// This protocol represents an object which handles elements being removed from a ``DestinationPathNavigating`` object's path by the system navigation stack itself, such as from the system back button or the edge swipe gesture.
@MainActor public protocol NavigationPathRemovalHandling: AnyObject {

    /// Handles path elements which the system navigation stack has already removed from the path.
    /// - Parameter removedIDs: The identifiers of the removed path elements, in path order.
    func handleNavigationStackRemovals(removedIDs: [UUID])
}
