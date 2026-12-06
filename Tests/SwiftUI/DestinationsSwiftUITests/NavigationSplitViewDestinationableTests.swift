//
//  NavigationSplitViewDestinationableTests.swift
//  DestinationsSwiftUITests
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import XCTest
import SwiftUI
@testable import DestinationsSwiftUI
@testable import Destinations

@MainActor final class NavigationSplitViewDestinationableTests: XCTestCase, DestinationTypes {

    override func setUp() async throws {
        DestinationsSupport.logger.options.maximumOutputLevel = .error
    }

    func test_column_for_destinationID() {
        let homeDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let groupDestination = TestGroupDestination()
        
        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: groupDestination, .content: homeDestination])
        
        let groupColumn = splitViewDestination.column(destinationID: groupDestination.id)
        XCTAssertEqual(groupColumn, .sidebar)
        
        let homeColumn = splitViewDestination.column(destinationID: homeDestination.id)
        XCTAssertEqual(homeColumn, .content)
        
    }

    func test_replaceChild() {
        let homeDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: TestDestinationType.detail)
        let groupDestination = TestGroupDestination()
        let newDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: TestDestinationType.detail)
        
        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: groupDestination, .content: homeDestination])
            
        splitViewDestination.replaceChild(currentID: homeDestination.id, with: newDestination)
        
        // new Destination should be a child
        XCTAssertTrue(splitViewDestination.childDestinations().contains { $0.id == newDestination.id })
        
        // home Destination should not be a child
        XCTAssertFalse(splitViewDestination.childDestinations().contains { $0.id == homeDestination.id })

        // new Destination should be the new current
        XCTAssertEqual(splitViewDestination.currentChildDestination()?.id, newDestination.id, "Expected the child Destination to be the current one, but the current is \(String(describing: splitViewDestination.currentChildDestination()?.type))")
        
        // currentDestination should find the current Destination
        let current = splitViewDestination.currentDestination(for: .content)
        XCTAssertEqual(current?.id, newDestination.id, "Expected the child Destination to be the current one, but the current is \(String(describing: current?.type))")

    }
    
    func test_presentDestination_in_single_view_column() {
        let homeDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: TestDestinationType.detail)
        let groupDestination = TestGroupDestination()
        let presentedDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: TestDestinationType.replacement)
        
        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: groupDestination, .content: homeDestination])
                    
        splitViewDestination.presentDestination(destination: presentedDestination, in: .content)
        
        XCTAssertTrue(splitViewDestination.childDestinations().contains { $0.id == presentedDestination.id })

        // currentDestination should find the current Destination
        let current = splitViewDestination.currentDestination(for: .content)
        XCTAssertEqual(current?.id, presentedDestination.id, "Expected the child Destination to be the current one, but the current is \(String(describing: current?.type))")

        
    }
    
    func test_presentDestination_in_navigationStack_column() {
        let homeDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: TestDestinationType.detail)
        let navigatorDestination = TestNavigatorDestination<TestGroupView>()
        let groupView = TestGroupView(destination: navigatorDestination)
        navigatorDestination.assignAssociatedView(view: groupView)
        
        let firstDetailDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: TestDestinationType.replacement)
        let secondDetailDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: TestDestinationType.replacement)
        
        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestSplitView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: homeDestination, .content: navigatorDestination])
        let view = TestSplitView(destination: splitViewDestination)
        splitViewDestination.assignAssociatedView(view: view)
                    
        splitViewDestination.presentDestination(destination: firstDetailDestination, in: .content)
        XCTAssertTrue(splitViewDestination.childDestinations().contains { $0.id == firstDetailDestination.id })

        splitViewDestination.presentDestination(destination: secondDetailDestination, in: .content)
        XCTAssertTrue(splitViewDestination.childDestinations().contains { $0.id == secondDetailDestination.id })

        // sidebar view + navigator view + 2 of its children = 4
        XCTAssertEqual(splitViewDestination.childDestinations().count, 4)

        // navigator in the content column should have 2 children
        XCTAssertEqual(navigatorDestination.childDestinations().count, 2)
    }
    
    func test_currentDestination_for_non_group_destination() {
        let homeDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: TestDestinationType.detail)
        let groupDestination = TestGroupDestination()
 
        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestSplitView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: groupDestination, .content: homeDestination])
        
        let current = splitViewDestination.currentDestination(for: .content)
        XCTAssertEqual(current?.id, homeDestination.id)
    }
    
    func test_currentDestination_for_group_destination() {
        let homeDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: TestDestinationType.detail)
        let navigatorDestination = TestNavigatorDestination<TestGroupView>()
        let groupView = TestGroupView(destination: navigatorDestination)
        navigatorDestination.assignAssociatedView(view: groupView)
        
        let firstDetailDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: TestDestinationType.replacement)
  
        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestSplitView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: homeDestination, .content: navigatorDestination])
        let view = TestSplitView(destination: splitViewDestination)
        splitViewDestination.assignAssociatedView(view: view)
        
        splitViewDestination.presentDestination(destination: firstDetailDestination, in: .content)

        
        let childDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: TestDestinationType.detail)
        
        splitViewDestination.presentDestination(destination: childDestination, in: .content)

        let current = splitViewDestination.currentDestination(for: .content)
        
        // currentDestination should find the current Destination
        XCTAssertEqual(current?.id, childDestination.id, "Expected the child Destination to be the current one, but the current is \(String(describing: current?.type))")
        
        XCTAssertEqual(splitViewDestination.currentChildDestination()?.id, childDestination.id, "Expected the child Destination to be the current one, but the current is \(String(describing: splitViewDestination.currentChildDestination()?.type))")
        
        let secondDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: TestDestinationType.detail)
        splitViewDestination.presentDestination(destination: secondDestination, in: .content)
        
        XCTAssertEqual(splitViewDestination.currentChildDestination()?.id, secondDestination.id, "Expected the child Destination to be the current one, but the current is \(String(describing: splitViewDestination.currentChildDestination()?.type))")
        
        navigatorDestination.navigateBackInStack()
        navigatorDestination.removeChild(identifier: secondDestination.id, removeDestinationFromFlowClosure: nil)
        
        XCTAssertEqual(splitViewDestination.currentChildDestination()?.id, childDestination.id, "Expected the child Destination to be the current one, but the current is \(String(describing: splitViewDestination.currentChildDestination()?.type))")
    }
    
    func test_rootDestination_for_column() {
        let homeDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: TestDestinationType.detail)
        let navigatorDestination = TestNavigatorDestination<TestGroupView>()
        let groupView = TestGroupView(destination: navigatorDestination)
        navigatorDestination.assignAssociatedView(view: groupView)
        
        let firstDetailDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: TestDestinationType.replacement)
  
        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestSplitView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: homeDestination, .content: navigatorDestination])
        let view = TestSplitView(destination: splitViewDestination)
        splitViewDestination.assignAssociatedView(view: view)
        
        splitViewDestination.presentDestination(destination: firstDetailDestination, in: .content)
        
        let homeRoot = splitViewDestination.rootDestination(for: .sidebar)

        XCTAssertEqual(homeRoot?.id, homeDestination.id, "Expected the Home Destination to be the root, but the current is \(String(describing: homeRoot?.type))")
        
        let groupRoot = splitViewDestination.rootDestination(for: .content)
        
        XCTAssertEqual(groupRoot?.id, navigatorDestination.id, "Expected the NavigationStack Destination to be the root, but the current is \(String(describing: groupRoot?.type))")

    }

    func test_preferredCompactColumn_defaults_to_sidebar() {
        let homeDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let groupDestination = TestGroupDestination()

        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: groupDestination, .content: homeDestination])

        // presenting the initial column Destinations shouldn't change the compact column
        XCTAssertEqual(splitViewDestination.preferredCompactColumn.wrappedValue, .sidebar)
    }

    func test_preferredCompactColumn_initial_value() {
        let homeDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let groupDestination = TestGroupDestination()

        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: groupDestination, .content: homeDestination], preferredCompactColumn: .content)

        XCTAssertEqual(splitViewDestination.preferredCompactColumn.wrappedValue, .content)
    }

    func test_presentDestination_updates_preferredCompactColumn() {
        let homeDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let groupDestination = TestGroupDestination()
        let presentedDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .replacement)

        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: groupDestination, .content: homeDestination])

        splitViewDestination.presentDestination(destination: presentedDestination, in: .content)

        // the column the Destination was presented in should be shown when the split view is collapsed
        XCTAssertEqual(splitViewDestination.preferredCompactColumn.wrappedValue, .content)
    }

    func test_presentDestination_without_updating_selected_column_keeps_preferredCompactColumn() {
        let homeDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let groupDestination = TestGroupDestination()
        let presentedDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .replacement)

        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: groupDestination, .content: homeDestination])

        splitViewDestination.presentDestination(destination: presentedDestination, in: .content, shouldUpdateSelectedColumn: false)

        XCTAssertEqual(splitViewDestination.preferredCompactColumn.wrappedValue, .sidebar)
    }

    func test_initial_current_child_is_in_preferred_compact_column() {
        let sidebarDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let contentDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .replacement)

        let defaultSplitView = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: sidebarDestination, .content: contentDestination])

        // the sidebar is the default preferred compact column
        XCTAssertEqual(defaultSplitView.currentChildDestination()?.id, sidebarDestination.id)

        let otherSidebarDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let otherContentDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .replacement)

        let contentSplitView = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: otherSidebarDestination, .content: otherContentDestination], preferredCompactColumn: .content)

        XCTAssertEqual(contentSplitView.currentChildDestination()?.id, otherContentDestination.id)
    }

    func test_presentDestination_in_navigationStack_column_keeps_column_view() {
        let homeDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let navigatorDestination = TestNavigatorDestination<TestGroupView>()
        let groupView = TestGroupView(destination: navigatorDestination)
        navigatorDestination.assignAssociatedView(view: groupView)
        let pushedDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .replacement)

        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestSplitView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: homeDestination, .content: navigatorDestination])
        let contentContainerID = splitViewDestination.currentContent.id

        splitViewDestination.presentDestination(destination: pushedDestination, in: .content)

        // the Destination is pushed onto the column's NavigationStack, so the column keeps showing the stack
        XCTAssertEqual(splitViewDestination.currentContent.id, contentContainerID)
        XCTAssertNotNil(navigatorDestination.childForIdentifier(destinationIdentifier: pushedDestination.id))
    }

    func test_presentDestination_in_single_view_column_replaces_column_view() {
        let homeDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let groupDestination = TestGroupDestination()
        let presentedDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .replacement)

        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: groupDestination, .content: homeDestination])
        let contentContainerID = splitViewDestination.currentContent.id

        splitViewDestination.presentDestination(destination: presentedDestination, in: .content)

        XCTAssertNotEqual(splitViewDestination.currentContent.id, contentContainerID)
    }

    func test_column_containing_destination() {
        let homeDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let navigatorDestination = TestNavigatorDestination<TestGroupView>()
        let groupView = TestGroupView(destination: navigatorDestination)
        navigatorDestination.assignAssociatedView(view: groupView)
        let pushedDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .replacement)

        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestSplitView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: homeDestination, .detail: navigatorDestination])
        splitViewDestination.presentDestination(destination: pushedDestination, in: .detail)

        // a column's root Destination
        XCTAssertEqual(splitViewDestination.column(containing: homeDestination.id), .sidebar)
        XCTAssertEqual(splitViewDestination.column(containing: navigatorDestination.id), .detail)
        // a Destination in a column's NavigationStack
        XCTAssertEqual(splitViewDestination.column(containing: pushedDestination.id), .detail)
        XCTAssertNil(splitViewDestination.column(containing: UUID()))
    }

    func test_column_order() {
        let sidebarDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let contentDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .replacement)
        let detailDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .home)

        let threeColumns = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: sidebarDestination, .content: contentDestination, .detail: detailDestination])

        XCTAssertEqual(threeColumns.column(before: .detail), .content)
        XCTAssertEqual(threeColumns.column(before: .content), .sidebar)
        XCTAssertNil(threeColumns.column(before: .sidebar))

        XCTAssertTrue(threeColumns.column(.sidebar, isBefore: .detail))
        XCTAssertTrue(threeColumns.column(.content, isBefore: .detail))
        XCTAssertFalse(threeColumns.column(.detail, isBefore: .content))
        XCTAssertFalse(threeColumns.column(.content, isBefore: .content))

        let otherSidebarDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let otherDetailDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .home)
        let twoColumns = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: otherSidebarDestination, .detail: otherDetailDestination])

        // the content column has no Destination, so going back from the detail column shows the sidebar
        XCTAssertEqual(twoColumns.column(before: .detail), .sidebar)
    }

    func test_column_disappearance_is_reported_unless_column_is_preferred_compact_column() {
        let sidebarDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let detailDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .home)

        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: sidebarDestination, .detail: detailDestination])

        var disappearedColumns: [NavigationSplitViewColumn] = []
        splitViewDestination.groupInternalState.columnDisappearedClosure = { column in
            disappearedColumns.append(column)
        }

        // SwiftUI can rebuild the column that's about to be shown, which isn't the user going back from it
        splitViewDestination.updatePreferredCompactColumn(column: .detail)
        splitViewDestination.currentDetail.disappearanceClosure?()
        XCTAssertTrue(disappearedColumns.isEmpty)

        // going back from the detail column changes the preferred compact column before the column disappears
        splitViewDestination.updatePreferredCompactColumn(column: .sidebar)
        splitViewDestination.currentDetail.disappearanceClosure?()
        XCTAssertEqual(disappearedColumns, [.detail])
    }

    func test_preferredCompactColumn_binding_reports_changes() {
        let sidebarDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let detailDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .home)

        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: sidebarDestination, .detail: detailDestination])

        var changedColumns: [NavigationSplitViewColumn] = []
        splitViewDestination.groupInternalState.compactColumnChangedClosure = { column in
            changedColumns.append(column)
        }

        // a change Destinations makes, such as when presenting a Destination in a column, isn't reported
        splitViewDestination.updatePreferredCompactColumn(column: .detail)
        XCTAssertEqual(splitViewDestination.preferredCompactColumn.wrappedValue, .detail)
        XCTAssertTrue(changedColumns.isEmpty)

        // a change SwiftUI makes through the binding is reported
        splitViewDestination.preferredCompactColumn.wrappedValue = .sidebar
        XCTAssertEqual(changedColumns, [.sidebar])
    }

    func test_columnVisibility_defaults_to_automatic() {
        let sidebarDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let detailDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .home)

        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: sidebarDestination, .detail: detailDestination])

        XCTAssertEqual(splitViewDestination.columnVisibility.wrappedValue, .automatic)
    }

    func test_columnVisibility_initial_value() {
        let sidebarDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let detailDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .home)

        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: sidebarDestination, .detail: detailDestination], columnVisibility: .detailOnly)

        XCTAssertEqual(splitViewDestination.columnVisibility.wrappedValue, .detailOnly)
    }

    func test_columnVisibility_is_updated_by_binding_and_method() {
        let sidebarDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .detail)
        let detailDestination = ViewDestination<TestView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .home)

        let splitViewDestination = NavigationSplitViewDestination<TestSplitView, TestView.Events, TestDestinationType, ContentType, TestTabType, InteractorType>(destinationType: .splitView, destinationsForColumns: [.sidebar: sidebarDestination, .detail: detailDestination])

        // SwiftUI sets the visibility through the binding when the user shows or hides columns
        splitViewDestination.columnVisibility.wrappedValue = .all
        XCTAssertEqual(splitViewDestination.columnVisibility.wrappedValue, .all)

        splitViewDestination.updateColumnVisibility(visibility: .detailOnly)
        XCTAssertEqual(splitViewDestination.columnVisibility.wrappedValue, .detailOnly)
    }
}
