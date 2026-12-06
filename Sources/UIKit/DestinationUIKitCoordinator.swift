//
//  DestinationUIKitCoordinator.swift
//  Destinations
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit

/// This class coordinates the presentation of a Destination within the UIKit framework.
@MainActor public final class DestinationUIKitCoordinator: NSObject, DestinationUIKitCoordinating {
    
    /// A reference to the base `ControllerDestinationInterfacing` object in a UIKit app.
    public weak var baseController: (any ControllerDestinationInterfacing)?
    
    /// A closure which is called when a Destination should be removed from the ecosystem, typically after it's associated UI object is no longer being presented.
    public var removeDestinationClosure: RemoveDestinationFromFlowClosure?
        
    /// The Destination that currently should be presented.
    public var destinationToPresent: (any Destinationable)?

    /// A delegate protocol object which can subscribe to this object to receive updates about the status of destination presentations.
    public weak var delegate: DestinationInterfaceCoordinatorDelegate?
    
    /// The initializer.
    /// - Parameter baseController: A reference to the root `ControllerDestinationInterfacing` object in a UIKit app.
    public init(baseController: (any ControllerDestinationInterfacing)? = nil) {
        super.init()

        self.baseController = baseController
        
        if let navController = baseController as? UINavigationController {
            navController.delegate = self
        }
        
    }
    
    
    /// Handles the presentation of a Destination's associated `UIViewController` in a UIKit app.
    /// - Parameters:
    ///   - destination: The Destination to present.
    ///   - currentDestination: The currently presented Destination.
    ///   - parentOfCurrentDestination: The parent of the current Destination.
    ///   - configuration: The configuration object for this presentation.
    public func presentControllerDestination<DestinationType: RoutableDestinations, ContentType: ContentTypeable, TabType: TabTypeable>(
        destination: (any ControllerDestinationable<DestinationType, ContentType, TabType>)? = nil,
        currentDestination: (any ControllerDestinationable)?,
        parentOfCurrentDestination: (any ControllerDestinationable)?,
        tabBarDestinationInViewHiearchy: (any TabBarControllerDestinationable)?,
        configuration: DestinationPresentation<DestinationType, ContentType, TabType>) {
        
        let newController = destination?.currentController()
        
        destinationToPresent = destination
            
        configuration.handlePresentation(destinationToPresent: destination, rootController: baseController, currentDestination: currentDestination, parentOfCurrentDestination: parentOfCurrentDestination, removeDestinationClosure: removeDestinationClosure, presentationDelegate: self)
        
        if let navController = newController?.navigationController {
            navController.delegate = self
        } else if let navController = baseController as? UINavigationController {
            navController.delegate = self
        } else if let navController = newController as? UINavigationController, navController.delegate == nil {
            navController.delegate = self
        }

        // listen for the user dismissing a presented sheet, such as with a swipe, unless the app is already handling the sheet's presentation controller
        if case .sheet(type: .present, options: _) = configuration.presentationType, let newController, newController.presentingViewController != nil, let presentationController = newController.presentationController, presentationController.delegate == nil {
            presentationController.delegate = self
        }

    }

    
    /// Handles movement along the navigation stack.
    func handleMovement(from fromVC: UIViewController, to toVC: UIViewController) {
        guard let navController = fromVC.navigationController ?? baseController as? UINavigationController, fromVC != toVC else { return }
        
        let fromIndex = navController.viewControllers.firstIndex { $0 == fromVC }
        let toIndex = navController.viewControllers.firstIndex { $0 == toVC }
        DestinationsSupport.logger.log("👋 handle movement from \(fromVC.self) - index \(String(describing: fromIndex)) to \(toVC.self) - index \(String(describing: toIndex))", level: .verbose)

        var isDescending = false
        if let fromIndex = fromIndex, let toIndex = toIndex {
            isDescending = (toIndex >= fromIndex)
        }
        

        // Notify Flow object that the popped destination should be removed
        let isOldVCPopped = (navController.viewControllers.contains(fromVC) == false) || (navController.viewControllers.count == 1)
        if isOldVCPopped {
            if let destinationVC = fromVC as? any DestinationInterfacing, isDescending == false {
                let destination = destinationVC.destination()
                removeDestinationClosure?(destination.id)

            }
        }

        // make controller being presented the current destination
        if let presentedVC = toVC as? (any DestinationInterfacing), isDescending == false {
            let destination = presentedVC.destination()
            delegate?.didRequestCurrentDestinationChange(newDestinationID: destination.id)
        }
    }
    
    
    /// Removes Destinations whose view controllers are no longer in a navigation controller's stack, such as after a user presses the system back button, completes an edge swipe gesture, or the back button menu removes them.
    ///
    /// This function is used to keep Destinations routing state in sync with system navigation changes that weren't initiated through the Destinations ecosystem.
    /// - Parameters:
    ///   - navigationControllerDestination: The Destination which manages the navigation controller.
    ///   - navigationController: The navigation controller whose stack should be compared against the Destination's children.
    ///   - displayedController: The view controller which has just been displayed.
    func synchronizeNavigationStack(of navigationControllerDestination: any NavigatingControllerDestinationable, navigationController: UINavigationController, displayedController: UIViewController) {
        let stackControllers = navigationController.viewControllers

        // compares the Destination objects that are in the NavigatingControllerDestinationable object with the actual controllers still in the UINavigationController, and collects the Destination identifiers of the excess to remove
        let removedIDs: [UUID] = navigationControllerDestination.childDestinations().compactMap { child in
            guard let childController = (child as? any ControllerDestinationable)?.currentController() else { return nil }
            return stackControllers.contains(where: { $0 === childController }) ? nil : child.id
        }
        guard !removedIDs.isEmpty else { return }

        // remove the deepest Destinations in the navigation stack first so each removal also removes the last element of the navigator's path
        for removedID in removedIDs.reversed() {
            removeDestinationClosure?(removedID)
        }

        // tell the Flow to change the current Destination to the one that was changed to by a system navigation so that the Flow stays in sync with the current routing state
        if let displayedController = displayedController as? any DestinationInterfacing {
            delegate?.didRequestCurrentDestinationChange(newDestinationID: displayedController.destination().id)
        }
    }


