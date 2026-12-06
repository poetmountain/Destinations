//
//  ControllerFlow.swift
//  Destinations
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit

/// A concrete Flow class designed to be used to manage Destinations flows within the UIKit framework. In most cases creating a custom Flow object is unnecessary, and this class can be used as-is in your UIKit-based app.
public final class ControllerFlow<DestinationType: RoutableDestinations, TabType: TabTypeable, ContentType: ContentTypeable>: NSObject, ControllerFlowable, UITabBarControllerDelegate, UISplitViewControllerDelegate {

    /// An enum which defines all routable Destinations in the app.
    public typealias DestinationType = DestinationType
    
    /// An enum which defines types of tabs in a tab bar.
    public typealias TabType = TabType
    
    /// An enum which defines the types of content that are able to be sent through Destinations.
    public typealias ContentType = ContentType
    
    public typealias InterfaceCoordinator = DestinationUIKitCoordinator
    
    public var activeDestinations: [any Destinationable<DestinationType, ContentType, TabType>] = []
    
    public var currentDestination: (any Destinationable<DestinationType, ContentType, TabType>)?
        
    public var destinationProviders: [DestinationType: any ControllerDestinationProviding] = [:]
            
    public var uiCoordinator: DestinationUIKitCoordinator? = DestinationUIKitCoordinator()
            
    public var rootDestination: (any Destinationable<DestinationType, ContentType, TabType>)?

    public var destinationQueue: [DestinationPresentation<DestinationType, ContentType, TabType>] = []
    
    public var isPresentingDestinationPath: Bool = false

    /// The starting Destination in the Flow.
    public var startingDestination: DestinationPresentation<DestinationType, ContentType, TabType>?
        
    /// The initializer.
    /// - Parameters:
    ///   - destinationProviders: A dictionary of Destination providers whose keys are an enum of Destination types. The Destination type represents the type of Destination each provider can provide.
    ///   - startingDestination: The starting Destination.
    ///   - routesToIgnore: An optional list of routes to ignore when checking for Provider assignments.
    public init(destinationProviders: [DestinationType: any ControllerDestinationProviding], startingDestination: DestinationPresentation<DestinationType, ContentType, TabType>, routesToIgnore: [DestinationType]? = nil) {
        self.destinationProviders = destinationProviders
        self.startingDestination = startingDestination

        super.init()
        
        self.uiCoordinator?.removeDestinationClosure = { [weak self]  (_ removalID: UUID) in
            guard let strongSelf = self else { return }
            if let oldDestination = strongSelf.destination(for: removalID) as? any ControllerDestinationable<DestinationType, ContentType, TabType> {
                oldDestination.prepareForDisappearance(wasVisible: true)
            }
            strongSelf.removeDestination(destinationID: removalID)
        }
        self.uiCoordinator?.delegate = self
        
        providersPreflight(routesToIgnore: routesToIgnore)
        
    }

    public func start()  {
        if let startingDestination {
            let loggingStartingAction: String = startingDestination.destinationType != nil ? startingDestination.destinationType.debugDescription : "\(startingDestination.presentationType.rawValue)"
            DestinationsSupport.logger.log("🏁 Starting Destinations flow with \(loggingStartingAction).")
            
            if case DestinationPresentationType.destinationPath(path: let path) = startingDestination.presentationType {
                self.presentDestinationPath(path: path)
            } else {
                rootDestination = presentDestination(configuration: startingDestination)

            }
            
        }
    }
    
    public func assignBaseController(_ baseController: any ControllerDestinationInterfacing) {
        uiCoordinator?.baseController = baseController
    }
    
    public func destination(for configuration: DestinationPresentation<DestinationType, ContentType, TabType>) -> (any ControllerDestinationable<DestinationType, ContentType, TabType>)? {
        var existingDestination: (any ControllerDestinationable<DestinationType, ContentType, TabType>)?
        let existingID: UUID? = configuration.actionTargetID
        
        if let existingID {
            if configuration.actionType == .presentation, let activeDestination = activeDestinations.first(where: { $0.parentDestinationID() == existingID }) as? any ControllerDestinationable<DestinationType, ContentType, TabType> {
                existingDestination = activeDestination
                
            } else if configuration.actionType == .systemNavigation, let activeDestination = activeDestinations.first(where: { $0.id == existingID }) as? any ControllerDestinationable<DestinationType, ContentType, TabType>  {
                existingDestination = activeDestination
            }

        }
        
        if let destinationToReturn = existingDestination ?? buildDestination(for: configuration) {
            return destinationToReturn
        } else {
            return nil
        }

    }
    
