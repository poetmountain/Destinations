//
//  SplitViewControllerDestinationableTests.swift
//  DestinationsUIKitTests
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import XCTest
import UIKit
@testable import DestinationsUIKit
@testable import Destinations

@MainActor final class SplitViewControllerDestinationableTests: XCTestCase, DestinationTypes {

    public typealias PresentationConfiguration = DestinationPresentation<DestinationType, AppContentType, TabType>

    override func setUp() async throws {
        DestinationsSupport.logger.options.maximumOutputLevel = .error
    }

    override func tearDown() async throws {
        sceneDelegate?.navigationController.setViewControllers([], animated: false)
        sceneDelegate?.navigationController = UINavigationController()
        sceneDelegate?.window?.rootViewController = sceneDelegate?.createRootViewController()
    }

    func test_column_for_destinationID() {
        let colors = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        let home = ColorDetailViewController.Destination(destinationType: .colorDetail)
        
        let splitViewDestination = SplitViewControllerDestination<EventType, DestinationType, ContentType, TabType, InteractorType>(type: .splitView, destinationsForColumns: [.primary: colors, .secondary: home])
        
        let colorsColumn = splitViewDestination.column(destinationID: colors.id)
        XCTAssertEqual(colorsColumn, .primary)
        
        let homeColumn = splitViewDestination.column(destinationID: home.id)
        XCTAssertEqual(homeColumn, .secondary)
        
    }

    
    func test_replaceChild() {
        let colors = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        let colorsController = TestColorsViewController(destination: colors)
        colors.assignAssociatedController(controller: colorsController)
        let home = ControllerDestination<HomeViewController, HomeEvents, DestinationType, ContentType, TabType, InteractorType>(destinationType: .home, destinationConfigurations: nil, navigationConfigurations: nil)
        let homeController = HomeViewController(destination: home)
        home.assignAssociatedController(controller: homeController)
        
        let nav = DefaultNavigationControllerDestination<EventType, DestinationType, AppContentType, TabType, InteractorType>(destinationType: .navController)
        let controller = DefaultNavigationController(destination: nav)
        nav.assignAssociatedController(controller: controller)
        
        let splitViewDestination = SplitViewControllerDestination<EventType, DestinationType, ContentType, TabType, InteractorType>(type: .splitView, destinationsForColumns: [.primary: colors, .secondary: nav])
        let splitViewController = SplitViewController(destination: splitViewDestination, style: .doubleColumn)
        splitViewDestination.assignAssociatedController(controller: splitViewController)
        splitViewDestination.updateChildren()
               
        splitViewDestination.presentDestination(destination: home, in: .secondary)
        
        wait(timeout: 0.3)
        
        let newDestination = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let newController = ColorDetailViewController(destination: newDestination)
        newDestination.assignAssociatedController(controller: newController)

        wait(timeout: 0.3)

        splitViewDestination.replaceChild(currentID: home.id, with: newDestination)
                
        // new Destination should be a child
        XCTAssertTrue(splitViewDestination.childDestinations().contains(where: { $0.id == newDestination.id }), "Expected new Destination to be in the childDestinations array")
        
        // home Destination should not be a child
        XCTAssertFalse(splitViewDestination.childDestinations().contains(where: { $0.id == home.id }), "Expected the old Destination to be removed from childDestinations")
        
        // new Destination should be the new current
        XCTAssertEqual(splitViewDestination.currentChildDestination()?.id, newDestination.id, "Expected new Destination to be the current child, but found \(String(describing: splitViewDestination.currentChildDestination()?.id))")

        // currentDestination should find the current Destination
        let current = splitViewDestination.currentDestination(for: .secondary)
        XCTAssertEqual(current?.id, newDestination.id, "Expected the child Destination to be colorDetail, but the current is \(String(describing: current?.type))")
    
        
    }
    
