//
//  TabBarControllerUITabTests.swift
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import XCTest
import UIKit
@testable import DestinationsUIKit
@testable import Destinations

@MainActor final class TabBarControllerUITabTests: XCTestCase, DestinationTypes {
    typealias PresentationConfiguration = DestinationPresentation<DestinationType, AppContentType, TabType>
    typealias SidebarTabsDestination = TabBarControllerDestination<SidebarTabBarController, SidebarTabBarController.Events, DestinationType, ContentType, TabType, InteractorType>

    override func setUp() async throws {
        DestinationsSupport.logger.options.maximumOutputLevel = .error
    }

    override func tearDown() async throws {
        sceneDelegate?.navigationController.setViewControllers([], animated: false)
        sceneDelegate?.navigationController = UINavigationController()
        sceneDelegate?.window?.rootViewController = sceneDelegate?.createRootViewController()
    }

    /// Builds a tab bar Destination whose controller uses `UITab`-based tabs.
    private func makeSidebarTabs(selectedTab: TabType = .palettes) -> (destination: SidebarTabsDestination, controller: SidebarTabBarController, colorsController: UIViewController, homeController: UIViewController)? {
        let colors = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        let colorsController = TestColorsViewController(destination: colors)
        colors.assignAssociatedController(controller: colorsController)
        let home = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let homeController = ColorDetailViewController(destination: home)
        home.assignAssociatedController(controller: homeController)

        let startingTabs: [AppTabType] = [.palettes, .home]
        guard let tabsDestination = SidebarTabsDestination(type: .tabBar(tabs: startingTabs), tabDestinations: [colors, home], tabTypes: startingTabs, selectedTab: selectedTab) else { return nil }
        let tabsController = SidebarTabBarController(destination: tabsDestination)
        tabsDestination.assignAssociatedController(controller: tabsController)
        tabsDestination.updateChildren()

        return (tabsDestination, tabsController, colorsController, homeController)
    }

    func test_tabs_are_built_as_UITabs() throws {
        guard #available(iOS 18.0, *) else { throw XCTSkip("UITab requires iOS 18") }
        let setup = try XCTUnwrap(makeSidebarTabs())

        XCTAssertEqual(setup.controller.tabs.map { $0.identifier }, ["Palettes", "Home"])
        XCTAssertTrue(setup.controller.tabs[safe: 0]?.viewController === setup.colorsController)
        XCTAssertTrue(setup.controller.tabs[safe: 1]?.viewController === setup.homeController)
    }

    func test_viewControllers_based_tabs_are_used_when_controller_does_not_build_UITabs() throws {
        guard #available(iOS 18.0, *) else { throw XCTSkip("UITab requires iOS 18") }
        let colors = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        colors.assignAssociatedController(controller: TestColorsViewController(destination: colors))
        let home = ColorDetailViewController.Destination(destinationType: .colorDetail)
        home.assignAssociatedController(controller: ColorDetailViewController(destination: home))

        let startingTabs: [AppTabType] = [.palettes, .home]
        let tabsDestination = try XCTUnwrap(TabBarControllerDestination<AppTabBarController, AppTabBarController.Events, DestinationType, ContentType, TabType, InteractorType>(type: .tabBar(tabs: startingTabs), tabDestinations: [colors, home], tabTypes: startingTabs, selectedTab: .palettes))
        let tabsController = AppTabBarController(destination: tabsDestination)
        tabsDestination.assignAssociatedController(controller: tabsController)
        tabsDestination.updateChildren()

        XCTAssertTrue(tabsController.tabs.isEmpty)
        XCTAssertEqual(tabsController.viewControllers?.count, 2)
    }

    func test_updateSelectedTab_selects_UITab() throws {
        guard #available(iOS 18.0, *) else { throw XCTSkip("UITab requires iOS 18") }
        let setup = try XCTUnwrap(makeSidebarTabs())

        try setup.destination.updateSelectedTab(type: .home)

        XCTAssertEqual(setup.destination.selectedTab.type, .home)
        XCTAssertEqual(setup.controller.selectedTab?.identifier, "Home")
        XCTAssertTrue(setup.controller.selectedViewController === setup.homeController)
    }

