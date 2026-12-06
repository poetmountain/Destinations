//
//  ColorGroupsListView.swift
//  SplitViewSwiftUIExample
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import SwiftUI
import Destinations

@Observable
final class ColorGroupsListInterfaceState: DestinationStateable, AppDestinationTypes {

    @AutoCaseIterable
    enum Events: EventTypeable {
        case group
        case retrieveInitialGroups

        var rawValue: String {
            switch self {
                case .group:
                    return "group"
                case .retrieveInitialGroups:
                    return "retrieveInitialGroups"
            }
        }

        static func == (lhs: Events, rhs: Events) -> Bool {
            return lhs.rawValue == rhs.rawValue
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(rawValue)
        }
    }

    enum InteractorType: InteractorTypeable {
        case colorGroups
    }

    typealias Destination = ViewDestination<ColorGroupsListView, Events, RouteDestinationType, AppContentType, AppTabType, InteractorType>

    var destination: Destination

    var stateModel: (any ColorGroupsListStateModeling)

    init(destination: Destination, state: (any ColorGroupsListStateModeling)) {
        self.destination = destination
        self.stateModel = state
    }
}

struct ColorGroupsListView: ViewDestinationInterfacing, AppDestinationTypes {

    typealias Destination = ColorGroupsListInterfaceState.Destination
    typealias EventType = ColorGroupsListInterfaceState.Events
    typealias InteractorType = ColorGroupsListInterfaceState.InteractorType

    @State public var destinationState: ColorGroupsListInterfaceState

    init(destination: Destination, state: (any ColorGroupsListStateModeling)) {
        self.destinationState = ColorGroupsListInterfaceState(destination: destination, state: state)
    }

    public var body: some View {
        List(stateModel.items, selection: $destinationState.stateModel.selectedItem) { item in
            Text(item.name)
        }
        .id(destination().id)
        .navigationTitle("Colors")
        .onChange(of: stateModel.selectedItem, { [weak stateModel = stateModel] (oldValue: UUID?, newValue: UUID?) in
            if let newValue, let stateModel, let item = stateModel.items.first(where: { $0.id == newValue }) {
                stateModel.handleEvent(.group, content: .colorGroup(model: item))
            }
        })
    }

}