    @discardableResult public func presentDestination(configuration: DestinationPresentation<DestinationType, ContentType, TabType>) -> (any ControllerDestinationable<DestinationType, ContentType, TabType>)? {
        
        if case DestinationPresentationType.destinationPath(path: let path) = configuration.presentationType {
            self.presentDestinationPath(path: path, contentToPass: configuration.contentType)
            return nil
        }
                
        var parentOfCurrentDestination: (any ControllerDestinationable<DestinationType, ContentType, TabType>)?
        
        if let parentID = currentDestination?.parentDestinationID(), let parent = self.destination(for: parentID) as? any ControllerDestinationable<DestinationType, ContentType, TabType> {
            parentOfCurrentDestination = parent
        }
        
        if case .moveToNearest = configuration.presentationType, configuration.destinationType != nil {
            guard let destinationToVisit = configuration.destinationType else {
                let template = DestinationsSupport.errorMessage(for: .undefinedDestinationType(message: ""))
                let message = String(format: template, configuration.presentationType.rawValue)
                DestinationsSupport.logError(error: DestinationsError.undefinedDestinationType(message: message))
                
                return nil
            }
            
            let targetDestination = removeDestinationsBefore(nearest: destinationToVisit)
            
            // assign the target ID of the destination to move to
            if let targetDestination {
                configuration.actionTargetID = targetDestination.id
            } else {
                return nil
            }
        }
        
        let newDestination = self.destination(for: configuration)
                
        var currentDestination = currentDestination as? any ControllerDestinationable<DestinationType, ContentType, TabType>
        
        if case .splitView(column: let column) = configuration.presentationType, let current = currentDestination {
            guard column.uiKit != nil else {
                let template = DestinationsSupport.errorMessage(for: .undefinedSplitViewColumnType(message: ""))
                let message = String(format: template, "uiKit")
                DestinationsSupport.logError(error: DestinationsError.undefinedSplitViewColumnType(message: message))
                
                return nil
            }
            
            currentDestination = findSplitViewInViewHierarchy(currentDestination: current)
        }

        var tabDestination: (any TabBarControllerDestinationable<DestinationType, ContentType, TabType>)?
        if let currentDestination = currentDestination ?? rootDestination as? any ControllerDestinationable {
            tabDestination = findTabBarInViewHierarchy(currentDestination: currentDestination)
        }
        
        if let newDestination, let newController = newDestination.currentController() {

            if let tabController = newDestination.currentController() as? UITabBarController {
                tabController.delegate = self
            }

            // listen for the user navigating between the columns of a collapsed split view, unless the app is already handling the split view controller's delegate
            if let splitViewController = newDestination.currentController() as? UISplitViewController, splitViewController.delegate == nil {
                splitViewController.delegate = self
            }
                        
            if let tabDestination, currentDestination != nil {
                configuration.tabBarControllerDestination = tabDestination
            }
            
            if rootDestination == nil {
                rootDestination = newDestination
            }
            
            // Called every time a Destination is newly presented (hence not when going back in a navigation stack)
            if case DestinationPresentationType.navigationStack(type: let navigationType) = configuration.presentationType {
                
                if let currentDestination, let navigator = findNavigatorInViewHierarchy(searchDestination: currentDestination), let navID = navigator.navigatorDestinationID, let navDestination = self.destination(for: navID) as? any NavigatingControllerDestinationable<DestinationType, ContentType, TabType> {
                    parentOfCurrentDestination = navDestination
                    // assign the navigator presenting this Destination
                    newDestination.setPresentingNavigator(navigator: navigator)
                }
                
                if navigationType == .present {
                    newDestination.prepareForPresentation()
                }
            } else {
                newDestination.prepareForPresentation()
            }
            
            if case DestinationPresentationType.tabBar(tab: _) = configuration.presentationType {
                if let currentDestination, let navigator = findNavigatorInViewHierarchy(searchDestination: currentDestination), let navID = navigator.navigatorDestinationID, let navDestination = self.destination(for: navID) as? any NavigatingControllerDestinationable<DestinationType, ContentType, TabType> {
                    parentOfCurrentDestination = navDestination
                    // assign the navigator presenting this Destination
                    newDestination.setPresentingNavigator(navigator: navigator)
                }
            }
            
            configuration.completionClosure = self.presentationCompletionClosure(for: configuration, destination: newDestination)
            
            updateDestination(destination: newDestination)

            // handle use case where the top-level Destination should be replaced
            if configuration.presentationType == .replaceRoot || (configuration.presentationType == .replaceCurrent && activeDestinations.count == 1) {
                
                replaceRootDestination(with: newDestination)

                uiCoordinator?.baseController?.attach(viewController: newController)
            }
            
            uiCoordinator?.presentControllerDestination(destination: newDestination, currentDestination: currentDestination, parentOfCurrentDestination: parentOfCurrentDestination, tabBarDestinationInViewHiearchy: tabDestination, configuration: configuration)
            
            return newDestination
            
        } else {
            
            if let tabDestination, currentDestination != nil {
                configuration.tabBarControllerDestination = tabDestination
            }
            
            configuration.completionClosure = self.presentationCompletionClosure(for: configuration, destination: nil)
            
           uiCoordinator?.presentControllerDestination(destination: newDestination, currentDestination: currentDestination, parentOfCurrentDestination: parentOfCurrentDestination, tabBarDestinationInViewHiearchy: tabDestination, configuration: configuration)
            
        }

        return nil
        
    }
    
    
    public func presentationCompletionClosure(for configuration: DestinationPresentation<DestinationType, ContentType, TabType>, destination: (any Destinationable<DestinationType, ContentType, TabType>)? = nil) -> PresentationCompletionClosure? {
        var closure: PresentationCompletionClosure?
        
        switch configuration.presentationType {
            case .navigationStack(type: .goBack), .moveToNearest:
                closure = self.defaultNavigationBackCompletionClosure(configuration: configuration)

            case .sheet(type: .dismiss, options: _):
                closure = self.defaultSheetDismissalCompletionClosure(configuration: configuration)
                
            default:
                closure = self.defaultCompletionClosure(configuration: configuration, destination: destination)
                
        }
        
        return closure
    }
    
    
    // MARK: UITabBarControllerDelegate methods
    
