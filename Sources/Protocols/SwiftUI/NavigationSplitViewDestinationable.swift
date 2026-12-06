//
//  NavigationSplitViewDestinationable.swift
//  Destinations
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import SwiftUI

/// This protocol represents a Destination whose interface `View` handles a `NavigationSplitView`.
@MainActor public protocol NavigationSplitViewDestinationable<DestinationType, ContentType, TabType>: GroupedViewDestinationable where ViewType: NavigationSplitViewDestinationInterfacing {
    
    ///  A dictionary of `View`-based Destination object identifiers, whose associated keys are the `NavigationSplitViewColumn` column type should be displayed in.
    var destinationIDsForColumns: [NavigationSplitViewColumn: UUID] { get set }
    
    /// A reference to the `View` currently used in the `sidebar` column of this Destination's associated `NavigationSplitView`. This property is updated when a new `View` is presented in the column.
    ///
    /// To implement this in your `View` and enable dynamic updating of your `NavigationSplitView`'s column, bind this property from inside the `sidebar` column's closure using a ``BindableContainerView``.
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
    /// ```
    var currentSidebar: ContainerView<AnyView> { get set }
    
    /// A reference to the `View` currently used in the `content` column of this Destination's associated `NavigationSplitView`. This property is updated when a new `View` is presented in the column.
    ///
    /// To implement this in your `View` and enable dynamic updating of your `NavigationSplitView`'s column, bind this property from inside the `content` column's closure using a ``BindableContainerView``.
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
    /// ```
    var currentContent: ContainerView<AnyView> { get set }
    
    /// A reference to the `View` currently used in the `detail` column of this Destination's associated `NavigationSplitView`. This property is updated when a new `View` is presented in the column.
    ///
    /// To implement this in your `View` and enable dynamic updating of your `NavigationSplitView`'s column, bind this property from inside the `detail` column's closure using a ``BindableContainerView``.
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
    /// ```
    var currentDetail: ContainerView<AnyView> { get set }

    /// A binding to the column shown when this Destination's associated `NavigationSplitView` is collapsed into a single column, such as on iPhone or on the outer display of iPhone Duo. Its value is updated when a Destination is presented in a column, so that the presented `View` becomes visible when the split view is collapsed.
    ///
    /// To implement this in your `View`, pass this binding to the `preferredCompactColumn` parameter of your `NavigationSplitView`. Without this, a Destination presented in a column that isn't visible while the split view is collapsed won't appear until the user navigates to that column.
    ///
    /// Example:
    /// ```swift
    /// NavigationSplitView(columnVisibility: destinationState.destination.columnVisibility, preferredCompactColumn: destinationState.destination.preferredCompactColumn) {
    ///     BindableContainerView(content: $destinationState.destination.currentSidebar)
    /// } detail: {
    ///     BindableContainerView(content: $destinationState.destination.currentDetail)
    /// }
    /// ```
    var preferredCompactColumn: Binding<NavigationSplitViewColumn> { get }

    /// A binding to the visibility of the leading columns of this Destination's associated `NavigationSplitView` when it isn't collapsed. You can use this property to control the visibility of the columns.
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
    var columnVisibility: Binding<NavigationSplitViewVisibility> { get }

    /// Presents a Destination in a `NavigationSplitView` column.
    ///
    /// - Note: This method will throw an error if the requested column is not found.
    /// - Parameters:
    ///   - destination: A SwiftUI-based Destination to be presented.
    ///   - column: The column to present this Destination in.
    ///   - shouldUpdateSelectedColumn: Determines whether the column should become the current one. When `true`, the column also becomes the ``preferredCompactColumn``, so that it's shown when the split view is collapsed.
    func presentDestination(destination: any ViewDestinationable<DestinationType, ContentType, TabType>, in column: NavigationSplitViewColumn, shouldUpdateSelectedColumn: Bool, presentationOptions: NavigationStackPresentationOptions?, removeDestinationFromFlowClosure: RemoveDestinationFromFlowClosure?)
    
    /// Returns a column type if it finds a Destination identifier which matches the root Destination for that column.
    /// - Parameter destinationID: A Destination identifier representing the root Destination of a column.
    /// - Returns: A split view column type, if a matching Destination identifier was supplied.
    func column(destinationID: UUID) -> NavigationSplitViewColumn?
    
