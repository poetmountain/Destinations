//
//  FlowableTests.swift
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import XCTest
import SwiftUI

@testable import DestinationsSwiftUI
@testable import Destinations

@MainActor final class FlowableTests: XCTestCase, DestinationTypes {

    override func setUp() async throws {
        DestinationsSupport.logger.options.maximumOutputLevel = .error
        continueAfterFailure = false

    }
  

    func test_presenting_destination() {

        let startingType: RouteDestinationType = .colorsList
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()
        
        if let currentDestination = appFlow.currentDestination as? any NavigatingViewDestinationable & DestinationTypeable {
            XCTAssert(currentDestination.type == .colorsList)
        } else {
            XCTFail("Expected destination to be NavigatingDestinationable, got \(type(of: appFlow.currentDestination))")
        }
    }
    
    func test_presentDestination_and_preserve_navstack_state() {

        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType = .tabBar(tabs: startingTabs)
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination, startingTabs: startingTabs)
        appFlow.start()
        
        wait(timeout: 0.3)
        
        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .tabBar(tab: .palettes), contentType: .color(model: ColorViewModel(color: .purple, name: "purple")), assistantType: .basic))
        
        if let presentedDestination = appFlow.currentDestination as? any ViewDestinationable<DestinationType, ContentType, TabType>, let tabsDestination = appFlow.findTabBarInViewHierarchy(searchDestination: presentedDestination) {
            
            XCTAssertEqual(presentedDestination.type, .colorDetail)
            
            try? tabsDestination.updateSelectedTab(type: .home)
            
            try? tabsDestination.updateSelectedTab(type: .palettes)
            
            XCTAssertEqual(tabsDestination.currentChildDestination()?.id, presentedDestination.id, "Expected the child Destination to be the current one, but the current is \(String(describing: tabsDestination.currentChildDestination()?.type))")
            
            // currentDestination should find the current Destination
            XCTAssertEqual(appFlow.currentDestination?.id, presentedDestination.id, "Expected the child Destination to be the current one, but the current is \(String(describing: appFlow.currentDestination?.type))")
            
        } else {
            XCTFail()
        }

    }
    
    
    func test_presentDestination_appearance_methods() {

        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType = .tabBar(tabs: startingTabs)
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination, startingTabs: startingTabs)
        appFlow.start()
        
        wait(timeout: 0.3)
        
        let path: [PresentationConfiguration] = [
            PresentationConfiguration(presentationType: .tabBar(tab: .palettes), assistantType: .basic),
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .purple, name: "purple")), assistantType: .basic),
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .orange, name: "orange")), assistantType: .basic)
        ]
        
        appFlow.presentDestinationPath(path: path)
        

        if let presentedDestination = appFlow.currentDestination as? ColorDetailView.Destination, let state = presentedDestination.stateModel as? ColorDetailState {
            XCTAssertTrue(state.didAppear)
            XCTAssertTrue(state.isVisible)
        } else {
            XCTFail()
        }

        // old destination presented by path should have "wasActive" as false
        let destinationsCount = appFlow.activeDestinations.count
        if let oldDestination = appFlow.activeDestinations[destinationsCount-2] as? ColorDetailView.Destination, let oldState = oldDestination.stateModel as? ColorDetailState {
            XCTAssertTrue(oldState.didDisappear)
            XCTAssertFalse(oldState.isVisible)
            XCTAssertFalse(oldState.wasVisible)
        } else {
            XCTFail()
        }

        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic))

        if let presentedDestination = appFlow.currentDestination as? ColorDetailView.Destination, let state = presentedDestination.stateModel as? ColorDetailState {
            XCTAssertTrue(state.didAppear)
            XCTAssertTrue(state.isVisible)
        } else {
            XCTFail()
        }

        // single addition should have "wasActive" as true
        if let oldDestination = appFlow.activeDestinations[appFlow.activeDestinations.count-2] as? ColorDetailView.Destination, let oldState = oldDestination.stateModel as? ColorDetailState {
            XCTAssertTrue(oldState.didDisappear)
            XCTAssertFalse(oldState.isVisible)
            XCTAssertTrue(oldState.wasVisible)
        } else {
            XCTFail()
        }

        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .replaceCurrent, contentType: .color(model: ColorViewModel(color: .yellow, name: "yellow")), assistantType: .basic))

        if let presentedDestination = appFlow.currentDestination as? ColorDetailView.Destination, let state = presentedDestination.stateModel as? ColorDetailState {
            XCTAssertTrue(state.didAppear)
            XCTAssertTrue(state.isVisible)
        } else {
            XCTFail()
        }
    }
    
    func test_destination_retrieval() {
        let startingType: RouteDestinationType = .colorDetail
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()
        guard let destinationID = appFlow.rootDestination?.id else {
            XCTFail("Starting destination wasn't created")
            return
        }

        let destination = appFlow.destination(for: destinationID)
        
        XCTAssertEqual(destination?.id, destinationID)
    }
    
    
    func test_updateCurrentDestination() {
        let startingType: RouteDestinationType = .colorsList
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()
        
        let newPresentation = PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), assistantType: .basic)
        guard let newDestination = appFlow.buildDestination(for: newPresentation) else {
            XCTFail("New destination wasn't created")
            return
        }
        
        appFlow.updateCurrentDestination(destination: newDestination)
        
        XCTAssertEqual(appFlow.currentDestination?.id, newDestination.id)
    }
    
    func test_updateActiveDestinations() {
        let startingType: RouteDestinationType = .colorsList
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()
        
        let newPresentation = PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), assistantType: .basic)
        guard let newDestination = appFlow.buildDestination(for: newPresentation) else {
            XCTFail("New destination wasn't created")
            return
        }
        
        appFlow.updateActiveDestinations(with: newDestination)
        
        XCTAssert(appFlow.activeDestinations.contains(where: { $0.id == newDestination.id}), "activeDestinations doesn't contain the new destination")
        
        appFlow.updateActiveDestinations(with: newDestination)

        XCTAssertEqual(appFlow.activeDestinations.count, 2, "Expected 1 active destination \(newDestination.id), but found \(appFlow.activeDestinations.map { $0.id })")
    }
    
    
    
    func test_switch_tab() {
        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType = .tabBar(tabs: startingTabs)
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)

        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination, startingTabs: startingTabs)
        appFlow.start()

                
        // switch tab to Home
        appFlow.presentDestination(configuration: PresentationConfiguration(presentationType: .tabBar(tab: .home), assistantType: .basic))
        
        XCTAssertEqual(appFlow.currentDestination?.type, .home)
        
    }
    
    
    
    func test_navigation_back_completion_runs_only_once() throws {
        let startingDestination = PresentationConfiguration(destinationType: .colorsList, presentationType: .replaceCurrent, assistantType: .basic)
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()
        let colorsList = try XCTUnwrap(appFlow.currentDestination)

        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .purple, name: "purple")), assistantType: .basic))
        let detail = try XCTUnwrap(appFlow.currentDestination)
        XCTAssertEqual(detail.type, .colorDetail)

        // a back navigation from the detail to the colors list
        let backPresentation = PresentationConfiguration(presentationType: .navigationStack(type: .goBack), actionTargetID: colorsList.id, assistantType: .basic, currentDestinationID: detail.id)
        let completion = try XCTUnwrap(appFlow.defaultNavigationBackCompletionClosure(configuration: backPresentation))

        completion(true)
        XCTAssertEqual(appFlow.currentDestination?.id, colorsList.id)
        XCTAssertNil(appFlow.destination(for: detail.id), "Expected the detail to be removed from the Flow")

        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic))
        let newDetail = try XCTUnwrap(appFlow.currentDestination)

        // the completion also runs when the detail's view disappears, which shouldn't repeat the back navigation
        completion(true)
        XCTAssertEqual(appFlow.currentDestination?.id, newDetail.id, "Expected a repeated completion not to change the current Destination")
    }

    func test_removeDestination() {
        let startingType: RouteDestinationType = .colorsList
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()
        
        guard let colorsListDestination = appFlow.currentDestination as? any NavigatingViewDestinationable<DestinationType, ContentType, TabType> else {
            XCTFail("No current destination found")
            return
        }
        
        let childDestination = ColorDetailView.Destination(destinationType: .colorDetail)
        colorsListDestination.addChild(childDestination: childDestination)
        
        appFlow.removeDestination(destinationID: colorsListDestination.id)
        
        XCTAssertNil(appFlow.activeDestinations.first(where: { $0.id == colorsListDestination.id} ), "Expected destination to not be in activeDestinations")
        
        XCTAssertEqual(colorsListDestination.childDestinations().count, 0, "Expected all children to be removed")
        
        XCTAssertNil(appFlow.currentDestination, "Expected no currentDestination, but found \(String(describing: appFlow.currentDestination?.id))")
    }
    
    
    func test_replaceDestination_in_tabview() {
        
        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType = .tabBar(tabs: startingTabs)
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination, startingTabs: startingTabs)
        appFlow.start()
        
        // switch tab to Home
        appFlow.presentDestination(configuration: PresentationConfiguration(presentationType: .tabBar(tab: .home), assistantType: .basic))
                
        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .replaceCurrent, contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic))
                            
        XCTAssertEqual(appFlow.activeDestinations.count(where: { $0.type == .colorDetail }), 1)
        XCTAssertEqual(appFlow.activeDestinations.count(where: { $0.type == .home }), 0)
            
    }
    
    func test_replaceDestination_in_splitview() {
        
        let startingType: RouteDestinationType = .splitView
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination, splitViewContent: [.sidebar: .colorsList, .detail: .colorDetail])
        appFlow.start()
        
        // replace Destination in detail column
        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .splitView(column: SplitViewColumn(swiftUI: .detail)), contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic))
                            
        // SplitView started with one colorDetail, so presenting a new colorDetail in that column should replace it
        XCTAssertEqual(appFlow.activeDestinations.count(where: { $0.type == .colorDetail }), 1)
            
    }
    
    func test_splitview_column_disappearance_updates_current_destination() {
        let startingDestination = PresentationConfiguration(destinationType: .splitView, presentationType: .replaceCurrent, assistantType: .basic)
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination, splitViewContent: [.sidebar: .colorsList, .detail: .colorDetail])
        appFlow.start()

        guard let splitViewDestination = appFlow.activeDestinations.first(where: { $0.type == .splitView }) as? any NavigationSplitViewDestinationable<DestinationType, ContentType, TabType> else {
            XCTFail("Expected a split view Destination")
            return
        }

        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .splitView(column: SplitViewColumn(swiftUI: .detail)), contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic))
        XCTAssertEqual(appFlow.currentDestination?.type, .colorDetail)

        // the sidebar disappears when the detail column is shown, which isn't going back, so the current Destination stays in the detail column
        splitViewDestination.currentSidebar.disappearanceClosure?()
        XCTAssertEqual(appFlow.currentDestination?.type, .colorDetail)

        // going back from the detail column, as with the system back button
        splitViewDestination.updatePreferredCompactColumn(column: .sidebar)
        splitViewDestination.currentDetail.disappearanceClosure?()

        XCTAssertEqual(appFlow.currentDestination?.type, .colorsList)
        XCTAssertEqual(splitViewDestination.currentChildDestination()?.type, .colorsList)
    }

    func test_splitview_compact_column_change_updates_current_destination_for_single_view_column() {
        let startingDestination = PresentationConfiguration(destinationType: .splitView, presentationType: .replaceCurrent, assistantType: .basic)
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination, splitViewContent: [.sidebar: .colorsList, .detail: .colorDetail])
        appFlow.start()

        guard let splitViewDestination = appFlow.activeDestinations.first(where: { $0.type == .splitView }) as? any NavigationSplitViewDestinationable<DestinationType, ContentType, TabType> else {
            XCTFail("Expected a split view Destination")
            return
        }

        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .splitView(column: SplitViewColumn(swiftUI: .detail)), contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic))
        XCTAssertEqual(appFlow.currentDestination?.type, .colorDetail)

        // SwiftUI setting a later column, such as when it shows a column itself, doesn't change the current Destination
        splitViewDestination.preferredCompactColumn.wrappedValue = .detail
        XCTAssertEqual(appFlow.currentDestination?.type, .colorDetail)

        // SwiftUI sets an earlier column when the user goes back from the detail column, which isn't a NavigationStack
        splitViewDestination.preferredCompactColumn.wrappedValue = .sidebar
        XCTAssertEqual(appFlow.currentDestination?.type, .colorsList)
    }

    func test_splitview_compact_column_change_is_ignored_for_navigation_stack_column() {
        let startingDestination = PresentationConfiguration(destinationType: .splitView, presentationType: .replaceCurrent, assistantType: .basic)
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination, splitViewContent: [.sidebar: .colorDetail, .detail: .colorsList])
        appFlow.start()

        guard let splitViewDestination = appFlow.activeDestinations.first(where: { $0.type == .splitView }) as? any NavigationSplitViewDestinationable<DestinationType, ContentType, TabType> else {
            XCTFail("Expected a split view Destination")
            return
        }

        // the detail column's root is a NavigationStack, so this is pushed onto it
        appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .splitView(column: SplitViewColumn(swiftUI: .detail)), contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic))
        guard let currentID = appFlow.currentDestination?.id else {
            XCTFail("Expected a current Destination")
            return
        }
        XCTAssertEqual(splitViewDestination.column(containing: currentID), .detail)

        // SwiftUI can set an earlier column while the user is still going back within a column's NavigationStack, so it doesn't change the current Destination
        splitViewDestination.preferredCompactColumn.wrappedValue = .sidebar
        XCTAssertEqual(appFlow.currentDestination?.id, currentID)
    }

    func test_replaceDestination_in_navigation_stack() {
        
        let startingType: RouteDestinationType = .colorsList
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()
        
        guard let navDestination = appFlow.activeDestinations.first(where: { $0.type == .colorsList }) as? any NavigatingViewDestinationable<DestinationType, ContentType, TabType>, let destination = appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .tabBar(tab: .palettes), contentType: .color(model: ColorViewModel(color: .purple, name: "purple")), assistantType: .basic)) else {
            
            XCTFail("No nav destination found")
            return
        }
        
        let currentIndex = navDestination.childDestinations().firstIndex(where: { $0.id == destination.id })
        
        guard let newDestination = appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .replaceCurrent, contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic)) else {
            XCTFail("New Destination not presented")
            return
        }
                    
        let newIndex = navDestination.childDestinations().firstIndex(where: { $0.id == newDestination.id })
        
        XCTAssertEqual(currentIndex, newIndex)
        
        guard let newDestination2 = appFlow.presentDestination(configuration: PresentationConfiguration(destinationType: .colorDetail, presentationType: .replaceCurrent, contentType: .color(model: ColorViewModel(color: .green, name: "green")), assistantType: .basic)) else {
            XCTFail("New Destination 2 not presented")
            return
        }
                    
        let newIndex2 = navDestination.childDestinations().firstIndex(where: { $0.id == newDestination2.id })
        
        XCTAssertEqual(newIndex, newIndex2)
            
    }
    
    func test_presentDestinationPath() {

        let startingType: RouteDestinationType = .colorsList
        let startingDestination = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let appFlow = TestHelpers.buildAppFlow(startingDestination: startingDestination)
        appFlow.start()
        
        let path: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .purple, name: "purple")), assistantType: .basic),
            PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), contentType: .color(model: ColorViewModel(color: .orange, name: "orange")), assistantType: .basic)
        ]
        
        appFlow.presentDestinationPath(path: path)

        XCTAssertEqual(appFlow.activeDestinations.count, 3, "expected activeDestinations to have 3 destinations, but contains \(appFlow.activeDestinations.count)")
        XCTAssertEqual(appFlow.currentDestination?.type, .colorDetail)
    }
    
    

}
