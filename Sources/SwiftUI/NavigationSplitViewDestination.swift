//
//  NavigationSplitViewDestination.swift
//  Destinations
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import SwiftUI

/// A Destination which represents a SwiftUI `View` that contains a `NavigationSplitView`.
///
/// This is a generic Destination that can be used to represent `NavigationSplitView` implementations in a SwiftUI-based app.
///
/// To implement the `NavigationSplitView` associated with this Destination and to enable dynamic updating of your `NavigationSplitView`'s column, bind these properties from inside each column's closure using a ``BindableContainerView``. To show the column a Destination is presented in when the split view is collapsed into a single column, pass ``preferredCompactColumn`` to the `NavigationSplitView`'s `preferredCompactColumn` parameter, and pass ``columnVisibility`` to its `columnVisibility` parameter.
///
/// Example:
/// ```swift
/// NavigationSplitView(columnVisibility: destinationState.destination.columnVisibility, preferredCompactColumn: destinationState.destination.preferredCompactColumn) {
///     BindableContainerView(content: $destinationState.destination.currentSidebar)
/// } content: {
///     BindableContainerView(content: $destinationState.destination.currentContent)
/// } detail: {
///     BindableContainerView(content: $destinationState.destination.currentDetail)
/// }
@Observable public final class NavigationSplitViewDestination<ViewType: NavigationSplitViewDestinationInterfacing, EventType: EventTypeable, DestinationType: RoutableDestinations, ContentType: ContentTypeable, TabType: TabTypeable, InteractorType: InteractorTypeable>: NavigationSplitViewDestinationable {
   
    public let id = UUID()
    
    public let type: DestinationType
    
    public var view: ViewType?

    public var internalState: DestinationInternalState<EventType, DestinationType, ContentType, TabType, InteractorType> = DestinationInternalState()
    public var groupInternalState: GroupDestinationInternalState<DestinationType, ContentType, TabType> = GroupDestinationInternalState()

    public var destinationIDsForColumns: [NavigationSplitViewColumn: UUID] = [:]
    
    public var currentSidebar: ContainerView<AnyView> = ContainerView(view: AnyView(EmptyView()))
    public var currentContent: ContainerView<AnyView> = ContainerView(view: AnyView(EmptyView()))
    public var currentDetail: ContainerView<AnyView> = ContainerView(view: AnyView(EmptyView()))

    private var _preferredCompactColumn: NavigationSplitViewColumn = .sidebar {
        didSet {
            DestinationsSupport.logger.log("Changed preferred compact column to \(preferredCompactColumn)", level: .verbose)
        }
    }
    
    public var preferredCompactColumn: Binding<NavigationSplitViewColumn> {
        Binding(
            get: { self._preferredCompactColumn },
            set: {
                self._preferredCompactColumn = $0
                // SwiftUI sets the column when the user's navigation changes it, such as going back to the sidebar
                self.groupInternalState.compactColumnChangedClosure?($0)
            }
        )
    }

    private var _columnVisibility: NavigationSplitViewVisibility = .automatic

    /// A binding to the visibility of the leading columns of this Destination's associated `NavigationSplitView` when it isn't collapsed. You can use this property to control the visibility of the columns. The default value is `automatic`.
    ///
    /// To implement this in your `View`, pass this binding to the `columnVisibility` parameter of your `NavigationSplitView`. To change the visibility yourself, call ``updateColumnVisibility(visibility:)``.
    ///
    /// Example:
    /// ```swift
    /// NavigationSplitView(columnVisibility: destinationState.destination.columnVisibility, preferredCompactColumn: destinationState.destination.preferredCompactColumn) {
    ///     BindableContainerView(content: $destinationState.destination.currentSidebar)
    /// } detail: {
    ///     BindableContainerView(content: $destinationState.destination.currentDetail)
    /// }
    /// ```
    public var columnVisibility: Binding<NavigationSplitViewVisibility> {
        Binding(
            get: { self._columnVisibility },
            set: { self._columnVisibility = $0 }
        )
    }

    private let columnOrder: [NavigationSplitViewColumn] = [.sidebar, .content, .detail]


    public var stateModel: (any StateModeling<NavigationSplitViewDestination<ViewType, EventType, DestinationType, ContentType, TabType, InteractorType>>)?

    /// The initializer.
    /// - Parameters:
    ///   - destinationType: The type of Destination.
    ///   - destinationsForColumns: A dictionary of `View`-based Destination objects, whose associated keys are the `NavigationSplitViewColumn` column type should be displayed in.
    ///   - preferredCompactColumn: The column to show when the `NavigationSplitView` is collapsed into a single column. The default is `.sidebar`. This only takes effect when ``preferredCompactColumn`` is passed to the `NavigationSplitView`.
    ///   - columnVisibility: The initial visibility of the `NavigationSplitView`'s leading columns. The default is `.automatic`. This only takes effect when ``columnVisibility`` is passed to the `NavigationSplitView`.
    ///   - destinationConfigurations: The Destination presentation configurations associated with this Destination.
    ///   - navigationConfigurations: The system navigation events associated with this Destination.
    ///   - parentDestinationID: The identifier of the parent Destination.
    public init(destinationType: DestinationType, destinationsForColumns: [NavigationSplitViewColumn: any ViewDestinationable<DestinationType, ContentType, TabType>], preferredCompactColumn: NavigationSplitViewColumn = .sidebar, columnVisibility: NavigationSplitViewVisibility = .automatic, destinationConfigurations: DestinationConfigurations? = nil, navigationConfigurations: NavigationConfigurations? = nil, parentDestinationID: UUID? = nil, state: (any StateModeling<NavigationSplitViewDestination<ViewType, EventType, DestinationType, ContentType, TabType, InteractorType>>)? = nil) {
        self.type = destinationType
        self.stateModel = state
        self.internalState.parentDestinationID = parentDestinationID
        self.internalState.destinationConfigurations = destinationConfigurations
        self.internalState.systemNavigationConfigurations = navigationConfigurations
        
        // We present the Destination views in column order rather than the dictionary's order, which can change between launches
        for column in columnOrder {
            guard let destination = destinationsForColumns[column] else { continue }
            destinationIDsForColumns[column] = destination.id
            presentDestination(destination: destination, in: column, shouldUpdateSelectedColumn: false)
        }

        // The initial current Destination is the one in the column shown when the split view is collapsed, or else the first column
        let currentColumn = destinationsForColumns[preferredCompactColumn] != nil ? preferredCompactColumn : columnOrder.first(where: { destinationsForColumns[$0] != nil })
        
        if let currentColumn, let columnDestination = destinationsForColumns[currentColumn] {
            updateCurrentDestination(destinationID: columnDestination.id)
            
            // The Flow's completion closure will call `prepareForAppearance(isVisible:)` on just the `currentChildDestination`. We call it here for the other columns
            for destination in destinationsForColumns.values where destination.id != columnDestination.id {
                destination.prepareForAppearance(isVisible: true)
            }
        }

        _preferredCompactColumn = preferredCompactColumn
        _columnVisibility = columnVisibility
    }
    
    public func updatePreferredCompactColumn(column: NavigationSplitViewColumn) {
        _preferredCompactColumn = column
    }

    public func updateColumnVisibility(visibility: NavigationSplitViewVisibility) {
        _columnVisibility = visibility
    }

}
