//
//  RouteDestinationType.swift
//  SplitViewUIKitExample
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit
import Destinations

enum AppContentType: ContentTypeable {
    
    case color(model: ColorViewModel)
    case colorGroup(model: ColorGroupViewModel)
    case colorGroups(models: [ColorGroupViewModel])
    case colorGroupsRequest(request: ColorGroupsRequest)
    
    var rawValue: String {
        switch self {
            case .color:
                return "color"
            case .colorGroup:
                return "colorGroup"
            case .colorGroups:
                return "colorGroups"
            case .colorGroupsRequest:
                return "colorGroupsRequest"
        }
    }
}

extension AppContentType: Equatable {
    public static func == (lhs: AppContentType, rhs: AppContentType) -> Bool {
        return (lhs.rawValue == rhs.rawValue)
    }
}

public enum RouteDestinationType: String, RoutableDestinations {
    
    public var id: String { rawValue }

    case start
    case splitView
    case colorGroups
    case colorsList
    case colorDetail
}

extension RouteDestinationType: Equatable {
    public static func == (lhs: RouteDestinationType, rhs: RouteDestinationType) -> Bool {
        return (lhs.rawValue == rhs.rawValue)
    }
}

extension RouteDestinationType: CustomStringConvertible {
    public var description : String {
        return self.rawValue
    }
}