    func test_presentDestination() {
        let colors = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        let colorsController = TestColorsViewController(destination: colors)
        colors.assignAssociatedController(controller: colorsController)
        
        let home = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let homeController = ColorDetailViewController(destination: home)
        home.assignAssociatedController(controller: homeController)
        
        let splitViewDestination = SplitViewControllerDestination<EventType, DestinationType, ContentType, TabType, InteractorType>(type: .splitView, destinationsForColumns: [.primary: colors, .secondary: home])
        let splitViewController = SplitViewController(destination: splitViewDestination, style: .doubleColumn)
        splitViewDestination.assignAssociatedController(controller: splitViewController)
        splitViewDestination.updateChildren()
        
        let newDestination = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let newController = ColorDetailViewController(destination: newDestination)
        newDestination.assignAssociatedController(controller: newController)
        splitViewDestination.presentDestination(destination: newDestination, in: .secondary)
        
        XCTAssertEqual(newDestination.parentDestinationID(), splitViewDestination.id)
        XCTAssertTrue(splitViewDestination.childDestinations().contains { $0.id == newDestination.id })

        let thirdDestination = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let thirdController = ColorDetailViewController(destination: thirdDestination)
        thirdDestination.assignAssociatedController(controller: thirdController)
        splitViewDestination.presentDestination(destination: thirdDestination, in: .secondary)
        
        XCTAssertEqual(thirdDestination.parentDestinationID(), splitViewDestination.id)
        XCTAssertTrue(splitViewDestination.childDestinations().contains { $0.id == thirdDestination.id })
        XCTAssertEqual(splitViewDestination.currentDestination(for: .secondary)?.id, thirdDestination.id)

        // each presentation replaces the secondary column's Destination, so only the primary column and the last presentation remain
        XCTAssertEqual(splitViewDestination.childDestinations().count, 2)
        XCTAssertFalse(splitViewDestination.childDestinations().contains { $0.id == home.id || $0.id == newDestination.id })
        
    }
    
    
    func test_currentDestination() {
        let colors = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        let colorsController = TestColorsViewController(destination: colors)
        colors.assignAssociatedController(controller: colorsController)
        
        let home = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let homeController = ColorDetailViewController(destination: home)
        home.assignAssociatedController(controller: homeController)
        
        let nav = DefaultNavigationControllerDestination<EventType, DestinationType, AppContentType, TabType, InteractorType>(destinationType: .navController)
        let controller = DefaultNavigationController(destination: nav)
        nav.assignAssociatedController(controller: controller)
        
        let splitViewDestination = SplitViewControllerDestination<EventType, DestinationType, ContentType, TabType, InteractorType>(type: .splitView, destinationsForColumns: [.primary: colors, .secondary: nav])
        let splitViewController = SplitViewController(destination: splitViewDestination, style: .doubleColumn)
        splitViewDestination.assignAssociatedController(controller: splitViewController)
        splitViewDestination.updateChildren()
        
        splitViewDestination.presentDestination(destination: home, in: .secondary)
        wait(timeout: 0.3)
        
        let newDestination = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let newController = ColorDetailViewController(destination: newDestination)
        newDestination.assignAssociatedController(controller: newController)
        splitViewDestination.presentDestination(destination: newDestination, in: .secondary)
        
        wait(timeout: 0.3)
        
        let childDestination = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let childController = ColorDetailViewController(destination: childDestination)
        childDestination.assignAssociatedController(controller: childController)
        splitViewDestination.presentDestination(destination: childDestination, in: .secondary)
    
        wait(timeout: 0.3)
        
        let current = splitViewDestination.currentDestination(for: .secondary)
        
        // currentDestination should find the current Destination
        XCTAssertEqual(current?.id, childDestination.id, "Expected the child Destination to be the current one, but the current is \(String(describing: current?.type))")
        
        XCTAssertEqual(splitViewDestination.currentChildDestination()?.id, childDestination.id, "Expected the child Destination to be the current one, but the current is \(String(describing: splitViewDestination.currentChildDestination()?.type))")
        
    }
    
