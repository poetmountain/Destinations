//
//  ViewFlowableTests.swift
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import XCTest
@testable import DestinationsSwiftUI
import Destinations

@MainActor final class ViewFlowableTests: XCTestCase, DestinationTypes {

    override func setUp() async throws {
        DestinationsSupport.logger.options.maximumOutputLevel = .error
    }

    func test_findNavigatorInViewHierarchy() {
        
        let startingType: RouteDestinationType = .colorsList
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()
        
        let path: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .purple, name: "purple")), assistantType: .basic),
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .orange, name: "orange")), assistantType: .basic)
        ]
        
        appFlow.presentDestinationPath(path: path)
        
        if let lastDestination = appFlow.activeDestinations.last as? any ViewDestinationable {
            let navigator = appFlow.findNavigatorInViewHierarchy(searchDestination: lastDestination)
    
            XCTAssertNotNil(navigator, "Could not find navigator")
        } else {
            XCTFail("No last destination found")
        }
    }
    
    func test_findTabBarInViewHierarchy() {
        
        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType = .tabBar(tabs: startingTabs)
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination, startingTabs: startingTabs)
        appFlow.start()
        
        let path: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .tabBar(tab: .palettes), contentType: .color(model: ColorViewModel(color: .purple, name: "purple")), assistantType: .basic),
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .orange, name: "orange")), assistantType: .basic)
        ]
        
        appFlow.presentDestinationPath(path: path)
        
        if let lastDestination = appFlow.activeDestinations.last as? any ViewDestinationable {
            let tabBar = appFlow.findTabBarInViewHierarchy(searchDestination: lastDestination)
    
            XCTAssertNotNil(tabBar, "Could not find tab bar")
        } else {
            XCTFail("No last destination found, \(appFlow.activeDestinations.map { $0.type })")
        }
    }
    
    func test_moveBackInNavigationStack() {
        
        let startingType: RouteDestinationType = .colorsList
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()

        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), assistantType: .custom(ChooseColorFromListActionAssistant())))
                
        XCTAssertEqual(appFlow.currentDestination?.type, .colorDetail)
        
        if let lastDestination = appFlow.activeDestinations.last as? any ViewDestinationable {
            print("moving back in stack from \(lastDestination.type)")
            lastDestination.moveBackInNavigationStack()
        } else {
            XCTFail("No last destination found, \(appFlow.activeDestinations.map { $0.type })")
        }
                
        if let currentDestination = appFlow.currentDestination as? any ViewDestinationable<DestinationType, ContentType, TabType> {
            XCTAssertEqual(currentDestination.type, .colorsList, "Expected to go back in navigation stack and colors list would be the current Destination, but found \(currentDestination.type)")
            
            if let navigator = appFlow.findNavigatorInViewHierarchy(searchDestination: currentDestination) {
                XCTAssertEqual(navigator.navigationPath.count, 0)
            } else {
                XCTFail("No navigator found")
            }
            
        } else {
            XCTFail("Expected to find a current Destination the app flow")

        }
    }
    
    func test_navigationStack_type_goBack() {
        
        let startingType: RouteDestinationType = .colorsList
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()

        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), assistantType: .custom(ChooseColorFromListActionAssistant())))
                
        XCTAssertEqual(appFlow.currentDestination?.type, .colorDetail)
        
        if let lastDestination = appFlow.activeDestinations.last as? ColorDetailView.Destination {
            print("moving back in stack from \(lastDestination.type)")
            try? lastDestination.performAction(for: .goBack)
            
        } else {
            XCTFail("No last destination found, \(appFlow.activeDestinations.map { $0.type })")
        }
                
        if let currentDestination = appFlow.currentDestination as? any ViewDestinationable<DestinationType, ContentType, TabType> {
            XCTAssertEqual(currentDestination.type, .colorsList, "Expected to go back in navigation stack and colors list would be the current Destination, but found \(currentDestination.type)")
            
            if let navigator = appFlow.findNavigatorInViewHierarchy(searchDestination: currentDestination) {
                XCTAssertEqual(navigator.navigationPath.count, 0)
            } else {
                XCTFail("No navigator found")
            }
            
        } else {
            XCTFail("Expected to find a current Destination the app flow")

        }
    }
    
    func test_performAction_sync_with_presentation_event_presents_without_throwing() throws {
        let startingDestination = PresentationConfiguration(destinationType: .colorsList, presentationType: .replaceCurrent, assistantType: .basic)

        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()

        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), assistantType: .custom(ChooseColorFromListActionAssistant())))

        guard let lastDestination = appFlow.activeDestinations.last as? ColorDetailView.Destination else {
            XCTFail("No last destination found, \(appFlow.activeDestinations.map { $0.type })")
            return
        }

        XCTAssertNoThrow(try lastDestination.performAction(for: .goBack))

        XCTAssertEqual(appFlow.currentDestination?.type, .colorsList, "Expected the goBack presentation to run")
    }

    func test_performAction_async_with_presentation_event_presents_and_returns_presentationResultNotSupported() async throws {
        let startingDestination = PresentationConfiguration(destinationType: .colorsList, presentationType: .replaceCurrent, assistantType: .basic)

        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()

        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), assistantType: .custom(ChooseColorFromListActionAssistant())))

        guard let lastDestination = appFlow.activeDestinations.last as? ColorDetailView.Destination else {
            XCTFail("No last destination found, \(appFlow.activeDestinations.map { $0.type })")
            return
        }

        let result = await lastDestination.performAction(for: .goBack)

        switch result {
            case .success(let content):
                XCTFail("Expected presentationResultNotSupported failure for a presentation event, got success: \(content)")
            case .failure(let error):
                if case DestinationsError.presentationResultNotSupported(message: let message) = error {
                    XCTAssertTrue(message.contains(ColorDetailView.Destination.EventType.goBack.rawValue), "Expected the error message to name the event, got: \(message)")
                } else {
                    XCTFail("Expected presentationResultNotSupported failure, got \(error)")
                }
        }

        XCTAssertEqual(appFlow.currentDestination?.type, .colorsList, "Expected the goBack presentation to still run when called through the async performAction")

        if let currentDestination = appFlow.currentDestination as? any ViewDestinationable<DestinationType, ContentType, TabType>, let navigator = appFlow.findNavigatorInViewHierarchy(searchDestination: currentDestination) {
            XCTAssertEqual(navigator.navigationPath.count, 0)
        } else {
            XCTFail("Expected to find the colors list navigator")
        }
    }

    func test_performAction_async_with_navigation_present_event_presents_and_returns_presentationResultNotSupported() async throws {
        let startingDestination = PresentationConfiguration(destinationType: .colorsList, presentationType: .replaceCurrent, assistantType: .basic)

        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()

        guard let colorsListDestination = appFlow.currentDestination as? ColorsListView.Destination else {
            XCTFail("Expected the colors list to be the current Destination, got \(String(describing: appFlow.currentDestination?.type))")
            return
        }

        let result = await colorsListDestination.performAction(for: .color(model: nil), content: .color(model: ColorViewModel(color: .purple, name: "purple")))

        if case .failure(let error) = result, case DestinationsError.presentationResultNotSupported = error {
            // expected
        } else {
            XCTFail("Expected presentationResultNotSupported failure, got \(result)")
        }

        XCTAssertEqual(appFlow.currentDestination?.type, .colorDetail, "Expected the color detail presentation to still run when called through the async performAction")
    }

    func test_moveToNearest() {
        
        let startingType: RouteDestinationType = .colorsList
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()

        let path: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .home, presentationType: .navigationStack(type: .present), assistantType: .basic),
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .purple, name: "purple")), assistantType: .basic),
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .yellow, name: "yellow")), assistantType: .basic)
        ]
        
        appFlow.presentDestinationPath(path: path)
                
        XCTAssertEqual(appFlow.currentDestination?.type, .colorDetail)
        
        if let lastDestination = appFlow.activeDestinations.last as? ColorDetailView.Destination {
            try? lastDestination.performAction(for: .moveToNearest)
            
        } else {
            XCTFail("No last destination found, \(appFlow.activeDestinations.map { $0.type })")
        }
                                
        if let currentDestination = appFlow.currentDestination as? any ViewDestinationable<DestinationType, ContentType, TabType> {
            XCTAssertEqual(currentDestination.type, .colorsList, "Expected to go to root of navigation stack, but found \(currentDestination.type)")
            
            if let navigator = appFlow.findNavigatorInViewHierarchy(searchDestination: currentDestination) {
                XCTAssertEqual(navigator.navigationPath.count, 0)
            } else {
                XCTFail("No navigator found")
            }
            
        } else {
            XCTFail("Expected to find a current Destination the app flow")

        }
    }
    
    func test_moveBackInNavigationStack_with_tabBar() {
        
        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType = .tabBar(tabs: startingTabs)
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination, startingTabs: startingTabs)
        appFlow.start()

        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .tabBar(tab: .palettes), assistantType: .custom(ChooseColorFromListActionAssistant())))
                
        XCTAssertEqual(appFlow.currentDestination?.type, .colorDetail)
        
        if let lastDestination = appFlow.activeDestinations.last as? any ViewDestinationable {
            print("moving back in stack from \(lastDestination.type)")
            lastDestination.moveBackInNavigationStack()
        } else {
            XCTFail("No last destination found, \(appFlow.activeDestinations.map { $0.type })")
        }
                
        if let currentDestination = appFlow.currentDestination as? any ViewDestinationable<DestinationType, ContentType, TabType> {
            XCTAssertEqual(currentDestination.type, .colorsList, "Expected to go back in navigation stack and colors list would be the current Destination, but found \(currentDestination.type)")
            
            if let navigator = appFlow.findNavigatorInViewHierarchy(searchDestination: currentDestination) {
                XCTAssertEqual(navigator.navigationPath.count, 0)
            } else {
                XCTFail("No navigator found")
            }
            
        } else {
            XCTFail("Expected to find a current Destination the app flow")

        }
    }
    
    func test_replaceCurrent_for_root_destination() {
        let startingDestination = PresentationConfiguration(destinationType: .home, presentationType: .replaceCurrent, assistantType: .basic)
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()
                
        let newDestination = PresentationConfiguration(destinationType: .colorDetail, presentationType: .replaceCurrent, assistantType: .basic)
        appFlow.presentDestination(configuration: newDestination)
        
        if let currentDestination = appFlow.currentDestination {
            XCTAssertEqual(currentDestination.type, .colorDetail)
            XCTAssertEqual(appFlow.rootDestination?.type, .colorDetail)
            XCTAssertEqual(appFlow.activeDestinations.count, 1)
        } else {
            XCTFail("Expected destination to be .colorDetail, got \(type(of: appFlow.currentDestination))")
        }
    }
    
    func test_replaceRoot() {
        
        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType = .tabBar(tabs: startingTabs)
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination, startingTabs: startingTabs)
        appFlow.start()
        
        let path: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .tabBar(tab: .palettes), contentType: .color(model: ColorViewModel(color: .purple, name: "purple")), assistantType: .basic),
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .orange, name: "orange")), assistantType: .basic)
        ]
        appFlow.presentDestinationPath(path: path)
        
        let newDestination = PresentationConfiguration(destinationType: .colorDetail, presentationType: .replaceRoot, assistantType: .basic)
        appFlow.presentDestination(configuration: newDestination)
        
        if let currentDestination = appFlow.currentDestination {
            XCTAssertEqual(currentDestination.type, .colorDetail)
            XCTAssertEqual(appFlow.rootDestination?.type, .colorDetail)
            XCTAssertEqual(appFlow.activeDestinations.count, 1)
        } else {
            XCTFail("Expected destination to be .colorDetail, got \(type(of: appFlow.currentDestination))")
        }
    }
    
    func test_add_to_navigation_stack_with_destination_path() {
        
        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType =  .tabBar(tabs: startingTabs)
 
        let startPath: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic),
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .tabBar(tab: .palettes),  assistantType: .basic)
        ]
        
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)

        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination, startingTabs: startingTabs)
        appFlow.start()
                
        let path: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .tabBar(tab: .palettes), contentType: .color(model: ColorViewModel(color: .purple, name: "purple")), assistantType: .basic),
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .magenta, name: "magenta")), assistantType: .basic),
            PresentationConfiguration(destinationType: .home, presentationType: .navigationStack(type: .present),  assistantType: .basic)
        ]
        
        let newDestination = PresentationConfiguration(presentationType: .destinationPath(path: path), assistantType: .basic)
        appFlow.presentDestination(configuration: newDestination)
        
        if let currentDestination = appFlow.currentDestination as? any ViewDestinationable<DestinationType, ContentType, TabType> {
            XCTAssertEqual(currentDestination.type, .home)
            XCTAssertEqual(appFlow.activeDestinations.count, 7)
        } else {
            XCTFail("Expected destination to be .home, got \(type(of: appFlow.currentDestination))")
        }
    }
    
    func test_replaceRoot_with_destination_path() {
        
        let startingDestination = PresentationConfiguration(destinationType: .colorDetail, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()
                
        let path: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .colorsList, presentationType: .replaceRoot, assistantType: .basic),
            PresentationConfiguration(destinationType: .home, presentationType: .navigationStack(type: .present),  assistantType: .basic)
        ]
        
        let newDestination = PresentationConfiguration(presentationType: .destinationPath(path: path), assistantType: .basic)
        appFlow.presentDestination(configuration: newDestination)
        
        if let currentDestination = appFlow.currentDestination {
            XCTAssertEqual(currentDestination.type, .home)
            XCTAssertEqual(appFlow.rootDestination?.type, .colorsList)
            XCTAssertEqual(appFlow.activeDestinations.count, 2)
        } else {
            XCTFail("Expected destination to be .home, got \(type(of: appFlow.currentDestination))")
        }
    }
    
    func test_replaceRoot_with_destination_path_and_tabbar() {
        
        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType =  .tabBar(tabs: startingTabs)
 
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceRoot, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination, startingTabs: startingTabs)
        appFlow.start()
                
        let path: [PresentationConfiguration] = [
            startingDestination,
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .tabBar(tab: .palettes), contentType: .color(model: ColorViewModel(color: .purple, name: "purple")), assistantType: .basic),
            PresentationConfiguration(destinationType: .home, presentationType: .navigationStack(type: .present),  assistantType: .basic)
        ]
        
        let newDestination = PresentationConfiguration(presentationType: .destinationPath(path: path), assistantType: .basic)
        appFlow.presentDestination(configuration: newDestination)
        
        if let currentDestination = appFlow.currentDestination {
            XCTAssertEqual(currentDestination.type, .home)
            XCTAssertEqual(appFlow.rootDestination?.type, .tabBar(tabs: startingTabs))
            XCTAssertEqual(appFlow.activeDestinations.count, 5, "Expected 6 active destinations, got \(appFlow.activeDestinations.map { $0.type })")
        } else {
            XCTFail("Expected destination to be .home, got \(type(of: appFlow.currentDestination))")
        }
    }
    
    // MARK: - NavigationStack-initiated removals
    
    /// Builds a flow with a colors list `NavigationStack` and the supplied number of color detail Destinations pushed onto it.
    private func buildNavigationStackFlow(detailCount: Int) -> (flow: ViewFlow<DestinationType, AppTabType, ContentType>, navDestination: any NavigatingViewDestinationable<DestinationType, ContentType, TabType>, navigator: any DestinationPathNavigating)? {
        let startingDestination = PresentationConfiguration(destinationType: .colorsList, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()
        
        let path: [PresentationConfiguration] = (0..<detailCount).map { _ in
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .purple, name: "purple")), assistantType: .basic)
        }
        appFlow.presentDestinationPath(path: path)
        
        guard let navDestination = appFlow.rootDestination as? any NavigatingViewDestinationable<DestinationType, ContentType, TabType>, let navigator = navDestination.navigator() else { return nil }
        
        return (appFlow, navDestination, navigator)
    }
    
    func test_navigationStack_removal_of_top_destination() throws {
        let (appFlow, navDestination, navigator) = try XCTUnwrap(buildNavigationStackFlow(detailCount: 2))
        let remainingID = navigator.navigationPath[0]
        let removedID = navigator.navigationPath[1]
        
        // simulates the NavigationStack writing to its path binding, such as from the edge swipe gesture
        navigator.navigationPath.removeLast()
        
        XCTAssertEqual(appFlow.currentDestination?.id, remainingID)
        XCTAssertFalse(appFlow.activeDestinations.contains(where: { $0.id == removedID }), "Expected removed Destination to be removed from the Flow")
        XCTAssertEqual(navDestination.childDestinations().map { $0.id }, [remainingID])
        XCTAssertEqual(navigator.navigationPath, [remainingID])
        XCTAssertFalse(try XCTUnwrap(appFlow.currentDestination).isSystemNavigating())
    }
    
    func test_navigationStack_removal_of_multiple_destinations() throws {
        let (appFlow, navDestination, navigator) = try XCTUnwrap(buildNavigationStackFlow(detailCount: 3))
        let remainingID = navigator.navigationPath[0]
        let removedIDs = Array(navigator.navigationPath.dropFirst())
        
        // simulates choosing an earlier Destination from the back button menu
        navigator.navigationPath = [remainingID]
        
        XCTAssertEqual(appFlow.currentDestination?.id, remainingID)
        XCTAssertFalse(appFlow.activeDestinations.contains(where: { removedIDs.contains($0.id) }), "Expected all removed Destinations to be removed from the Flow, found \(appFlow.activeDestinations.map { $0.type })")
        XCTAssertEqual(navDestination.childDestinations().map { $0.id }, [remainingID])
    }
    
    func test_navigationStack_removal_to_root() throws {
        let (appFlow, navDestination, navigator) = try XCTUnwrap(buildNavigationStackFlow(detailCount: 2))
        
        navigator.navigationPath = []
        
        XCTAssertEqual(appFlow.currentDestination?.id, navDestination.id)
        XCTAssertEqual(appFlow.activeDestinations.map { $0.id }, [navDestination.id])
        XCTAssertEqual(navDestination.childDestinations().count, 0)
    }
    
    func test_navigationStack_removal_does_not_retain_navigator_or_destinations() async throws {
        weak var weakFlow: ViewFlow<DestinationType, AppTabType, ContentType>?
        weak var weakNavigator: (any DestinationPathNavigating)?
        weak var weakNavDestination: (any NavigatingViewDestinationable<DestinationType, ContentType, TabType>)?
        weak var weakRemovedDestination: (any Destinationable<DestinationType, ContentType, TabType>)?
        weak var weakRemainingDestination: (any Destinationable<DestinationType, ContentType, TabType>)?
        
        try autoreleasepool {
            let (appFlow, navDestination, navigator) = try XCTUnwrap(buildNavigationStackFlow(detailCount: 2))
            weakFlow = appFlow
            weakNavigator = navigator
            weakNavDestination = navDestination
            weakRemainingDestination = navDestination.childForIdentifier(destinationIdentifier: navigator.navigationPath[0])
            weakRemovedDestination = navDestination.childForIdentifier(destinationIdentifier: navigator.navigationPath[1])
            
            // run the NavigationStack removal closure so its captures are exercised
            navigator.navigationPath.removeLast()
            
            XCTAssertNotNil(weakRemainingDestination)
            XCTAssertEqual(navigator.navigationPath.count, 1)
            
            // Destinations and their Views retain each other until the Flow removes them, so tear down the stack the way an app would
            appFlow.removeDestination(destinationID: navDestination.id)
        }
        
        XCTAssertNil(weakFlow, "Expected the Flow to be deallocated")
        // the colors list's async interactor request holds its Destination until the request's Task finishes
        for _ in 0..<20 where weakNavDestination != nil {
            try await Task.sleep(for: .milliseconds(50))
        }
        
        XCTAssertNil(weakNavigator, "Expected the navigator to be deallocated")
        XCTAssertNil(weakNavDestination, "Expected the NavigationStack Destination to be deallocated")
        XCTAssertNil(weakRemovedDestination, "Expected the removed Destination to be deallocated")
        XCTAssertNil(weakRemainingDestination, "Expected the remaining Destination to be deallocated")
    }
}
