//
//  SheetPresentationTests.swift
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import XCTest
import UIKit
@testable import DestinationsUIKit
@testable import Destinations

@MainActor final class SheetPresentationTests: XCTestCase, DestinationTypes {
    typealias PresentationConfiguration = DestinationPresentation<DestinationType, AppContentType, TabType>

    override func setUp() async throws {
        DestinationsSupport.logger.options.maximumOutputLevel = .error
    }

    override func tearDown() async throws {
        sceneDelegate?.rootController?.presentedViewController?.dismiss(animated: false)
        sceneDelegate?.navigationController.setViewControllers([], animated: false)
        sceneDelegate?.navigationController = UINavigationController()
        sceneDelegate?.window?.rootViewController = sceneDelegate?.createRootViewController()
    }

    // MARK: - Dismissal

    func test_swipe_dismissed_sheet_is_removed_from_flow() throws {
        let (appFlow, _, _) = try buildFlow()

        let sheetDestination = try presentSheet(in: appFlow)
        let sheetController = try XCTUnwrap(sheetDestination.currentController())
        let presentationController = try XCTUnwrap(sheetController.presentationController)
        let coordinator = try XCTUnwrap(appFlow.uiCoordinator)
        XCTAssertTrue(presentationController.delegate === coordinator, "Expected the coordinator to track the sheet's dismissal")

        // simulates the user swiping the sheet away, which UIKit reports to the presentation controller's delegate as the dismissal begins
        sheetController.dismiss(animated: true)
        coordinator.presentationControllerWillDismiss(presentationController)
        wait(timeout: 1.0)

        XCTAssertNil(sheetController.presentingViewController, "Expected the sheet to be dismissed")
        XCTAssertFalse(appFlow.activeDestinations.contains(where: { $0.id == sheetDestination.id }), "Expected the sheet's Destination to be removed from the Flow, found \(appFlow.activeDestinations.map { $0.type })")
        XCTAssertEqual(appFlow.currentDestination?.type, .colorsList)
    }

    func test_dismissSheet_from_sheet_root_controller() throws {
        let (appFlow, navDestination, navController) = try buildFlow()
        let stackCount = navController.viewControllers.count
        let childCount = navDestination.childDestinations().count

        let sheetDestination = try presentSheet(in: appFlow)
        let sheetController = try XCTUnwrap(sheetDestination.currentController())

        sheetDestination.dismissSheet()
        wait(timeout: 1.0)

        XCTAssertNil(sheetController.presentingViewController, "Expected the sheet to be dismissed")
        XCTAssertFalse(appFlow.activeDestinations.contains(where: { $0.id == sheetDestination.id }), "Expected the sheet's Destination to be removed from the Flow")
        XCTAssertEqual(appFlow.currentDestination?.type, .colorsList)

        // a sheet whose content isn't a navigation controller shouldn't affect the navigation stack that presented it
        XCTAssertEqual(navController.viewControllers.count, stackCount, "Expected the presenting navigation stack to be unchanged")
        XCTAssertEqual(navDestination.childDestinations().count, childCount)
    }