    /// Returns the current Destination for the specified colunn. In the case where multiple Destinations are presented in a column, it will return the most recently-presented (visible) one.
    /// - Parameter column: The column type.
    /// - Returns: A `View`-based Destination, if one was found.
    func currentDestination(for column: NavigationSplitViewColumn) -> (any ViewDestinationable<DestinationType, ContentType, TabType>)?
    
    /// Returns the root Destination for the column. This is not necessarily the Destination representing the currently visible `View` in a column, but is instead the `View` which is at the column's root level, such as a `NavigationStack`.
    ///
    /// This method should be used when building the column for a `NavigationSplitView`.
    /// - Parameter column: The column type.
    /// - Returns: A Destination, if one was found.
    func rootDestination(for column: NavigationSplitViewColumn) -> (any ViewDestinationable<DestinationType, ContentType, TabType>)?
    
    /// Updates the ``preferredCompactColumn`` property.
    /// - Parameter column: The column to prefer.
    func updatePreferredCompactColumn(column: NavigationSplitViewColumn)

    /// Updates the ``columnVisibility`` property.
    /// - Parameter visibility: The visibility of the split view's leading columns.
    func updateColumnVisibility(visibility: NavigationSplitViewVisibility)
    
}


public extension NavigationSplitViewDestinationable {
    
    func presentDestination(destination: any ViewDestinationable<DestinationType, ContentType, TabType>, in column: NavigationSplitViewColumn, shouldUpdateSelectedColumn: Bool = true, presentationOptions: NavigationStackPresentationOptions? = nil, removeDestinationFromFlowClosure: RemoveDestinationFromFlowClosure? = nil) {
        DestinationsSupport.logger.log("Presenting View \(destination.type) in splitview column \(column).", level: .verbose)

        let currentColumnDestination = self.rootDestination(for: column)
        
        if shouldUpdateSelectedColumn {
            groupInternalState.currentChildDestination = destination
            // shows the column when the split view is collapsed, which has no effect when it's expanded. This doesn't use the binding, as setting it represents a column change from the user's navigation.
            updatePreferredCompactColumn(column: column)
        }
        
        // If the current Destination is a NavigationStack, add the presented Destination to it, otherwise replace the current View with the new one
        var isPushedOntoNavigationStack = false
        if let navDestination = currentColumnDestination as? any NavigatingViewDestinationable<DestinationType, ContentType, TabType> {
            addChild(childDestination: destination)
            let shouldAnimate = presentationOptions?.shouldAnimate ?? true
            navDestination.addChild(childDestination: destination, shouldAnimate: shouldAnimate)
            isPushedOntoNavigationStack = true
            
        } else if let currentColumnDestination {
            replaceChild(currentID: currentColumnDestination.id, with: destination, removeDestinationFromFlowClosure: removeDestinationFromFlowClosure)
        } else {
            addChild(childDestination: destination)
        }
        
        destination.prepareForPresentation()
                
        // A Destination pushed onto the column's NavigationStack is shown by the stack, so the column keeps showing the stack
        if !isPushedOntoNavigationStack {
            updateCurrentColumn(column, for: destination)
        }
        
        if let navDestination = destination as? any NavigatingViewDestinationable<DestinationType, ContentType, TabType> {
            registerNavigationClosures(for: navDestination)
        }
        
    }
    
    func updateChildren() {
        updateColumnViews(columns: destinationIDsForColumns)
    }
    
