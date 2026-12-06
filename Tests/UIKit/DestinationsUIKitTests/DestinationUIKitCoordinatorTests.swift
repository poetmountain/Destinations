//
//  DestinationUIKitCoordinatorTests.swift
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import XCTest
import UIKit
@testable import DestinationsUIKit
@testable import Destinations

@MainActor final class DestinationUIKitCoordinatorTests: XCTestCase, DestinationTypes {
    typealias PresentationConfiguration = DestinationPresentation<DestinationType, AppContentType, TabType>
    typealias StartDestination = NavigationControllerDestination<StartViewController, StartViewController.Events, StartViewController.DestinationType, StartViewController.ContentType, StartViewController.TabType, StartViewController.InteractorType>

    override func setUp() async throws {
        DestinationsSupport.logger.options.maximumOutputLevel = .error
    }

    override func tearDown() async throws {
        sceneDelegate?.navigationController.setViewControllers([], animated: false)
        sceneDelegate?.navigationController = UINavigationController()
        sceneDelegate?.window?.rootViewController = sceneDelegate?.createRootViewController()
    }


    // MARK: - synchronizeNavigationStack

    func test_synchronizeNavigationStack_with_matching_stack_does_nothing() {
        let (navDestination, navController, children) = buildNavigationStack(childCount: 2)
        let (coordinator, delegate, removedIDs) = buildCoordinator()

        coordinator.synchronizeNavigationStack(of: navDestination, navigationController: navController, displayedController: children[1].controller)

        XCTAssertTrue(removedIDs.values.isEmpty, "Expected no Destinations to be removed, but found \(removedIDs.values)")
        XCTAssertTrue(delegate.requestedDestinationIDs.isEmpty, "Expected no current Destination change requests, but found \(delegate.requestedDestinationIDs)")
    }

    func test_synchronizeNavigationStack_removes_popped_destination() {
        let (navDestination, navController, children) = buildNavigationStack(childCount: 2)
        let (coordinator, delegate, removedIDs) = buildCoordinator()

        // simulates a back button press or edge swipe gesture, which UIKit performs without Destinations
        navController.popViewController(animated: false)

        coordinator.synchronizeNavigationStack(of: navDestination, navigationController: navController, displayedController: children[0].controller)

        XCTAssertEqual(removedIDs.values, [children[1].destination.id])
        XCTAssertEqual(delegate.requestedDestinationIDs, [children[0].destination.id])
    }

    func test_synchronizeNavigationStack_removes_multiple_destinations_deepest_first() {
        let (navDestination, navController, children) = buildNavigationStack(childCount: 4)
        let (coordinator, delegate, removedIDs) = buildCoordinator()

        // simulates choosing an earlier screen from the back button menu
        navController.popToViewController(children[1].controller, animated: false)

        coordinator.synchronizeNavigationStack(of: navDestination, navigationController: navController, displayedController: children[1].controller)

        XCTAssertEqual(removedIDs.values, [children[3].destination.id, children[2].destination.id], "Expected the deepest Destination to be removed first")
        XCTAssertEqual(delegate.requestedDestinationIDs, [children[1].destination.id])
    }

    func test_synchronizeNavigationStack_ignores_children_without_controllers() {
        let (navDestination, navController, children) = buildNavigationStack(childCount: 1)
        let (coordinator, delegate, removedIDs) = buildCoordinator()

        // a child Destination with no associated controller can't be compared to the stack, so it shouldn't be removed
        let controllerless = ColorDetailViewController.Destination(destinationType: .colorDetail)
        navDestination.addChild(childDestination: controllerless, shouldAnimate: false)

        coordinator.synchronizeNavigationStack(of: navDestination, navigationController: navController, displayedController: children[0].controller)

        XCTAssertTrue(removedIDs.values.isEmpty, "Expected no Destinations to be removed, but found \(removedIDs.values)")
        XCTAssertTrue(delegate.requestedDestinationIDs.isEmpty)
    }