    func test_replaceChild_rebuilds_only_the_replaced_UITab() throws {
        guard #available(iOS 18.0, *) else { throw XCTSkip("UITab requires iOS 18") }
        let setup = try XCTUnwrap(makeSidebarTabs(selectedTab: .home))
        try setup.destination.updateSelectedTab(type: .home)
        let palettesTab = setup.controller.tabs.first
        let homeID = try XCTUnwrap(setup.destination.destinationIDsForTabs[.home])

        let newDestination = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let newController = ColorDetailViewController(destination: newDestination)
        newDestination.assignAssociatedController(controller: newController)
        setup.destination.replaceChild(currentID: homeID, with: newDestination)

        XCTAssertEqual(setup.controller.tabs.map { $0.identifier }, ["Palettes", "Home"])
        XCTAssertTrue(setup.controller.tabs.first === palettesTab, "Expected the unchanged tab to keep its UITab")
        XCTAssertTrue(setup.controller.tabs[safe: 1]?.viewController === newController)
        XCTAssertEqual(setup.controller.selectedTab?.identifier, "Home", "Expected the replaced tab to stay selected")
    }

    func test_flow_updates_selected_tab_when_UITab_is_selected() throws {
        guard #available(iOS 18.0, *) else { throw XCTSkip("UITab requires iOS 18") }
        let setup = try XCTUnwrap(makeSidebarTabs())
        let appFlow = ControllerFlow<DestinationType, TabType, ContentType>(destinationProviders: [:], startingDestination: PresentationConfiguration(presentationType: .replaceCurrent, assistantType: .basic), routesToIgnore: [.start, .colorsList, .colorDetail, .home, .tabBar(tabs: []), .sheet, .splitView, .swiftUI, .colorNav, .colorDetailSwiftUI, .navController])

        let homeTab = try XCTUnwrap(setup.controller.tabs[safe: 1])
        // the system calls this when the user selects a tab, such as from the sidebar
        appFlow.tabBarController(setup.controller, didSelectTab: homeTab, previousTab: setup.controller.tabs.first)

        XCTAssertEqual(setup.destination.selectedTab.type, .home)
    }

    func test_replaceChild_keeps_navigation_controller_UITab_of_other_tabs() throws {
        guard #available(iOS 18.0, *) else { throw XCTSkip("UITab requires iOS 18") }

        // the palettes tab is a navigation controller with a pushed Destination
        let nav = DefaultNavigationControllerDestination<EventType, DestinationType, AppContentType, TabType, InteractorType>(destinationType: .navController)
        let navController = DefaultNavigationController(destination: nav)
        nav.assignAssociatedController(controller: navController)
        let colors = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        colors.assignAssociatedController(controller: TestColorsViewController(destination: colors))
        nav.addChild(childDestination: colors, shouldAnimate: false)
        let pushed = ColorDetailViewController.Destination(destinationType: .colorDetail)
        pushed.assignAssociatedController(controller: ColorDetailViewController(destination: pushed))
        nav.addChild(childDestination: pushed, shouldAnimate: false)

        let home = ColorDetailViewController.Destination(destinationType: .colorDetail)
        home.assignAssociatedController(controller: ColorDetailViewController(destination: home))

        let startingTabs: [AppTabType] = [.palettes, .home]
        let tabsDestination = try XCTUnwrap(SidebarTabsDestination(type: .tabBar(tabs: startingTabs), tabDestinations: [nav, home], tabTypes: startingTabs, selectedTab: .palettes))
        let tabsController = SidebarTabBarController(destination: tabsDestination)
        tabsDestination.assignAssociatedController(controller: tabsController)
        tabsDestination.updateChildren()
        let palettesTab = tabsController.tabs.first

        let newHome = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let newHomeController = ColorDetailViewController(destination: newHome)
        newHome.assignAssociatedController(controller: newHomeController)
        tabsDestination.replaceChild(currentID: home.id, with: newHome)

        XCTAssertTrue(tabsController.tabs.first === palettesTab, "Expected the palettes tab to keep its UITab")
        XCTAssertTrue(tabsController.tabs.first?.viewController === navController, "Expected the palettes tab to keep its navigation controller")
        XCTAssertEqual(navController.viewControllers.count, 2, "Expected the palettes tab's navigation stack to be unchanged")
        XCTAssertTrue(tabsController.tabs[safe: 1]?.viewController === newHomeController)
    }
}