    func test_rootDestination() {
        let colors = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        let colorsController = TestColorsViewController(destination: colors)
        colors.assignAssociatedController(controller: colorsController)
        let home = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let homeController = ColorDetailViewController(destination: home)
        home.assignAssociatedController(controller: homeController)
        
        let splitViewDestination = SplitViewControllerDestination<EventType, DestinationType, ContentType, TabType, InteractorType>(type: .splitView, destinationsForColumns: [.primary: colors, .secondary: home])
        let splitViewController = SplitViewController(destination: splitViewDestination, style: .doubleColumn)
        splitViewDestination.assignAssociatedController(controller: splitViewController)
        splitViewDestination.updateChildren()
        
        let newDestination = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let newController = ColorDetailViewController(destination: newDestination)
        newDestination.assignAssociatedController(controller: newController)
        splitViewDestination.presentDestination(destination: newDestination, in: .secondary)
        
        let childDestination = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let childController = ColorDetailViewController(destination: childDestination)
        childDestination.assignAssociatedController(controller: childController)
        splitViewDestination.presentDestination(destination: childDestination, in: .secondary)
    
        let root = splitViewDestination.rootDestination(for: .secondary)
        
        // the secondary column's root is a single Destination rather than a navigation controller, so each presentation replaces it as the root
        XCTAssertEqual(root?.id, childDestination.id, "Expected the child Destination to be the current one, but the current is \(String(describing: root?.type))")
        
    }
    
    func test_updateColumnControllers() {
        let colors = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        let colorsController = TestColorsViewController(destination: colors)
        colors.assignAssociatedController(controller: colorsController)
        let home = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let homeController = ColorDetailViewController(destination: home)
        home.assignAssociatedController(controller: homeController)
        
        let splitViewDestination = SplitViewControllerDestination<EventType, DestinationType, ContentType, TabType, InteractorType>(type: .splitView, destinationsForColumns: [.primary: colors, .secondary: home])
        let splitViewController = SplitViewController(destination: splitViewDestination, style: .doubleColumn)
        splitViewDestination.assignAssociatedController(controller: splitViewController)
        splitViewDestination.updateChildren()
        
        let newDestination = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let newController = ColorDetailViewController(destination: newDestination)
        newDestination.assignAssociatedController(controller: newController)
        
        let childDestination = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let childController = ColorDetailViewController(destination: childDestination)
        childDestination.assignAssociatedController(controller: childController)

        splitViewDestination.updateColumnControllers(columns: [.primary: newDestination.id, .secondary: childDestination.id])
        
        XCTAssertEqual(splitViewDestination.destinationIDsForColumns[.primary], newDestination.id)
        XCTAssertEqual(splitViewDestination.destinationIDsForColumns[.secondary], childDestination.id)

    }

    func test_presentDestination_shows_column_when_collapsed() {
        let colors = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        let colorsController = TestColorsViewController(destination: colors)
        colors.assignAssociatedController(controller: colorsController)
        let home = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let homeController = ColorDetailViewController(destination: home)
        home.assignAssociatedController(controller: homeController)

        let splitViewDestination = SplitViewControllerDestination<EventType, DestinationType, ContentType, TabType, InteractorType>(type: .splitView, destinationsForColumns: [.primary: colors, .secondary: home])
        let splitViewController = SplitViewController(destination: splitViewDestination, style: .doubleColumn)
        splitViewDestination.assignAssociatedController(controller: splitViewController)
        splitViewDestination.updateChildren()

        // a compact width collapses the split view
        splitViewController.traitOverrides.horizontalSizeClass = .compact
        sceneDelegate?.window?.rootViewController = splitViewController
        splitViewController.view.layoutIfNeeded()
        wait(timeout: 0.5)

        // return to the primary column, as when the user navigates back to a list
        splitViewController.show(.primary)
        wait(timeout: 1.0)

        XCTAssertTrue(splitViewController.isCollapsed, "Expected the split view to be collapsed")
        XCTAssertNotNil(colorsController.viewIfLoaded?.window, "Expected the primary column to be visible")
        XCTAssertNil(homeController.viewIfLoaded?.window, "Expected the secondary column to be hidden")

        let newDestination = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let newController = ColorDetailViewController(destination: newDestination)
        newDestination.assignAssociatedController(controller: newController)
        splitViewDestination.presentDestination(destination: newDestination, in: .secondary)

        wait(timeout: 1.0)

        // the presented controller should be visible even though the split view is collapsed
        XCTAssertNotNil(newController.viewIfLoaded?.window, "Expected the presented controller to be visible in the collapsed split view")
    }

