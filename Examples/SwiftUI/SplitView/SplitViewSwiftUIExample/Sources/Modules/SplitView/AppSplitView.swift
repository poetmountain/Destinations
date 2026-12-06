//
//  AppSplitView.swift
//  SplitViewSwiftUIExample
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import SwiftUI
import Destinations

struct AppSplitView: NavigationSplitViewDestinationInterfacing, AppDestinationTypes {

    enum Events: EventTypeable {
        public var rawValue: String {
            return ""
        }
    }

    typealias EventType = Events
    typealias DestinationType = RouteDestinationType
    typealias InteractorType = AppInteractorType
    typealias Destination = NavigationSplitViewDestination<Self, EventType, DestinationType, ContentType, TabType, InteractorType>

    @State public var destinationState: DestinationInterfaceState<Destination>

    init(destination: Destination) {
        self.destinationState = DestinationInterfaceState(destination: destination, state: DefaultDestinationState(destination: destination))
    }

    var body: some View {
        VStack {
            NavigationSplitView(columnVisibility: destinationState.destination.columnVisibility, preferredCompactColumn: destinationState.destination.preferredCompactColumn) {
                BindableContainerView(content: $destinationState.destination.currentSidebar)
            } content: {
                BindableContainerView(content: $destinationState.destination.currentContent)
            } detail: {
                BindableContainerView(content: $destinationState.destination.currentDetail)
            }
            

        }
    }

}