    /// UITabBarControllerDelegate delegate method
    public func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {

        guard let controller = tabBarController as? any TabBarControllerDestinationInterfacing, let tabDestination = controller.destination() as? any TabBarControllerDestinationable<DestinationType, ContentType, TabType> else { return
        }

        if let tabType = tabDestination.tab(containing: viewController) {
            try? tabDestination.updateSelectedTab(type: tabType)
        }

    }

    /// UITabBarControllerDelegate delegate method
    ///
    /// This is only called for `UITab`-based tabs (iOS 18+), including when the user selects a tab in the sidebar.
    @available(iOS 18.0, *)
    public func tabBarController(_ tabBarController: UITabBarController, didSelectTab selectedTab: UITab, previousTab: UITab?) {

        guard let controller = tabBarController as? any TabBarControllerDestinationInterfacing, let tabDestination = controller.destination() as? any TabBarControllerDestinationable<DestinationType, ContentType, TabType>, let selectedController = selectedTab.viewController else { return }

        if let tabType = tabDestination.tab(containing: selectedController), tabType != tabDestination.selectedTab.type {
            try? tabDestination.updateSelectedTab(type: tabType)
        }
    }

    // MARK: UISplitViewControllerDelegate methods

    /// UISplitViewControllerDelegate delegate method
    public func splitViewController(_ svc: UISplitViewController, willShow column: UISplitViewController.Column) {
        splitViewDestination(for: svc)?.updateCurrentDestinationForVisibleColumn()
    }

    /// UISplitViewControllerDelegate delegate method
    public func splitViewController(_ svc: UISplitViewController, willHide column: UISplitViewController.Column) {
        splitViewDestination(for: svc)?.updateCurrentDestinationForVisibleColumn()
    }

    /// UISplitViewControllerDelegate delegate method
    public func splitViewControllerDidCollapse(_ svc: UISplitViewController) {
        splitViewDestination(for: svc)?.updateCurrentDestinationForVisibleColumn()
    }

    /// Returns the split view Destination associated with a `UISplitViewController`.
    /// - Parameter splitViewController: The split view controller.
    /// - Returns: A split view Destination, if one was found.
    private func splitViewDestination(for splitViewController: UISplitViewController) -> (any SplitViewControllerDestinationable<DestinationType, ContentType, TabType>)? {
        guard let controller = splitViewController as? any ControllerDestinationInterfacing else { return nil }
        return controller.destination() as? any SplitViewControllerDestinationable<DestinationType, ContentType, TabType>
    }
    
}

extension ControllerFlow: DestinationInterfaceCoordinatorDelegate {
    public func didRequestCurrentDestinationChange(newDestinationID: UUID) {
        if let presentedDestination = self.destination(for: newDestinationID), presentedDestination.id != currentDestination?.id {
            updateCurrentDestination(destination: presentedDestination)
        }
    }
}