    func replaceChild(currentID: UUID, with newDestination: any Destinationable<DestinationType, ContentType, TabType>, removeDestinationFromFlowClosure: RemoveDestinationFromFlowClosure? = nil) {
        guard let newDestination = newDestination as? any ViewDestinationable<DestinationType, ContentType, TabType> else {
            let template = DestinationsSupport.errorMessage(for: .incompatibleType(message: ""))
            let message = String(format: template, "\(newDestination.self)")
            logError(error: DestinationsError.childDestinationNotFound(message: message))
            
            return
        }
        
        guard let currentIndex = groupInternalState.childDestinations.firstIndex(where: { $0.id == currentID }), let currentColumn = column(destinationID: currentID) else {
            let template = DestinationsSupport.errorMessage(for: .childDestinationNotFound(message: ""))
            let message = String(format: template, self.type.rawValue)
            logError(error: DestinationsError.childDestinationNotFound(message: message))
            
            return
        }
        
        guard groupInternalState.childDestinations.contains(where: { $0.id == newDestination.id}) == false else {
            DestinationsSupport.logger.log("Destination of type \(newDestination.type) was already in childDestinations, could not replace child \(currentID).", category: .error)
            return
        }

        DestinationsSupport.logger.log("Replacing NavigationSplitView destination with \(newDestination.type)", level: .verbose)
                
        groupInternalState.childDestinations.insert(newDestination, at: currentIndex)
        newDestination.setParentID(id: id)
        destinationIDsForColumns[currentColumn] = newDestination.id

        removeChild(identifier: currentID, removeDestinationFromFlowClosure: removeDestinationFromFlowClosure)
        
        groupInternalState.currentChildDestination = newDestination
        
        updateCurrentColumn(currentColumn, for: newDestination)
        
        if let navDestination = newDestination as? any NavigatingViewDestinationable<DestinationType, ContentType, TabType> {
            registerNavigationClosures(for: navDestination)
        } else {
            updateSplitView(destination: newDestination, for: currentColumn)
        }
    }
    
    func column(destinationID: UUID) -> NavigationSplitViewColumn? {
        return destinationIDsForColumns.first(where: { $0.value == destinationID })?.key
    }
    
    func rootDestination(for column: NavigationSplitViewColumn) -> (any ViewDestinationable<DestinationType, ContentType, TabType>)? {
        guard let destinationID = destinationIDsForColumns[column] else { return nil }
        
        return childForIdentifier(destinationIdentifier: destinationID) as? any ViewDestinationable<DestinationType, ContentType, TabType>
    }
    
    func currentDestination(for column: NavigationSplitViewColumn) -> (any ViewDestinationable<DestinationType, ContentType, TabType>)? {
        guard let destinationID = destinationIDsForColumns[column], let childDestination = childForIdentifier(destinationIdentifier: destinationID) as? any ViewDestinationable<DestinationType, ContentType, TabType> else { return nil }

        // If the top-level Destination is a NavigationStack, we need to return Destination of the current path element in its navigationPath. Otherwise, return the top-level Destination itself
        if let navDestination = childDestination as? any NavigatingViewDestinationable<DestinationType, ContentType, TabType>, let navigator = navDestination.navigator(), let lastID = navigator.currentPathElement(), let lastDestination = navDestination.childForIdentifier(destinationIdentifier: lastID) as? any ViewDestinationable<DestinationType, ContentType, TabType> {

            return lastDestination

        } else {
            return childDestination
        }
    }
    
    /// Updates multiple Destinations in the specified columns. This is used internally by Destinations.
    /// - Parameters:
    ///   - columns: An dictionary of Destination identifiers whose keys are column types.
    internal func updateColumnViews(columns: [NavigationSplitViewColumn: UUID]) {
        
        destinationIDsForColumns.removeAll()
        destinationIDsForColumns = columns
        
    }
    
    /// Updates the `ContainerView` used for a column's `View`. This is used internally by Destinations.
    ///
    /// The container reports when the column disappears from a collapsed split view so that the current Destination can be kept in sync. When the column's `View` changes we need to wrap it in a new `ContainerView`.
    /// - Parameters:
    ///   - destination: The Destination whose `View` should be contained.
    ///   - column: The column the `View` is shown in.
    /// - Returns: A container for the `View`.
    internal func updateColumnContainer(for destination: any ViewDestinationable<DestinationType, ContentType, TabType>, in column: NavigationSplitViewColumn) -> ContainerView<AnyView> {
        var container = ContainerView(view: AnyView(self.destinationView(for: destination)))
        container.disappearanceClosure = { [weak self] in
            // SwiftUI can rebuild a column which is about to be shown, such as after a Destination is presented in it, so a column disappearing only means the user went back from it when it's no longer the column to show. Going back updates the preferred compact column to an earlier column before the column disappears.
            guard let self, self.preferredCompactColumn.wrappedValue != column else { return }
            self.groupInternalState.columnDisappearedClosure?(column)
        }

        return container
    }