    func test_initial_current_child_is_in_primary_column() {
        let colors = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        let detail = ColorDetailViewController.Destination(destinationType: .colorDetail)

        let splitViewDestination = SplitViewControllerDestination<EventType, DestinationType, ContentType, TabType, InteractorType>(type: .splitView, destinationsForColumns: [.primary: colors, .secondary: detail])

        XCTAssertEqual(splitViewDestination.currentChildDestination()?.id, colors.id)
    }

    func test_updateCurrentDestinationForVisibleColumn_reports_visible_destination_when_collapsed() {
        let colors = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        let colorsController = TestColorsViewController(destination: colors)
        colors.assignAssociatedController(controller: colorsController)
        let detail = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let detailController = ColorDetailViewController(destination: detail)
        detail.assignAssociatedController(controller: detailController)

        let splitViewDestination = SplitViewControllerDestination<EventType, DestinationType, ContentType, TabType, InteractorType>(type: .splitView, destinationsForColumns: [.primary: colors, .secondary: detail])
        let splitViewController = SplitViewController(destination: splitViewDestination, style: .doubleColumn)
        splitViewDestination.assignAssociatedController(controller: splitViewController)
        splitViewDestination.updateChildren()

        var reportedIDs: [UUID] = []
        splitViewDestination.groupInternalState.visibleDestinationChangedClosure = { destinationID in
            reportedIDs.append(destinationID)
        }

        // a compact width collapses the split view
        splitViewController.traitOverrides.horizontalSizeClass = .compact
        sceneDelegate?.window?.rootViewController = splitViewController
        splitViewController.view.layoutIfNeeded()
        wait(timeout: 0.5)
        splitViewController.show(.secondary)
        wait(timeout: 1.0)

        XCTAssertTrue(splitViewController.isCollapsed, "Expected the split view to be collapsed")

        splitViewDestination.updateCurrentDestinationForVisibleColumn()
        wait(timeout: 0.5)

        XCTAssertEqual(reportedIDs.last, detail.id, "Expected the secondary column's Destination to be reported as visible")
        XCTAssertEqual(splitViewDestination.currentChildDestination()?.id, detail.id)
    }

    func test_updateCurrentDestinationForVisibleColumn_uses_column_root_for_destination_pushed_in_column() {
        let colors = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        let colorsController = TestColorsViewController(destination: colors)
        colors.assignAssociatedController(controller: colorsController)

        let nav = DefaultNavigationControllerDestination<EventType, DestinationType, AppContentType, TabType, InteractorType>(destinationType: .navController)
        let navController = DefaultNavigationController(destination: nav)
        nav.assignAssociatedController(controller: navController)

        let splitViewDestination = SplitViewControllerDestination<EventType, DestinationType, ContentType, TabType, InteractorType>(type: .splitView, destinationsForColumns: [.primary: colors, .secondary: nav])
        let splitViewController = SplitViewController(destination: splitViewDestination, style: .doubleColumn)
        splitViewDestination.assignAssociatedController(controller: splitViewController)
        splitViewDestination.updateChildren()

        // a Destination pushed directly onto the column's navigation controller, so it isn't a child of the split view
        let detail = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let detailController = ColorDetailViewController(destination: detail)
        detail.assignAssociatedController(controller: detailController)
        nav.addChild(childDestination: detail, shouldAnimate: false)
        XCTAssertNil(splitViewDestination.childForIdentifier(destinationIdentifier: detail.id))

        var reportedIDs: [UUID] = []
        splitViewDestination.groupInternalState.visibleDestinationChangedClosure = { destinationID in
            reportedIDs.append(destinationID)
        }

        // a compact width collapses the split view
        splitViewController.traitOverrides.horizontalSizeClass = .compact
        sceneDelegate?.window?.rootViewController = splitViewController
        splitViewController.view.layoutIfNeeded()
        wait(timeout: 0.5)
        splitViewController.show(.secondary)
        wait(timeout: 1.0)

        XCTAssertTrue(splitViewController.isCollapsed, "Expected the split view to be collapsed")

        splitViewDestination.updateCurrentDestinationForVisibleColumn()
        wait(timeout: 0.5)

        // the pushed Destination is reported to the Flow, while the split view's current child is the column's root
        XCTAssertEqual(reportedIDs.last, detail.id, "Expected the pushed Destination to be reported as visible")
        XCTAssertEqual(splitViewDestination.currentChildDestination()?.id, nav.id, "Expected the column's root Destination to be the current child, but found \(String(describing: splitViewDestination.currentChildDestination()?.type))")
    }

