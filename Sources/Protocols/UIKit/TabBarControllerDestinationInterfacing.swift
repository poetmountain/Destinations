//
//  TabBarControllerDestinationInterfacing.swift
//  Destinations
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit

/// A protocol representing a `UITabBarController` class which conforms to Destinations.
@MainActor public protocol TabBarControllerDestinationInterfacing<TabType>: TabBarDestinationInterfacing, ControllerDestinationInterfacing, UITabBarController where Destination: TabBarControllerDestinationable<DestinationType, ContentType, TabType> {

    /// Returns the currently presented controller in the specified tab.
    /// - Parameter tab: The tab type.
    /// - Returns: A `UIViewController`, if one is found.
    func currentController(for tab: TabType) -> (any ControllerDestinationInterfacing)?
    
    /// This method gives a chance to customize `UITabItem`s during tabs setup, and should be implemented in concrete `UITabBarController` classes conforming to this protocol.
    /// - Parameters:
    ///   - tab: The tab to customize.
    ///   - navigationController: The navigation controller whose `tabItem` property should be customized.
    func customizeTabItem(for tab: TabType, controller: UIViewController)

    /// Returns a `UITab` representing the specified tab, which opts this `UITabBarController` into the `UITab`-based tabs introduced in iOS 18. Using `UITab` objects enables the tab bar to display as a sidebar, such as on iPad or the inner display of iPhone Duo, when the controller's `mode` is set to `.tabSidebar`.
    ///
    /// The default implementation returns `nil`, which uses the `viewControllers`-based tabs supported by all OS versions. When this method returns `UITab` objects, ``customizeTabItem(for:controller:)`` isn't called, and each tab's title, image, and badge are set on the `UITab` rather than on the controller's `tabBarItem`.
    ///
    /// - Important: The returned tab's `viewControllerProvider` must return the supplied `controller`, and each tab's `identifier` must be unique.
    /// - Parameters:
    ///   - tab: The tab type to build a `UITab` for.
    ///   - controller: The controller to display in the tab.
    /// - Returns: A `UITab` for the tab, or `nil` to use `viewControllers`-based tabs.
    @available(iOS 18.0, *)
    func customizeTab(for tab: TabType, controller: UIViewController) -> UITab?
    
    /// Returns the `tabIndex` for the requested tab type.
    /// - Parameter tab: The tab type.
    /// - Returns: The `tabIndex` of the tab, if the requested tab type was found.
    func tabIndex(for tab: TabType) -> Int?
    
    /// Returns a tab type associated with the specified Destination.
    /// - Parameter destinationID: The Destination identifier associated with the requested tab.
    /// - Returns: The requested tab type, if one was found.
    func tab(destinationID: UUID) -> TabType?
    
    /// Switches the active tab
    ///
    /// Note: Requesting a tab type that isn't in the active tabs list will result in a `DestinationsError.tabNotFound` error being thrown.
    /// - Parameter type: The type of tab to make to.
    func gotoTab(_ type: TabType) throws
}

public extension TabBarControllerDestinationInterfacing {

    func customizeTabItem(for tab: TabType, controller: UIViewController) {}
    
    @available(iOS 18.0, *)
    func customizeTab(for tab: TabType, controller: UIViewController) -> UITab? {
        return nil
    }
    func tabIndex(for tab: TabType) -> Int? {
        return destination().tabIndex(for: tab)
    }
    
    func tab(destinationID: UUID) -> TabType? {
        return destination().tab(destinationID: destinationID)
    }
    
    func gotoTab(_ type: TabType) throws {
        try destination().updateSelectedTab(type: type)
    }
    
    
    func currentController(for tab: TabType) -> (any ControllerDestinationInterfacing)? {
        
        let currentDestination = destination().currentDestination(for: tab)
        
        return currentDestination?.currentController()

    }

}
