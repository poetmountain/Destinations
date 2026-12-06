//
//  ColorGroupsListProvider.swift
//  SplitViewSwiftUIExample
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import SwiftUI
import Destinations

struct ColorGroupsListProvider: ViewDestinationProviding, AppDestinationTypes {

    public typealias Destination = ColorGroupsListView.Destination

    public var presentationsData: [Destination.EventType: PresentationConfiguration] = [:]
    public var interactorsData: [Destination.EventType : any InteractorConfiguring<Destination.InteractorType>] = [:]

    public func buildDestination(destinationPresentations: AppDestinationConfigurations<Destination.EventType, DestinationType, ContentType, TabType>?, navigationPresentations: AppDestinationConfigurations<SystemNavigationType, DestinationType, ContentType, TabType>?, configuration: PresentationConfiguration, appFlow: some ViewFlowable<DestinationType, ContentType, TabType>) -> Destination? {

        let destination = Destination(destinationType: .colorGroups, destinationConfigurations: destinationPresentations, navigationConfigurations: navigationPresentations, parentDestination: configuration.parentDestinationID)

        let state = ColorGroupsListState(destination: destination)

        let listView = ColorGroupsListView(destination: destination, state: state)
        destination.assignAssociatedView(view: listView)

        let datasource = ColorGroupsDatasource()
        destination.assignInteractor(datasource, to: .colorGroups)

        return destination

    }

}
