//
//  SplitViewProvider.swift
//  SplitViewUIKitExample
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit
import Destinations


final class SplitViewProvider: ControllerDestinationProviding, AppDestinationTypes {
    
    public typealias Destination = SplitViewControllerDestination<EventType, DestinationType, ContentType, TabType, InteractorType>
    public typealias EventType = StartViewController.EventType
    public typealias InteractorType = AppInteractorType
    
    public var presentationsData: [EventType: DestinationPresentation<DestinationType, AppContentType, TabType>] = [:]
    public var interactorsData: [EventType: any InteractorConfiguring<InteractorType>] = [:]
    
    var initialContent: [UISplitViewController.Column: RouteDestinationType]
    
    init(initialContent: [UISplitViewController.Column: RouteDestinationType], presentationsData: [EventType: DestinationPresentation<DestinationType, AppContentType, TabType>]? = nil, interactorsData: [EventType: any InteractorConfiguring<InteractorType>]? = nil) {
        self.initialContent = initialContent
        
        if let presentationsData {
            self.presentationsData = presentationsData
        }
        if let interactorsData {
            self.interactorsData = interactorsData
        }
    }
    
    public func buildDestination(destinationPresentations: AppDestinationConfigurations<Destination.EventType, DestinationType, ContentType, TabType>?, navigationPresentations: AppDestinationConfigurations<SystemNavigationType, DestinationType, ContentType, TabType>?, configuration: DestinationPresentation<DestinationType, AppContentType, TabType>, appFlow: some ControllerFlowable<DestinationType, ContentType, TabType>) -> Destination? {
                
        var destinationsForColumns: [UISplitViewController.Column: any ControllerDestinationable<DestinationType, ContentType, TabType>] = [:]
        
        // create initial content for each column, which starts with the first group of colors and its first color
        let initialGroup = ColorGroupsDatasource.groups.first
        var childDestinations: [any ControllerDestinationable] = []
        for (column, contentType) in initialContent {
            let splitViewConfiguration = configuration.copy()
            splitViewConfiguration.destinationType = contentType
            if contentType == .colorsList, let initialGroup {
                splitViewConfiguration.contentType = .colorGroup(model: initialGroup)
            } else if contentType == .colorDetail, let initialColor = initialGroup?.colors.first {
                splitViewConfiguration.contentType = .color(model: initialColor)
            }
            
            if let destination = appFlow.buildDestination(for: splitViewConfiguration) {
                destinationsForColumns[column] = destination
                childDestinations.append(destination)
            }
        }
        
        let splitViewDestination = SplitViewControllerDestination<EventType, DestinationType, ContentType, TabType, InteractorType>(type: DestinationType.splitView, destinationsForColumns: destinationsForColumns, destinationConfigurations: destinationPresentations, navigationConfigurations: navigationPresentations)

        let splitViewController = SplitViewController(destination: splitViewDestination, style: .tripleColumn)
        splitViewController.preferredDisplayMode = .twoBesideSecondary
        splitViewDestination.assignAssociatedController(controller: splitViewController)

        return splitViewDestination
        
    }
    
}