    func test_dismissSheet_from_controller_nested_in_sheet() throws {
        let (appFlow, _, _) = try buildFlow()

        let sheetDestination = try presentSheet(in: appFlow)
        let sheetController = try XCTUnwrap(sheetDestination.currentController())

        // add a child controller inside the sheet
        let nested = try XCTUnwrap(appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .home, presentationType: .addToCurrent, assistantType: .basic)))
        wait(timeout: 0.3)
        XCTAssertTrue(nested.currentController()?.parent === sheetController, "Expected the nested controller to be a child of the sheet's controller")

        nested.dismissSheet()
        wait(timeout: 1.0)

        XCTAssertNil(sheetController.presentingViewController, "Expected the sheet to be dismissed from a controller nested in it")
        XCTAssertFalse(appFlow.activeDestinations.contains(where: { $0.id == sheetDestination.id }), "Expected the sheet's Destination to be removed from the Flow")
        XCTAssertEqual(appFlow.currentDestination?.type, .colorsList)
    }

    func test_dismissSheet_does_nothing_outside_of_a_sheet() throws {
        let (appFlow, navDestination, _) = try buildFlow()
        let current = try XCTUnwrap(appFlow.currentDestination as? any ControllerDestinationable<DestinationType, AppContentType, TabType>)
        let activeCount = appFlow.activeDestinations.count

        current.dismissSheet()
        wait(timeout: 0.5)

        XCTAssertEqual(appFlow.currentDestination?.id, current.id)
        XCTAssertEqual(appFlow.activeDestinations.count, activeCount)
        XCTAssertEqual(navDestination.childDestinations().count, 1)
    }

    // MARK: - Popovers

    func test_popover_without_anchor_is_centered_over_presenting_view() throws {
        let (appFlow, _, navController) = try buildFlow()
        let presentingView = try XCTUnwrap(navController.topViewController?.viewIfLoaded)

        let options = SheetPresentationOptions(uiKit: ControllerSheetPresentationOptions(presentationStyle: .popover))
        let popoverDestination = try presentSheet(in: appFlow, options: options)
        let popoverController = try XCTUnwrap(popoverDestination.currentController()?.popoverPresentationController)

        XCTAssertTrue(popoverController.sourceView === presentingView, "Expected the popover to be anchored to the presenting controller's view")
        XCTAssertEqual(popoverController.sourceRect.origin, CGPoint(x: presentingView.bounds.midX, y: presentingView.bounds.midY))
        XCTAssertEqual(popoverController.permittedArrowDirections, [])
        XCTAssertTrue((popoverController as UIPresentationController).delegate === appFlow.uiCoordinator, "Expected the coordinator to track the popover's dismissal")
    }

    func test_popoverConfigurationClosure_configures_popover() throws {
        let (appFlow, _, navController) = try buildFlow()
        let presenting = try XCTUnwrap(navController.topViewController)
        let anchorView = UIView(frame: CGRect(x: 10, y: 10, width: 44, height: 44))
        presenting.view.addSubview(anchorView)

        var closurePresentingController: UIViewController?
        var didCallSheetConfiguration = false
        let options = SheetPresentationOptions(uiKit: ControllerSheetPresentationOptions(presentationStyle: .popover, configurationClosure: { _ in
            didCallSheetConfiguration = true
        }, popoverConfigurationClosure: { popover, presentingController in
            closurePresentingController = presentingController
            popover.sourceView = anchorView
            popover.backgroundColor = .systemPink
        }))
        let popoverDestination = try presentSheet(in: appFlow, options: options)
        let popoverController = try XCTUnwrap(popoverDestination.currentController()?.popoverPresentationController)

        XCTAssertTrue(closurePresentingController === presenting, "Expected the closure to receive the presenting controller")
        XCTAssertTrue(popoverController.sourceView === anchorView, "Expected the anchor set in the closure to be kept")
        XCTAssertEqual(popoverController.backgroundColor, .systemPink, "Expected the background color set in the closure to be kept")
        XCTAssertFalse(didCallSheetConfiguration, "Expected the sheet configuration closure not to be called for a popover")
    }

    // MARK: - fitsContent detent

    func test_fitsContent_detent_resizes_sheet_to_content_height() throws {
        let (appFlow, _, _) = try buildFlow()

        let options = SheetPresentationOptions(uiKit: ControllerSheetPresentationOptions(configurationClosure: { sheet in
            sheet.detents = [.fitsContent(in: sheet), .large()]
        }))
        let sheetDestination = try presentSheet(in: appFlow, options: options)
        let sheetController = try XCTUnwrap(sheetDestination.currentController())
        let sheet = try XCTUnwrap(sheetController.sheetPresentationController)
        XCTAssertEqual(sheet.detents.first?.identifier, .fitsContent)

        let expectedHeight: CGFloat = 300
        
        sheetController.preferredContentSize = CGSize(width: 0, height: expectedHeight)
        sheetDestination.invalidateFitsContentDetent()
        wait(timeout: 1.0)
        XCTAssertEqual(contentHeight(of: sheetController), expectedHeight, accuracy: 1, "Expected the sheet to fit its content's height")

        let expectedResizedHeight: CGFloat = 400
        
        sheetController.preferredContentSize = CGSize(width: 0, height: expectedResizedHeight)
        sheetDestination.invalidateFitsContentDetent()
        wait(timeout: 1.0)
        XCTAssertEqual(contentHeight(of: sheetController), expectedResizedHeight, accuracy: 1, "Expected the sheet to resize after its content's height changed")
    }

    // MARK: - Helpers

    /// Builds a Flow with a navigation controller whose top controller is a colors list, which presents the sheets in these tests.
    private func buildFlow() throws -> (ControllerFlow<DestinationType, TabType, AppContentType>, any NavigatingControllerDestinationable<DestinationType, AppContentType, TabType>, UINavigationController) {
        let sceneDelegate = try XCTUnwrap(sceneDelegate, "No scene delegate present")

        let startPath: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .start, presentationType: .replaceCurrent, assistantType: .basic),
            PresentationConfiguration(destinationType: .colorsList, presentationType: .navigationStack(type: .present), assistantType: .basic)
        ]
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)

        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            .start: StartProvider(),
            .colorsList: TestColorsListProvider(),
            .colorDetail: ColorDetailProvider(),
            .home: HomeProvider()
        ]

        let appFlow = ControllerFlow(destinationProviders: providers, startingDestination: startingDestination, routesToIgnore: [.colorDetailSwiftUI, .swiftUI, .tabBar(tabs: []), .sheet, .colorNav, .navController, .splitView])
        if let root = sceneDelegate.rootController as? any ControllerDestinationInterfacing {
            appFlow.assignBaseController(root)
        }
        appFlow.start()
        wait(timeout: 0.5)

        let navDestination = try XCTUnwrap(appFlow.rootDestination as? any NavigatingControllerDestinationable<DestinationType, AppContentType, TabType>, "Could not find Navigation Controller destination")
        let navController = try XCTUnwrap(navDestination.currentController())
        XCTAssertEqual(appFlow.currentDestination?.type, .colorsList)

        return (appFlow, navDestination, navController)
    }

    /// Presents a color detail Destination in a sheet from the current Destination, returning the presented Destination.
    private func presentSheet(in appFlow: ControllerFlow<DestinationType, TabType, AppContentType>, options: SheetPresentationOptions? = nil) throws -> any ControllerDestinationable<DestinationType, AppContentType, TabType> {
        // the presenting Destination is the sheet's parent, as when a sheet is presented from a Destination's interface action
        let presentingID = try XCTUnwrap(appFlow.currentDestination?.id)
        let configuration = PresentationConfiguration(destinationType: .colorDetail, presentationType: .sheet(type: .present, options: options), contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic, parentDestinationID: presentingID)
        let sheetDestination = try XCTUnwrap(appFlow.presentDestination(configuration: configuration))
        wait(timeout: 1.0)

        XCTAssertNotNil(sheetDestination.currentController()?.presentingViewController, "Expected the Destination to be presented")
        XCTAssertEqual(appFlow.currentDestination?.id, sheetDestination.id)

        return sheetDestination
    }

    /// Returns the height of a sheet's content within its safe area.
    private func contentHeight(of controller: UIViewController) -> CGFloat {
        guard let view = controller.viewIfLoaded else { return 0 }
        return view.bounds.height - view.safeAreaInsets.top - view.safeAreaInsets.bottom
    }
}