    func test_updateCurrentDestinationForVisibleColumn_ignores_expanded_split_view() {
        let colors = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        let colorsController = TestColorsViewController(destination: colors)
        colors.assignAssociatedController(controller: colorsController)
        let detail = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let detailController = ColorDetailViewController(destination: detail)
        detail.assignAssociatedController(controller: detailController)

        let splitViewDestination = SplitViewControllerDestination<EventType, DestinationType, ContentType, TabType, InteractorType>(type: .splitView, destinationsForColumns: [.primary: colors, .secondary: detail])
        let splitViewController = SplitViewController(destination: splitViewDestination, style: .doubleColumn)
        splitViewDestination.assignAssociatedController(controller: splitViewController)
        splitViewDestination.updateChildren()

        var reportedIDs: [UUID] = []
        splitViewDestination.groupInternalState.visibleDestinationChangedClosure = { destinationID in
            reportedIDs.append(destinationID)
        }

        splitViewController.traitOverrides.horizontalSizeClass = .regular
        sceneDelegate?.window?.rootViewController = splitViewController
        splitViewController.view.layoutIfNeeded()
        wait(timeout: 0.5)

        XCTAssertFalse(splitViewController.isCollapsed, "Expected the split view to be expanded")

        splitViewDestination.updateCurrentDestinationForVisibleColumn()
        wait(timeout: 0.5)

        // every column is visible when the split view is expanded, so there's no single visible Destination to report
        XCTAssertTrue(reportedIDs.isEmpty)
        XCTAssertEqual(splitViewDestination.currentChildDestination()?.id, colors.id)
    }

    func test_presentation_replaces_swiftUI_container_without_navigation_stack() {
        let colors = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        let colorsController = TestColorsViewController(destination: colors)
        colors.assignAssociatedController(controller: colorsController)

        // a SwiftUI view hosted directly in the column, without a NavigationStack or ViewFlow
        let container = SwiftUIContainerDestination<ColorNavView, ColorNavView.EventType, DestinationType, ContentType, TabType, InteractorType>(destinationType: .swiftUI, destinationConfigurations: nil, navigationConfigurations: nil)
        let view = ColorNavView(destination: ColorNavView.Destination(destinationType: .colorNav), parentDestination: container)
        container.assignAssociatedController(controller: SwiftUIContainerController<ColorNavView>(adapter: SwiftUIAdapter<ColorNavView>(content: { view })))

        let splitViewDestination = SplitViewControllerDestination<EventType, DestinationType, ContentType, TabType, InteractorType>(type: .splitView, destinationsForColumns: [.primary: colors, .secondary: container])
        let splitViewController = SplitViewController(destination: splitViewDestination, style: .doubleColumn)
        splitViewDestination.assignAssociatedController(controller: splitViewController)
        splitViewDestination.updateChildren()

        let detail = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let detailController = ColorDetailViewController(destination: detail)
        detail.assignAssociatedController(controller: detailController)

        var didPresent: Bool?
        var removedIDs: [UUID] = []
        let presentation = PresentationConfiguration(destinationType: .colorDetail, presentationType: .splitView(column: SplitViewColumn(uiKit: .secondary)), assistantType: .basic) { success in
            didPresent = success
        }
        presentation.handlePresentation(destinationToPresent: detail, currentDestination: splitViewDestination, removeDestinationClosure: { removedID in
            removedIDs.append(removedID)
        })

        XCTAssertEqual(didPresent, true)
        XCTAssertTrue(splitViewController.viewController(for: .secondary) === detailController, "Expected the SwiftUI container to be replaced by the presented Destination")
        XCTAssertEqual(splitViewDestination.currentDestination(for: .secondary)?.id, detail.id)
        XCTAssertEqual(removedIDs, [container.id], "Expected the replaced SwiftUI container to be removed from the Flow")
    }
}
