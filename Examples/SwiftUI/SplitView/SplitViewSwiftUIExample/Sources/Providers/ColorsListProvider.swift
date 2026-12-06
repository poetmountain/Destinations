//
//  ColorsListProvider.swift
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import SwiftUI
import Destinations

struct ColorsListProvider: ViewDestinationProviding, AppDestinationTypes {
    
    public typealias Destination = ColorsListView.Destination

    public var presentationsData: [Destination.EventType: PresentationConfiguration] = [:]
    public var interactorsData: [Destination.EventType : any InteractorConfiguring<Destination.InteractorType>] = [:]
    
    public func buildDestination(destinationPresentations: AppDestinationConfigurations<Destination.EventType, DestinationType, ContentType, TabType>?, navigationPresentations: AppDestinationConfigurations<SystemNavigationType, DestinationType, ContentType, TabType>?, configuration: PresentationConfiguration, appFlow: some ViewFlowable<DestinationType, ContentType, TabType>) -> Destination? {
        
        let destination = Destination(destinationType: .colorsList, destinationConfigurations: destinationPresentations, navigationConfigurations: navigationPresentations, parentDestination: configuration.parentDestinationID)

        // the shades of the group selected in the sidebar
        var colorGroup: ColorGroupViewModel?
        if let contentType = configuration.contentType, case let .colorGroup(model) = contentType {
            colorGroup = model
        }

        let state = ColorsListState(destination: destination, colorGroup: colorGroup)

        let listView = ColorsListView(destination: destination, state: state)
        destination.assignAssociatedView(view: listView)

        return destination
        
    }
    

}
