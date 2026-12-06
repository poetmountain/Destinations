//
//  AppTabView.swift
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import SwiftUI
import Destinations

enum TabSelections: EventTypeable {
    case back
    
    public var rawValue: String {
        switch self {
            case .back:
                return "back"
        }
    }
}

struct AppTabView: TabBarViewDestinationInterfacing, DestinationTypes {
        
    enum Events: EventTypeable {
        public var rawValue: String {
            return ""
        }
    }
    
    typealias EventType = Events
    typealias Destination = TabViewDestination<Self, EventType, DestinationType, ContentType, TabType, InteractorType>
        
    @State public var destinationState: DestinationInterfaceState<Destination>


    init(destination: Destination) {
        let state = DefaultDestinationState(destination: destination)
        self.destinationState = DestinationInterfaceState(destination: destination, state: state)
    }
    
    
    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $destinationState.destination.selectedTab) {
                ForEach(destinationState.destination.activeTabs, id: \.self) { tab in
                    Tab(tab.type.tabName, systemImage: tab.type.imageName, value: tab) {
                        buildView(for: tab)
                    }
                }
            }
            // the tabs can display as a sidebar, such as on iPad or the inner display of iPhone Duo
            .tabViewStyle(.sidebarAdaptable)
            .modifier(SidebarTabBarPlacementModifier())
        }
    }
    
    
    @ViewBuilder func buildView(for tab: TabModel<TabType>) -> (some View)? {

        if let tabDestination = destination().rootDestination(for: tab.type), let view = tabDestination.currentView() {
            AnyView(view)
            .id(tabDestination.id)
        }

    }

}


/// Prefers the sidebar on platforms where a tab view shows either a tab bar or a sidebar, such as the inner display of iPhone Duo.
private struct SidebarTabBarPlacementModifier: ViewModifier {
    func body(content: Content) -> some View {
        #if compiler(>=6.4)
        if #available(iOS 27.0, *) {
            content.defaultTabBarPlacement(.sidebar)
        } else {
            content
        }
        #else
        content
        #endif
    }
}