    /// Returns the column whose root Destination is, or whose NavigationStack contains, the specified Destination. This is used internally by Destinations.
    /// - Parameter destinationID: The identifier of the Destination to find.
    /// - Returns: A split view column type, if the Destination was found in a column.
    internal func column(containing destinationID: UUID) -> NavigationSplitViewColumn? {
        for (column, rootID) in destinationIDsForColumns {
            if rootID == destinationID {
                return column
            }
            if let navDestination = childForIdentifier(destinationIdentifier: rootID) as? any NavigatingViewDestinationable<DestinationType, ContentType, TabType>, navDestination.childForIdentifier(destinationIdentifier: destinationID) != nil {
                return column
            }
        }

        return nil
    }

    /// Returns whether a column comes before another one in the split view's column order. This is used internally by Destinations.
    /// - Parameters:
    ///   - column: The column to check.
    ///   - otherColumn: The column to compare with.
    /// - Returns: Whether `column` comes before `otherColumn`.
    internal func column(_ column: NavigationSplitViewColumn, isBefore otherColumn: NavigationSplitViewColumn) -> Bool {
        let columnOrder: [NavigationSplitViewColumn] = [.sidebar, .content, .detail]
        guard let index = columnOrder.firstIndex(of: column), let otherIndex = columnOrder.firstIndex(of: otherColumn) else { return false }

        return index < otherIndex
    }

    /// Returns the column before the specified one, which is shown when the user goes back from it in a collapsed split view. This is used internally by Destinations.
    /// - Parameter column: The column to go back from.
    /// - Returns: The previous column which has a Destination, if there is one.
    internal func column(before column: NavigationSplitViewColumn) -> NavigationSplitViewColumn? {
        let columnOrder: [NavigationSplitViewColumn] = [.sidebar, .content, .detail]
        guard let index = columnOrder.firstIndex(of: column) else { return nil }

        return columnOrder[..<index].last(where: { destinationIDsForColumns[$0] != nil })
    }
    
    /// Updates the specified column's current value with the supplied Destination.
    /// - Parameters:
    ///   - column: The column whose current column property should be updated.
    ///   - destination: The Destination to assign to the current column property.
    internal func updateCurrentColumn(_ column: NavigationSplitViewColumn, for destination: any ViewDestinationable<DestinationType, ContentType, TabType>) {
        switch column {
            case .sidebar:
                currentSidebar = updateColumnContainer(for: destination, in: .sidebar)
            case .content:
                currentContent = updateColumnContainer(for: destination, in: .content)
            case .detail:
                currentDetail = updateColumnContainer(for: destination, in: .detail)
            default:
                break
        }
    }

    /// A `ViewBuilder` method that returns a strongly-typed `View` associated with the specified Destiantion.
    /// - Parameter destination: The Destination whose `View` should be returned.
    /// - Returns: A strongly-typed `View` associated with the specified Destination.
    @ViewBuilder internal func destinationView(for destination: any ViewDestinationable<DestinationType, ContentType, TabType>) -> (some View)? {
        if let view = destination.currentView() {
            AnyView(view)
        }
    }
    
    /// Registers this object for feedback with an associated NavigatingViewDestinationable class. This is used internally by Destinations to make sure that this object updates properly when there are changes in the NavigationStack.
    /// - Parameter destination: A Destination with an associated NavigationStack.
    internal func registerNavigationClosures(for destination: any NavigatingViewDestinationable<DestinationType, ContentType, TabType>) {
        DestinationsSupport.logger.log("Registering navigation closures for \(destination.description)", level: .verbose)

        destination.assignChildRemovedClosure { [weak self] destinationID in

            self?.removeChild(identifier: destinationID, removeDestinationFromFlowClosure: nil)
        }

        destination.assignCurrentDestinationChangedClosure { [weak self, weak destination] destinationID in

            if let destinationID {
                self?.updateCurrentDestination(destinationID: destinationID)
            } else {
                self?.groupInternalState.currentChildDestination = destination
            }
        }
        
    }
    
    /// Updates the identifier of the top-level Destination shown for the specified column. This is used internally by Destinations.
    /// - Parameters:
    ///   - destination: The Destination to update the column with.
    ///   - column: The type of column to update.
    internal func updateSplitView(destination: any ViewDestinationable<DestinationType, ContentType, TabType>, for column: NavigationSplitViewColumn) {

        destinationIDsForColumns[column] = destination.id

        updateCurrentColumn(column, for: destination)
    }
}