    func test_synchronizeNavigationStack_skips_delegate_for_non_destination_controller() {
        let (navDestination, navController, children) = buildNavigationStack(childCount: 1)
        let (coordinator, delegate, removedIDs) = buildCoordinator()

        // the displayed controller isn't managed by Destinations, such as a plain root controller
        let plainController = UIViewController()
        navController.setViewControllers([plainController], animated: false)

        coordinator.synchronizeNavigationStack(of: navDestination, navigationController: navController, displayedController: plainController)

        XCTAssertEqual(removedIDs.values, [children[0].destination.id])
        XCTAssertTrue(delegate.requestedDestinationIDs.isEmpty, "Expected no current Destination change requests, but found \(delegate.requestedDestinationIDs)")
    }


    // MARK: - UINavigationControllerDelegate methods

    func test_didShow_synchronizes_destination_navigation_controller() {
        let (_, navController, children) = buildNavigationStack(childCount: 2)
        let (coordinator, delegate, removedIDs) = buildCoordinator()

        navController.popViewController(animated: false)
        coordinator.navigationController(navController, didShow: children[0].controller, animated: true)

        XCTAssertEqual(removedIDs.values, [children[1].destination.id])
        XCTAssertEqual(delegate.requestedDestinationIDs, [children[0].destination.id])
    }

    func test_didShow_ignores_navigation_controller_without_destination() {
        let (_, _, children) = buildNavigationStack(childCount: 2)
        let (coordinator, delegate, removedIDs) = buildCoordinator()

        // a plain UINavigationController isn't managed by a Destination, so there's no stack to reconcile
        let plainNavController = UINavigationController(rootViewController: children[0].controller)
        coordinator.navigationController(plainNavController, didShow: children[0].controller, animated: false)

        XCTAssertTrue(removedIDs.values.isEmpty)
        XCTAssertTrue(delegate.requestedDestinationIDs.isEmpty)
    }

    func test_willShow_defers_destination_navigation_controller_to_didShow() {
        let (_, navController, children) = buildNavigationStack(childCount: 2)
        let (coordinator, delegate, removedIDs) = buildCoordinator()

        navController.popViewController(animated: false)
        coordinator.navigationController(navController, willShow: children[0].controller, animated: false)

        XCTAssertTrue(removedIDs.values.isEmpty, "Expected Destination-managed navigation controllers to be reconciled in didShow, but found removals \(removedIDs.values)")
        XCTAssertTrue(delegate.requestedDestinationIDs.isEmpty)
    }

    func test_init_assigns_navigation_controller_delegate() {
        let (_, navController, _) = buildNavigationStack(childCount: 0)
        let coordinator = DestinationUIKitCoordinator(baseController: navController)

        XCTAssertTrue(navController.delegate === coordinator)
    }


    // MARK: - Integration

