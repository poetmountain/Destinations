//
//  DestinationPathNavigatingTests.swift
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import XCTest
@testable import DestinationsSwiftUI
@testable import Destinations

@MainActor final class DestinationPathNavigatingTests: XCTestCase {
    
    override func setUp() async throws {
        DestinationsSupport.logger.options.maximumOutputLevel = .error
    }

    func test_addPathElement() {
        let pathID = UUID()
        let navigator = DestinationNavigator()
        navigator.addPathElement(item: pathID)
        
        XCTAssertEqual(navigator.currentPathElement(), pathID)
    }

    func test_backToPrevious() {
        let pathID = UUID()
        let secondPathID = UUID()
        let presentationID = UUID()
        let secondPresentationID = UUID()
        let navigator = DestinationNavigator()
        navigator.addPathElement(item: pathID)
        navigator.addPathElement(item: secondPathID)
        
        navigator.backToPreviousPathElement(previousPresentationID: presentationID)
        
        XCTAssertEqual(navigator.navigationPath.count, 1)
        XCTAssertEqual(navigator.currentPresentationID, presentationID)
        
        navigator.backToPreviousPathElement(previousPresentationID: secondPresentationID)
        
        XCTAssertEqual(navigator.navigationPath.count, 0)
        XCTAssertEqual(navigator.currentPresentationID, secondPresentationID)
    }
    
    func test_removeAll() {
        let pathID = UUID()
        let navigator = DestinationNavigator()
        navigator.addPathElement(item: pathID)

        navigator.removeAll()
        
        XCTAssertEqual(navigator.navigationPath.count, 0)

    }
    
    func test_previousPathElement() {
        let pathID = UUID()
        let navigator = DestinationNavigator()
        navigator.addPathElement(item: pathID)
        let secondElementID = UUID()
        navigator.addPathElement(item: secondElementID)
        
        let previous = navigator.previousPathElement()
        
        XCTAssertEqual(navigator.navigationPath[0], previous)

        
    }
    
    func test_navigationStack_removal_notifies_removal_handler() {
        let path = [UUID(), UUID(), UUID()]
        let navigator = DestinationNavigator(navigationPath: path)
        let handler = TestRemovalHandler()
        navigator.removalHandler = handler
        
        // simulates the NavigationStack writing to its path binding
        navigator.navigationPath = [path[0]]
        
        XCTAssertEqual(handler.removedIDs, [[path[1], path[2]]])
    }
    
    func test_destinations_path_updates_do_not_notify_removal_handler() {
        let path = [UUID(), UUID(), UUID(), UUID()]
        let navigator = DestinationNavigator(navigationPath: path)
        let handler = TestRemovalHandler()
        navigator.removalHandler = handler
        
        navigator.backToPreviousPathElement()
        _ = navigator.backToElement(identifier: path[0])
        navigator.addPathElement(item: UUID())
        navigator.removeAll()
        
        XCTAssertTrue(handler.removedIDs.isEmpty)
    }
    
    func test_navigationStack_path_writes_that_are_not_removals_do_not_notify_removal_handler() {
        let path = [UUID(), UUID()]
        let navigator = DestinationNavigator(navigationPath: path)
        let handler = TestRemovalHandler()
        navigator.removalHandler = handler
        
        // an unchanged path, such as from a cancelled edge swipe, then a replacement and an addition
        navigator.navigationPath = path
        navigator.navigationPath = [UUID()]
        navigator.navigationPath.append(UUID())
        
        XCTAssertTrue(handler.removedIDs.isEmpty)
    }
}

/// Records the path elements reported as removed by the system navigation stack.
@MainActor private final class TestRemovalHandler: NavigationPathRemovalHandling {
    var removedIDs: [[UUID]] = []
    
    func handleNavigationStackRemovals(removedIDs: [UUID]) {
        self.removedIDs.append(removedIDs)
    }
}
