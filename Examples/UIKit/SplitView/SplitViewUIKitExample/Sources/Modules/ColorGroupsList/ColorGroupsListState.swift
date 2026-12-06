//
//  ColorGroupsListState.swift
//  SplitViewUIKitExample
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import Foundation
import Destinations

@MainActor protocol ColorGroupsListStateModeling: StateModeling, AnyObject where Destination == ColorGroupsViewController.Destination {

    typealias EventType = ColorGroupsViewController.EventType
    typealias InteractorType = Destination.InteractorType
    typealias ContentType = Destination.ContentType

    var items: [ColorGroupViewModel] { get set }
}


@Observable
final class ColorGroupsListState: ColorGroupsListStateModeling {

    var destination: Destination?

    var items: [ColorGroupViewModel] = []

    init(destination: Destination? = nil) {
        self.destination = destination
    }

    func handleEvent(_ type: EventType, content: ContentType? = nil) {
        destination?.handleThrowable(closure: { [weak destination] in
            try destination?.performAction(for: type, content: content)
        })
    }

    func handleAsyncInteractorResult<Request>(result: Result<Request.ResultData, any Error>, for request: Request) async where Request : InteractorRequestConfiguring {
        switch result {
            case .success(let content):
                if case .colorGroups(models: let models) = content as? AppContentType {
                    items = models
                    destination?.controller?.updateItems(items: models)
                }
            case .failure(let error):
                destination?.logError(error: error)
        }
    }

    func prepareForPresentation() {
        // load the groups of colors from the datasource
        destination?.handleThrowable(closure: { [weak destination] in
            try destination?.performAction(for: .retrieveInitialGroups)
        })
    }
}
