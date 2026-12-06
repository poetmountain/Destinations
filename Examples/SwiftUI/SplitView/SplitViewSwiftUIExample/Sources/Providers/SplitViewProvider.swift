//
//  SplitViewProvider.swift
//  SplitViewSwiftUIExample
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import SwiftUI
import Destinations


struct SplitViewProvider: ViewDestinationProviding, AppDestinationTypes {
    
    public typealias Destination = AppSplitView.Destination
    typealias EventType = AppSplitView.EventType
    
    public var presentationsData: [Destination.EventType: DestinationPresentation<DestinationType, AppContentType, TabType>] = [:]
    public var interactorsData: [Destination.EventType : any InteractorConfiguring<Destination.InteractorType>] = [:]
    
    var initialContent: [NavigationSplitViewColumn: RouteDestinationType]
    
    public func buildDestination(destinationPresentations: AppDestinationConfigurations<Destination.EventType, DestinationType, ContentType, TabType>?, navigationPresentations: AppDestinationConfigurations<SystemNavigationType, DestinationType, ContentType, TabType>?, configuration: DestinationPresentation<DestinationType, AppContentType, TabType>, appFlow: some ViewFlowable<DestinationType, ContentType, TabType>) -> Destination? {
                
        var destinationsForColumns: [NavigationSplitViewColumn: any ViewDestinationable<DestinationType, ContentType, TabType>] = [:]
        
        // create initial content for each column, which starts with the first group of colors and its first color
        let initialGroup = ColorGroupsDatasource.groups.first
        for (column, destinationType) in initialContent {
            let columnConfiguration = configuration.copy()
            columnConfiguration.destinationType = destinationType
            if destinationType == .colorsList, let initialGroup {
                columnConfiguration.contentType = .colorGroup(model: initialGroup)
            } else if destinationType == .colorDetail, let initialColor = initialGroup?.colors.first {
                columnConfiguration.contentType = .color(model: initialColor)
            }
            
            if let destination = appFlow.buildDestination(for: columnConfiguration) {
                destinationsForColumns[column] = destination
            }
        }
        
        let splitViewDestination = Destination(destinationType: DestinationType.splitView, destinationsForColumns: destinationsForColumns, columnVisibility: .all, destinationConfigurations: destinationPresentations, parentDestinationID: configuration.parentDestinationID)

        let splitView = AppSplitView(destination: splitViewDestination)
        splitViewDestination.assignAssociatedView(view: splitView)
        
        return splitViewDestination
        
    }
    

}
