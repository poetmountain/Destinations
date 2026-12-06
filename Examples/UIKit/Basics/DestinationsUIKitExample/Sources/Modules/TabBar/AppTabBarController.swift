//
//  AppTabBarController.swift
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit
import Destinations

final class AppTabBarController: UITabBarController, TabBarControllerDestinationInterfacing, DestinationTypes {
    
    enum Events: EventTypeable {
        var rawValue: String {
            return ""
        }
    }
    
    typealias EventType = Events
    typealias DestinationType = RouteDestinationType
    typealias InteractorType = AppInteractorType
    typealias Destination = TabBarControllerDestination<AppTabBarController, EventType, DestinationType, ContentType, TabType, InteractorType>

    var destinationState: DestinationInterfaceState<Destination>

    init(destination: Destination) {
        self.destinationState = DestinationInterfaceState(destination: destination)
        super.init(nibName: nil, bundle: nil)

        // UITab-based tabs can display as a sidebar, such as on iPad or the inner display of iPhone Duo
        mode = .automatic
        
        #if compiler(>=6.4)
        if #available(iOS 27.0, *) {
            sidebar.preferredPlacement = .sidebar
        }
        #endif
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
        
    override func viewDidLoad() {
        super.viewDidLoad()

        setupTabBar()
    }
    
    func setupTabBar() {
        tabBar.unselectedItemTintColor = .black
        tabBar.tintColor = .systemBlue

        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()

        appearance.stackedLayoutAppearance.normal.titlePositionAdjustment =  UIOffset(horizontal: 0, vertical: 4)
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor.black, .font: UIFont.systemFont(ofSize: 14)]
        
        appearance.stackedItemPositioning = .automatic

        self.tabBar.standardAppearance = appearance
        self.tabBar.scrollEdgeAppearance = appearance
    }
    
    
    func customizeTab(for tab: AppTabType, controller: UIViewController) -> UITab? {
        return UITab(title: tab.tabName, image: UIImage(systemName: tab.imageName), identifier: tab.rawValue) { _ in controller }
    }


}
