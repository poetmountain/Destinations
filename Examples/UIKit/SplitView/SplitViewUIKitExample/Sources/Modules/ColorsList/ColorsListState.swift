//
//  ColorsListState.swift
//  SplitViewUIKitExample
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import Foundation
import Destinations

@MainActor protocol ColorsListStateModeling: StateModeling, AnyObject where Destination == ColorsViewController.Destination {

    typealias EventType = ColorsViewController.EventType
    typealias InteractorType = Destination.InteractorType
    typealias ContentType = Destination.ContentType

    /// The name of the group of colors being shown.
    var title: String { get }

    var items: [ColorViewModel] { get set }
}


@Observable
final class ColorsListState: ColorsListStateModeling {

    var destination: Destination?

    let title: String

    var items: [ColorViewModel] = []

    init(destination: Destination? = nil, colorGroup: ColorGroupViewModel? = nil) {
        self.destination = destination
        self.title = colorGroup?.name ?? ""
        self.items = colorGroup?.colors ?? []
    }

    func handleEvent(_ type: EventType, content: ContentType? = nil) {
        destination?.handleThrowable(closure: { [weak destination] in
            try destination?.performAction(for: type, content: content)
        })
    }
}
