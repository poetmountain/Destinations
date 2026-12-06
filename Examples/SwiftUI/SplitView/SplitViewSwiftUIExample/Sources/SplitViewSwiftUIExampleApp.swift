//
//  SplitViewSwiftUIExampleApp.swift
//  SplitViewSwiftUIExample
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import SwiftUI
import Destinations

@main
struct SplitViewSwiftUIExampleApp: App, AppDestinationTypes {

    @State var rootView: (any View)?
    
    @State var hasStartedAppFlow = false
    
    @State var appFlow: ViewFlow<DestinationType, TabType, ContentType>?
    
    @State private var startDestinationID: UUID = UUID()
    
    func buildAppFlow() -> ViewFlow<DestinationType, TabType, ContentType> {
        
        DestinationsSupport.logger.options.maximumOutputLevel = .verbose
        //DestinationsSupport.logger.shouldUseFileInfo = true
        //DestinationsSupport.logger.shouldUseMethodInfo = true

        let startingDestination = DestinationPresentation<DestinationType, AppContentType, TabType>(
            destinationType: .splitView,
            presentationType: .replaceCurrent,
            assistantType: .basic)

        // selecting a group of colors in the sidebar shows its shades in the content column
        let groupSelection = DestinationPresentation<DestinationType, AppContentType, TabType>(
            destinationType: .colorsList,
            presentationType: .splitView(column: SplitViewColumn(swiftUI: .content)),
            assistantType: .basic)

        // selecting a shade in the content column shows it in the detail column
        let colorSelection = DestinationPresentation<DestinationType, AppContentType, TabType>(
            destinationType: .colorDetail,
            presentationType: .splitView(column: SplitViewColumn(swiftUI: .detail)),
            assistantType: .basic)
 
        let splitViewProvider = SplitViewProvider(initialContent: [.sidebar: .colorGroups, .content: .colorsList, .detail: .colorDetail])
        
        let colorGroupsRetrieveAction = InteractorConfiguration<ColorGroupsListView.InteractorType, ColorGroupsDatasource>(
            interactorType: .colorGroups,
            actionType: .retrieve,
            assistantType: .basicAsync)
        
        let colorGroupsListProvider = ColorGroupsListProvider(presentationsData: [.group: groupSelection], interactorsData: [.retrieveInitialGroups: colorGroupsRetrieveAction])

        let colorsListProvider = ColorsListProvider(presentationsData: [.color: colorSelection])
        
        let colorDetailProvider = ColorDetailProvider()


        let providers: [RouteDestinationType: any ViewDestinationProviding] = [
            .splitView: splitViewProvider,
            .colorGroups: colorGroupsListProvider,
            .colorsList: colorsListProvider,
            .colorDetail: colorDetailProvider
        ]
        
        return ViewFlow<DestinationType, TabType, ContentType>(destinationProviders: providers, startingDestination: startingDestination)
    }
    
    
    var body: some Scene {
        WindowGroup {
            ZStack {
                if hasStartedAppFlow {
                    appFlow?.startingDestinationView()
                }
            }
            .onAppear(perform: {
                if (hasStartedAppFlow == false) {
                    self.appFlow = buildAppFlow()
                    self.appFlow?.start()
                    hasStartedAppFlow = true

                }
            })
        }
    }
    
}

extension ViewDestination: AppDestinationTypes {}
