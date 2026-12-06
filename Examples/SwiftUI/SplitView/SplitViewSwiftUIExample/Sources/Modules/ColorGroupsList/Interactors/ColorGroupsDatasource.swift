//
//  ColorGroupsDatasource.swift
//  SplitViewSwiftUIExample
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit
import Destinations

struct ColorGroupsRequest: InteractorRequestConfiguring {

    enum ActionType: InteractorRequestActionTypeable {
        case retrieve
    }

    typealias RequestContentType = AppContentType
    typealias ResultData = AppContentType
    typealias Item = ColorGroupViewModel

    let action: ActionType

    init(action: ActionType) {
        self.action = action
    }
}


actor ColorGroupsDatasource: AsyncInteractable {

    typealias Request = ColorGroupsRequest
    typealias Item = Request.Item

    /// The groups of colors which this datasource provides.
    static let groups: [ColorGroupViewModel] = [
        ColorGroupViewModel(name: "Reds", colors: [
            ColorViewModel(color: UIColor(red: 1.0, green: 0.0, blue: 0.0, alpha: 1.0), name: "Red"),
            ColorViewModel(color: UIColor(red: 0.86, green: 0.08, blue: 0.24, alpha: 1.0), name: "Crimson"),
            ColorViewModel(color: UIColor(red: 0.98, green: 0.5, blue: 0.45, alpha: 1.0), name: "Salmon"),
            ColorViewModel(color: UIColor(red: 0.5, green: 0.0, blue: 0.0, alpha: 1.0), name: "Maroon")
        ]),
        ColorGroupViewModel(name: "Greens", colors: [
            ColorViewModel(color: UIColor(red: 0.0, green: 0.8, blue: 0.0, alpha: 1.0), name: "Green"),
            ColorViewModel(color: UIColor(red: 0.6, green: 0.98, blue: 0.6, alpha: 1.0), name: "Mint"),
            ColorViewModel(color: UIColor(red: 0.5, green: 0.5, blue: 0.0, alpha: 1.0), name: "Olive"),
            ColorViewModel(color: UIColor(red: 0.13, green: 0.55, blue: 0.13, alpha: 1.0), name: "Forest")
        ]),
        ColorGroupViewModel(name: "Blues", colors: [
            ColorViewModel(color: UIColor(red: 0.0, green: 0.0, blue: 1.0, alpha: 1.0), name: "Blue"),
            ColorViewModel(color: UIColor(red: 0.53, green: 0.81, blue: 0.92, alpha: 1.0), name: "Sky"),
            ColorViewModel(color: UIColor(red: 0.0, green: 0.5, blue: 0.5, alpha: 1.0), name: "Teal"),
            ColorViewModel(color: UIColor(red: 0.0, green: 0.0, blue: 0.5, alpha: 1.0), name: "Navy")
        ])
    ]

    var items: [Item] = []

    func perform(request: Request) async -> Result<ColorGroupsRequest.ResultData, Error> {

        switch request.action {
            case .retrieve:
                return retrieveGroups()
        }
    }

    func retrieveGroups() -> Result<AppContentType, Error> {
        items = Self.groups

        return .success(.colorGroups(models: items))
    }

}