    func test_system_pop_removes_destination_from_flow() {
        guard let sceneDelegate else {
            XCTFail("No scene delegate present")
            return
        }

        let startPath: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .start, presentationType: .replaceCurrent, assistantType: .basic),
            PresentationConfiguration(destinationType: .colorsList, presentationType: .navigationStack(type: .present), assistantType: .basic)
        ]
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)

        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            .start: StartProvider(),
            .colorsList: TestColorsListProvider(),
            .colorDetail: ColorDetailProvider(),
            .navController: NavigationControllerProvider(),
            .home: HomeProvider()
        ]

        let baseController = try? XCTUnwrap(sceneDelegate.rootController as? any ControllerDestinationInterfacing, "couldn't find base controller")

        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .swiftUI, .tabBar(tabs: []), .sheet, .colorNav])
        if let root = baseController {
            appFlow.assignBaseController(root)
        }
        appFlow.start()

        guard let navDestination = appFlow.rootDestination as? any NavigatingControllerDestinationable<DestinationType, AppContentType, TabType>, let navController = navDestination.currentController() else {
            XCTFail("Could not find Navigation Controller destination")
            return
        }

        let home = appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .home, presentationType: .navigationStack(type: .present), assistantType: .basic))
        wait(timeout: 0.3)

        XCTAssertEqual(navDestination.navigator()?.navigationPath.count, 2)
        XCTAssertEqual(appFlow.currentDestination?.type, .home)

        // simulates the system back button, which UIKit performs without Destinations
        navController.popViewController(animated: false)
        wait(timeout: 0.5)

        XCTAssertEqual(navDestination.childDestinations().count, 1)
        XCTAssertEqual(navDestination.navigator()?.navigationPath.count, 1)
        XCTAssertFalse(appFlow.activeDestinations.contains(where: { $0.id == home?.id }), "Expected the popped Destination to be removed from the Flow, found \(appFlow.activeDestinations.map { $0.type })")
        XCTAssertEqual(appFlow.currentDestination?.type, .colorsList)
    }


    // MARK: - Helpers

    /// Builds a navigation controller Destination with the specified number of child Destinations pushed onto its stack without animation.
    private func buildNavigationStack(childCount: Int) -> (StartDestination, StartViewController, [(destination: ColorDetailViewController.Destination, controller: ColorDetailViewController)]) {
        let navDestination = StartDestination(destinationType: .start)
        let navController = StartViewController(destination: navDestination)
        navDestination.assignAssociatedController(controller: navController)

        var children: [(destination: ColorDetailViewController.Destination, controller: ColorDetailViewController)] = []
        for _ in 0..<childCount {
            let child = ColorDetailViewController.Destination(destinationType: .colorDetail)
            let childController = ColorDetailViewController(destination: child)
            child.assignAssociatedController(controller: childController)
            navDestination.addChild(childDestination: child, shouldAnimate: false)
            children.append((child, childController))
        }

        return (navDestination, navController, children)
    }

    /// Builds a coordinator whose removal closure and delegate record the requests made of them.
    private func buildCoordinator() -> (DestinationUIKitCoordinator, RecordingCoordinatorDelegate, RecordedIDs) {
        let coordinator = DestinationUIKitCoordinator()
        let delegate = RecordingCoordinatorDelegate()
        let removedIDs = RecordedIDs()

        coordinator.delegate = delegate
        coordinator.removeDestinationClosure = { removedIDs.values.append($0) }

        return (coordinator, delegate, removedIDs)
    }

    // MARK: - replaceCurrent

    func test_replaceCurrent_removes_replaced_controller_and_its_view() {
        // a parent which isn't a navigation controller, containing the current Destination's controller
        let parentDestination = TestColorsViewController.Destination(destinationType: .colorsList, destinationConfigurations: nil, navigationConfigurations: nil)
        let parent = TestColorsViewController(destination: parentDestination)
        parentDestination.assignAssociatedController(controller: parent)

        let current = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let currentController = ColorDetailViewController(destination: current)
        current.assignAssociatedController(controller: currentController)
        parent.addChild(currentController)
        parent.view.addSubview(currentController.view)
        currentController.didMove(toParent: parent)

        let replacement = ColorDetailViewController.Destination(destinationType: .colorDetail)
        let replacementController = ColorDetailViewController(destination: replacement)
        replacement.assignAssociatedController(controller: replacementController)

        var removedIDs: [UUID] = []
        let presentation = PresentationConfiguration(destinationType: .colorDetail, presentationType: .replaceCurrent, assistantType: .basic)
        presentation.handlePresentation(destinationToPresent: replacement, rootController: parent, currentDestination: current, removeDestinationClosure: { removedIDs.append($0) })

        XCTAssertNil(currentController.parent, "Expected the replaced controller to be removed from its parent")
        XCTAssertNil(currentController.view.superview, "Expected the replaced controller's view to be removed from the parent's view")
        XCTAssertTrue(replacementController.parent === parent)
        XCTAssertTrue(replacementController.view.superview === parent.view)
        XCTAssertEqual(parent.children.count, 1)
        XCTAssertEqual(removedIDs, [current.id])
    }
}


/// Records the Destination identifiers passed to a closure.
@MainActor private final class RecordedIDs {
    var values: [UUID] = []
}

/// Records the current Destination change requests made by a coordinator.
@MainActor private final class RecordingCoordinatorDelegate: DestinationInterfaceCoordinatorDelegate {
    var requestedDestinationIDs: [UUID] = []

    func didRequestCurrentDestinationChange(newDestinationID: UUID) {
        requestedDestinationIDs.append(newDestinationID)
    }
}
