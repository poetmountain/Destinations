//
//  NavigatingViewDestinationable.swift
//  Destinations
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import Foundation

/// This protocol represents a type of Destination which manages a SwiftUI `NavigationStack`.
@MainActor public protocol NavigatingViewDestinationable<DestinationType, ContentType, TabType>: GroupedViewDestinationable, NavigationPathRemovalHandling where ViewType: NavigatingDestinationInterfacing {
    
    /// Removes the current Destination and navigates to the previous Destination in the stack, if one exists.
    /// - Parameter previousPresentationID: An optional unique identifier of the previous Destination.
    func navigateBackInStack(previousPresentationID: UUID?)
    
    /// Returns the navigator which manages the `NavigationStack`.
    func navigator() -> (any DestinationPathNavigating)?

}

public extension NavigatingViewDestinationable {
    
    var supportsIgnoringCurrentDestinationStatus: Bool {
        return false
    }
    
    func addChild(childDestination: any Destinationable<DestinationType, ContentType, TabType>, shouldSetDestinationAsCurrent: Bool? = true, shouldAnimate: Bool? = true) {
        DestinationsSupport.logger.log("Adding child \(childDestination.type) to NavigationStack \(childDestination.id)", level: .verbose)
        
        // listen for the NavigationStack removing Destinations on its own, such as from the system back button or the edge swipe gesture
        navigator()?.removalHandler = self
        
        navigator()?.addPathElement(item: childDestination.id, shouldAnimate: shouldAnimate)
        groupInternalState.childDestinations.append(childDestination)
        // shouldSetDestinationAsCurrent is ignored for NavigationStacks because a new Destination should always become the current one
        groupInternalState.currentChildDestination = childDestination
        
        childDestination.setParentID(id: id)
        
    }
    
    func replaceChild(currentID: UUID, with newDestination: any Destinationable<DestinationType, ContentType, TabType>, removeDestinationFromFlowClosure: RemoveDestinationFromFlowClosure? = nil) {
        
        navigateBackInStack()
        addChild(childDestination: newDestination)
        
        removeDestinationFromFlowClosure?(currentID)
    }
    
    func navigateBackInStack(previousPresentationID: UUID? = nil) {
        navigator()?.backToPreviousPathElement(previousPresentationID: previousPresentationID)
    }
    
    func navigator() -> (any DestinationPathNavigating)? {
        return view?.destinationState.navigator
    }
    
    /// Removes Destinations which the `NavigationStack` has already removed from its path, running the same back navigation process as ``ViewDestinationable/moveBackInNavigationStack()``.
    /// - Parameter removedIDs: The identifiers of the removed path elements, in path order.
    func handleNavigationStackRemovals(removedIDs: [UUID]) {
        // go back one Destination at a time, starting with the deepest, so that the Flow's current Destination is always the one being removed
        for (index, removedID) in removedIDs.enumerated().reversed() {
            guard let childDestination = childForIdentifier(destinationIdentifier: removedID) as? any ViewDestinationable<DestinationType, ContentType, TabType> else { continue }
            
            DestinationsSupport.logger.log("NavigationStack removed \(childDestination.type) : \(childDestination.id)", level: .verbose)
            
            let targetID = (index > 0) ? removedIDs[safe: index-1] : (navigator()?.currentPathElement() ?? id)
            var options = SystemNavigationOptions(targetID: targetID)
            options.isNavigationPathAlreadyUpdated = true
            
            childDestination.performSystemNavigationAction(navigationType: .navigateBackInStack, options: options)
        }
    }
    
    func removeAllChildren() {
        
        navigator()?.removeAll()

        for childDestination in groupInternalState.childDestinations.reversed() {
            removeChild(identifier: childDestination.id, removeDestinationFromFlowClosure: nil)
        }
        

    }
    
    func removeChild(identifier: UUID, removeDestinationFromFlowClosure: RemoveDestinationFromFlowClosure?) {
        guard let childIndex = groupInternalState.childDestinations.firstIndex(where: { $0.id == identifier}), let childDestination = groupInternalState.childDestinations[safe: childIndex] else { return }
        
        DestinationsSupport.logger.log("Removing NavigationStack child \(childDestination.id) : \(childDestination.type)", level: .verbose)
        
        // remove presentationID from navigator so that it doesn't create a false positive disappearance
        navigator()?.currentPresentationID = nil
        
        if let groupedChild = childDestination as? any GroupedViewDestinationable {
            groupedChild.removeAllChildren()
        }
                
        groupInternalState.childDestinations.remove(at: childIndex)
        
        if let currentChildDestination = groupInternalState.currentChildDestination, childDestination.id == currentChildDestination.id {
            groupInternalState.currentChildDestination = nil
        }
        
        childDestination.removeAssociatedInterface()

        groupInternalState.childWasRemovedClosure?(identifier)
        
        // find and set new active child destination
        if let newCurrentID = navigator()?.navigationPath.last, let newCurrent = groupInternalState.childDestinations.first(where: { $0.id == newCurrentID }) {
            groupInternalState.currentChildDestination = newCurrent
        }
        
        groupInternalState.currentDestinationChangedClosure?(groupInternalState.currentChildDestination?.id)
        
        removeDestinationFromFlowClosure?(identifier)

    }
}
