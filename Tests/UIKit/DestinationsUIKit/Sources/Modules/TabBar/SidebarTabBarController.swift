//
//  SidebarTabBarController.swift
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit
import Destinations

/// A tab bar controller which uses `UITab`-based tabs, so its tab bar can display as a sidebar.
final class SidebarTabBarController: UITabBarController, TabBarControllerDestinationInterfacing, DestinationTypes {

    enum Events: EventTypeable {
        var rawValue: String {
            return ""
        }
    }

    typealias EventType = Events
    typealias DestinationType = RouteDestinationType
    typealias InteractorType = AppInteractorType
    typealias Destination = TabBarControllerDestination<SidebarTabBarController, EventType, DestinationType, ContentType, TabType, InteractorType>

    var destinationState: DestinationInterfaceState<Destination>

    init(destination: Destination) {
        self.destinationState = DestinationInterfaceState(destination: destination)
        super.init(nibName: nil, bundle: nil)
        if #available(iOS 18.0, *) {
            mode = .tabSidebar
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func customizeTabItem(for tab: TabType, controller: UIViewController) {
    }

    @available(iOS 18.0, *)
    func customizeTab(for tab: TabType, controller: UIViewController) -> UITab? {
        return UITab(title: tab.tabName, image: nil, identifier: tab.tabName) { _ in controller }
    }
}