    // MARK: - UINavigationControllerDelegate methods

    // Note: `navigationController(_:animationControllerFor:from:to:)` isn't implemented because when the delegate implements it, UIKit disables the system's interactive pop gestures, even when the method returns nil.

    public func navigationController(_ navigationController: UINavigationController, willShow viewController: UIViewController, animated: Bool) {
        // navigation controllers managed by a Destination are reconciled once the transition finishes
        guard !(navigationController is any NavigationControllerDestinationInterfacing) else { return }

        if let transitionCoordinator = navigationController.transitionCoordinator, let fromVC = transitionCoordinator.viewController(forKey: .from) {
            transitionCoordinator.animate(alongsideTransition: nil) { [weak self] context in
                // a cancelled transition, such as an interactive pop the user abandons, leaves the stack unchanged
                guard !context.isCancelled else { return }
                self?.handleMovement(from: fromVC, to: viewController)
            }

        } else {
            let controllersCount = navigationController.viewControllers.count
            guard controllersCount >= 2 else { return }
            handleMovement(from: navigationController.viewControllers[controllersCount-2], to: viewController)
        }
    }

    public func navigationController(_ navigationController: UINavigationController, didShow viewController: UIViewController, animated: Bool) {
        guard let navigationDestination = (navigationController as? any NavigationControllerDestinationInterfacing)?.destination() as? any NavigatingControllerDestinationable else { return }

        synchronizeNavigationStack(of: navigationDestination, navigationController: navigationController, displayedController: viewController)
    }
}


// MARK: - UIAdaptivePresentationControllerDelegate methods

extension DestinationUIKitCoordinator: UIAdaptivePresentationControllerDelegate {

    /// UIAdaptivePresentationControllerDelegate delegate method
    public func presentationControllerWillDismiss(_ presentationController: UIPresentationController) {
        let sheetController = presentationController.presentedViewController
        guard let sheetInterface = sheetController as? any DestinationInterfacing,
                let transitionCoordinator = sheetController.transitionCoordinator else { return }

        // The user is dismissing the sheet, such as with a swipe. Once the dismissal completes we should run the same system navigation that a Destinations-initiated dismissal uses.
        transitionCoordinator.animate(alongsideTransition: nil) { context in
            // the user can cancel an interactive dismissal, which leaves the sheet presented, so we shouldn't run the Destinations cleanup
            guard !context.isCancelled else { return }

            let destination = sheetInterface.destination()
            guard !destination.isSystemNavigating() else { return }

            destination.performSystemNavigationAction(navigationType: .dismissSheet, options: SystemNavigationOptions(targetID: destination.id, parentID: destination.parentDestinationID()))
        }
    }
}
