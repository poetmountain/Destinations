//
//  BaseViewController.swift
//  SplitViewUIKitExample
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit
import Destinations


enum GeneralAppEvents: EventTypeable {
    var rawValue: String {
        return ""
    }
}

public enum AppInteractorType: InteractorTypeable {
    case test
}

final class BaseViewController: UIViewController, ControllerDestinationInterfacing, AppDestinationTypes {
        
    enum Events: EventTypeable {
        var rawValue: String {
            return ""
        }
    }
    
    typealias PresentationConfiguration = DestinationPresentation<DestinationType, AppContentType, TabType>
    typealias EventType = Events
    typealias Destination = ControllerDestination<BaseViewController, EventType, DestinationType, ContentType, TabType, InteractorType>
        
    var destinationState: DestinationInterfaceState<Destination>
    
    var appFlow: ControllerFlow<DestinationType, TabType, ContentType>?
    
    init(destination: Destination) {
        self.destinationState = DestinationInterfaceState(destination: destination)
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func buildAppFlow() -> ControllerFlow<DestinationType, TabType, ContentType> {
                
        let startPath: [PresentationConfiguration] = [
            PresentationConfiguration(destinationType: .splitView, presentationType: .replaceCurrent, assistantType: .basic)
        ]
        let startingDestination = PresentationConfiguration(presentationType: .destinationPath(path: startPath), assistantType: .basic)

        // selecting a group of colors in the primary column shows its shades in the supplementary column
        let groupSelection = PresentationConfiguration(destinationType: .colorsList,
                                                       presentationType: .splitView(column: SplitViewColumn(uiKit: .supplementary)),
                                                       assistantType: .basic)

        // selecting a shade in the supplementary column shows it in the secondary column
        let colorSelection = PresentationConfiguration(destinationType: .colorDetail,
                                                       presentationType: .splitView(column: SplitViewColumn(uiKit: .secondary)),
                                                       assistantType: .basic)

 
        let startProvider = StartProvider()
        let splitViewProvider = SplitViewProvider(initialContent: [.primary: .colorGroups, .supplementary: .colorsList, .secondary: .colorDetail])
        
        let colorGroupsRetrieveAction = InteractorConfiguration<ColorGroupsViewController.InteractorType, ColorGroupsDatasource>(interactorType: .colorGroups, actionType: .retrieve, assistantType: .basicAsync)
        
        let colorGroupsListProvider = ColorGroupsListProvider(presentationsData: [.group: groupSelection], interactorsData: [.retrieveInitialGroups: colorGroupsRetrieveAction])
        let colorsListProvider = ColorsListProvider(presentationsData: [.color: colorSelection])
        let colorDetailProvider = ColorDetailProvider()

        let providers: [RouteDestinationType: any ControllerDestinationProviding] = [
            .start: startProvider,
            .splitView: splitViewProvider,
            .colorGroups: colorGroupsListProvider,
            .colorsList: colorsListProvider,
            .colorDetail: colorDetailProvider
        ]
        
        return ControllerFlow<DestinationType, TabType, ContentType>(destinationProviders: providers, startingDestination: startingDestination)
    }
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        appFlow = buildAppFlow()
        appFlow?.assignBaseController(self)
        appFlow?.start()

    }


}

