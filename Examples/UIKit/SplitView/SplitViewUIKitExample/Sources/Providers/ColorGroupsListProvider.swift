//
//  ColorGroupsListProvider.swift
//  SplitViewUIKitExample
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit
import Destinations

final class ColorGroupsListProvider: ControllerDestinationProviding, AppDestinationTypes {

    public typealias Destination = ColorGroupsViewController.Destination
    public typealias EventType = ColorGroupsViewController.EventType
    public typealias InteractorType = ColorGroupsViewController.InteractorType

    public var presentationsData: [EventType: DestinationPresentation<DestinationType, ContentType, TabType>] = [:]
    public var interactorsData: [EventType : any InteractorConfiguring<InteractorType>] = [:]

    init(presentationsData: [EventType: DestinationPresentation<DestinationType, ContentType, TabType>]? = nil, interactorsData: [EventType: any InteractorConfiguring<InteractorType>]? = nil) {
        if let presentationsData {
            self.presentationsData = presentationsData
        }
        if let interactorsData {
            self.interactorsData = interactorsData
        }
    }

    public func buildDestination(destinationPresentations: AppDestinationConfigurations<Destination.EventType, DestinationType, ContentType, TabType>?, navigationPresentations: AppDestinationConfigurations<SystemNavigationType, DestinationType, ContentType, TabType>?, configuration: DestinationPresentation<DestinationType, ContentType, TabType>, appFlow: some ControllerFlowable<DestinationType, ContentType, TabType>) -> Destination? {

        let destination = Destination(destinationType: .colorGroups, destinationConfigurations: destinationPresentations, navigationConfigurations: navigationPresentations, parentDestination: configuration.parentDestinationID)

        let state = ColorGroupsListState(destination: destination)

        let controller = ColorGroupsViewController(destination: destination, state: state)
        destination.assignAssociatedController(controller: controller)

        let datasource = ColorGroupsDatasource()
        destination.assignInteractor(datasource, to: .colorGroups)

        return destination

    }

}
