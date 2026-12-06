//
//  DestinationableTests.swift
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import XCTest
@testable import DestinationsSwiftUI
import Destinations

@MainActor final class DestinationableTests: XCTestCase, DestinationTypes {

    override func setUp() async throws {
        DestinationsSupport.logger.options.maximumOutputLevel = .error
        continueAfterFailure = false
    }
    
    func test_access_presentation() {
        let startingTabs: [AppTabType] = [.palettes, .home]
        let startingType: RouteDestinationType = .colorsList
        let startingPresentation = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let colorSelection = PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), assistantType: .basic)

        let colorsListProvider = ColorsListProvider(presentationsData: [.color(model: nil): colorSelection])
        let colorDetailProvider = ColorDetailProvider()
        let tabBarProvider = TabBarProvider()
        let splitViewProvider = SplitViewProvider(initialContent: [.sidebar: .colorsList, .detail: .colorDetail])
        
        let providers: [RouteDestinationType: any ViewDestinationProviding] = [
            .colorsList: colorsListProvider,
            .colorDetail: colorDetailProvider,
            .tabBar(tabs: startingTabs): tabBarProvider,
            .splitView: splitViewProvider
        ]
        
        let appFlow = ViewFlow(destinationProviders: providers, startingDestination: startingPresentation, routesToIgnore: [.home])
        appFlow.start()
        
        if let destination = appFlow.currentDestination as? ColorsListView.Destination {
            
            let presentation = destination.presentation(for: ColorsListView.EventType.color(model: nil))
            XCTAssertNotNil(presentation)
            
        } else {
            XCTFail("No root destination, found \(String(describing: appFlow.rootDestination?.type))")
        }
    }
    
    func test_access_system_navigation_presentation() {
        let startingType: RouteDestinationType = .colorsList
        let startingPresentation = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)

        let colorsListProvider = ColorsListProvider()
        
        let appFlow = ViewFlow(destinationProviders: [.colorsList: colorsListProvider], startingDestination: startingPresentation, routesToIgnore: [.splitView, .colorDetail, .tabBar(tabs: []), .home])
        appFlow.start()
        
        if let destination = appFlow.currentDestination as? ColorsListView.Destination {
            let presentation = destination.systemNavigationPresentation(for: .navigateBackInStack)
            XCTAssertNotNil(presentation)

        } else {
            XCTFail("No root destination, found \(String(describing: appFlow.rootDestination))")
        }
    }
    
    func test_update_presentation() {
        let startingType: RouteDestinationType = .colorsList
        let startingPresentation = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let colorSelection = PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), assistantType: .basic)

        let colorsListProvider = ColorsListProvider(presentationsData: [.color(model: nil): colorSelection])
        
        let appFlow = ViewFlow(destinationProviders: [.colorsList: colorsListProvider], startingDestination: startingPresentation, routesToIgnore: [.splitView, .colorDetail, .tabBar(tabs: []), .home])
        appFlow.start()
        
        if let destination = appFlow.currentDestination as? ColorsListView.Destination {
            if let presentation = destination.presentation(for: .color(model: nil)){
                let newParentID = UUID()
                presentation.parentDestinationID = newParentID
                destination.updatePresentation(presentation: presentation)
                
                XCTAssertEqual(destination.presentation(for: .color(model: nil))?.parentDestinationID, newParentID)
            } else {
                XCTFail("Presentation not found")
            }
        } else {
            XCTFail("No root destination, found \(String(describing: appFlow.rootDestination))")
        }
    }
    
    func test_update_system_navigation_presentation() {
        let startingType: RouteDestinationType = .colorsList
        let startingPresentation = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)

        let colorsListProvider = ColorsListProvider()
        
        let appFlow = ViewFlow(destinationProviders: [.colorsList: colorsListProvider], startingDestination: startingPresentation, routesToIgnore: [.splitView, .colorDetail, .tabBar(tabs: []), .home])
        appFlow.start()
        
        if let destination = appFlow.currentDestination as? ColorsListView.Destination {
            if let presentation = destination.systemNavigationPresentation(for: .navigateBackInStack) {
                let newTargetID = UUID()
                presentation.actionTargetID = newTargetID
                destination.updateSystemNavigationPresentation(presentation: presentation)
                
                XCTAssertEqual(destination.systemNavigationPresentation(for: .navigateBackInStack)?.actionTargetID, newTargetID)
                
            } else {
                XCTFail("Could not find presentation")
            }
            
        } else {
            XCTFail("No root destination, found \(String(describing: appFlow.rootDestination))")
        }
    }
    
    func test_goBack_presentations_do_not_delay_completion_by_default() throws {
        let startingPresentation = PresentationConfiguration(destinationType: .colorsList, presentationType: .replaceCurrent, assistantType: .basic)

        let appFlow = ViewFlow(destinationProviders: [.colorsList: ColorsListProvider()], startingDestination: startingPresentation, routesToIgnore: [.splitView, .colorDetail, .tabBar(tabs: []), .home])
        appFlow.start()

        // the completion of a back navigation is already run when the navigation completes, so it shouldn't also run when the previous View disappears
        let destination = try XCTUnwrap(appFlow.currentDestination as? ColorsListView.Destination)
        let systemPresentation = try XCTUnwrap(destination.systemNavigationPresentation(for: .navigateBackInStack))
        XCTAssertFalse(systemPresentation.shouldDelayCompletionActivation)

        let goBackPresentation = PresentationConfiguration(presentationType: .navigationStack(type: .goBack), assistantType: .basic)
        XCTAssertFalse(goBackPresentation.shouldDelayCompletionActivation)
    }

    func test_goBack_presentation_keeps_explicit_completion_delay() {
        let presentation = PresentationConfiguration(presentationType: .navigationStack(type: .goBack), assistantType: .basic, shouldDelayCompletionActivation: true)

        XCTAssertTrue(presentation.shouldDelayCompletionActivation)
    }

    func test_buildInterfaceAction() {
        let startingType: RouteDestinationType = .colorsList
        let startingPresentation = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let colorSelection = PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), assistantType: .basic)

        let colorsListProvider = ColorsListProvider(presentationsData: [.color(model: nil): colorSelection])
        
        let appFlow = ViewFlow(destinationProviders: [.colorsList: colorsListProvider], startingDestination: startingPresentation, routesToIgnore: [.splitView, .colorDetail, .tabBar(tabs: []), .home])
        appFlow.start()
        
        if let destination = appFlow.currentDestination as? ColorsListView.Destination {
            let colorButtonSelection = PresentationConfiguration(destinationType: .colorDetail, presentationType: .replaceCurrent, contentType: .color(model: ColorViewModel(color: .purple, name: "purple")), assistantType: .basic)
            let interfaceAction = destination.buildInterfaceAction(presentationClosure: { _ in }, configuration: colorButtonSelection, eventType: .color(model: nil))
            
            XCTAssertEqual(interfaceAction.eventType, .color(model: nil))
            XCTAssertEqual(interfaceAction.data.destinationType, colorButtonSelection.destinationType)
            XCTAssertEqual(interfaceAction.data.presentationID, colorButtonSelection.id)
            
            interfaceAction()

        } else {
            XCTFail("No root destination, found \(String(describing: appFlow.rootDestination))")
        }
    }
    
    func test_buildSystemNavigationAction() {
        let startingType: RouteDestinationType = .colorsList
        let startingPresentation = PresentationConfiguration(destinationType: startingType, presentationType: .replaceCurrent, assistantType: .basic)
        
        let colorSelection = PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), assistantType: .basic)

        let colorsListProvider = ColorsListProvider(presentationsData: [.color(model: nil): colorSelection])
        
        let appFlow = ViewFlow(destinationProviders: [.colorsList: colorsListProvider], startingDestination: startingPresentation, routesToIgnore: [.splitView, .colorDetail, .tabBar(tabs: []), .home])
        appFlow.start()
        
        if let destination = appFlow.currentDestination as? ColorsListView.Destination {
            
            let sheetDismiss = PresentationConfiguration(presentationType: .sheet(type: .dismiss), actionType: .systemNavigation, assistantType: .basic)
            let systemSelection = destination.buildSystemNavigationAction(presentationClosure: { _ in }, configuration: sheetDismiss, navigationType: .navigateBackInStack)
            
            XCTAssertEqual(systemSelection.eventType, .navigateBackInStack)
            XCTAssertEqual(systemSelection.data.actionType, .systemNavigation)
            XCTAssertEqual(systemSelection.data.presentationID, sheetDismiss.id)
            
        } else {
            XCTFail("No root destination, found \(String(describing: appFlow.rootDestination))")
        }
    }
    
    func test_performRequest() {
        
        let expectation = expectation(description: "Performs a request and tests the result in the closure")

        let destination = ViewDestination<HomeView, HomeView.Events, DestinationType, ContentType, TabType, InteractorType>(destinationType: .home)
        let view = HomeView(destination: destination)
        destination.assignAssociatedView(view: view)
        
        let interactor = TestInteractor()
        
        let requestResponse: InteractorResponseClosure<TestRequest> = { (result: Result<TestRequest.ResultData, Error>, request: TestRequest) in
            switch result {
                case .success(let data):
                    switch data {
                        case .counter(count: let counter):
                            XCTAssertEqual(counter, 1, "Expected request result to equal 1, got \(String(describing: counter))")
                        default: break
                    }
                case .failure(let error):
                    XCTFail("Request failed: \(error)")
            }
            expectation.fulfill()
        }
        
        destination.assignInteractor(interactor, to: .test)
        interactor.assignResponseForAction(response: requestResponse, for: .increaseCount)
        
        let request = TestRequest(action: .increaseCount)
        
        destination.performRequest(interactor: .test, request: request)
        
        waitForExpectations(timeout: 3)
    }
    
    func test_addInterfaceAction() {
        let destination = ColorsListView.Destination(destinationType: .colorsList)
        let state = ColorsListState(destination: destination)
        destination.stateModel = state
        let listView = ColorsListView(destination: destination, state: state)
        destination.assignAssociatedView(view: listView)
        
        let colorSelection = PresentationConfiguration(destinationType: .colorDetail, presentationType: .navigationStack(type: .present), assistantType: .basic)

        let eventType = ColorsListView.EventType.color(model: nil)
        let interfaceAction = destination.buildInterfaceAction(presentationClosure: { _ in }, configuration: colorSelection, eventType: eventType)
        
        try? destination.addInterfaceAction(action: interfaceAction)
        
        XCTAssertNotNil(destination.internalState.interfaceActions[eventType])
    }
    
    func test_addSystemNavigationClosure() {

        let destination = ColorsListView.Destination(destinationType: .colorsList)
        let state = ColorsListState(destination: destination)
        destination.stateModel = state
        let listView = ColorsListView(destination: destination, state: state)
        destination.assignAssociatedView(view: listView)

        let backSelection = PresentationConfiguration(presentationType: .navigationStack(type: .goBack), actionType: .systemNavigation, assistantType: .basic)
        let systemAction = destination.buildSystemNavigationAction(presentationClosure: { _ in }, configuration: backSelection, navigationType: .navigateBackInStack)
        
        destination.addSystemNavigationAction(action: systemAction)
        
        XCTAssertNotNil(destination.internalState.systemNavigationActions[SystemNavigationType.navigateBackInStack])
    }
}
