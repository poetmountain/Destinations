//
//  ColorGroupsListState.swift
//  SplitViewSwiftUIExample
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import Foundation
import Destinations

@MainActor protocol ColorGroupsListStateModeling: StateModeling, AnyObject, Identifiable where Destination == ColorGroupsListView.Destination {

    typealias EventType = ColorGroupsListView.EventType
    typealias InteractorType = Destination.InteractorType
    typealias ContentType = Destination.ContentType

    var id: UUID { get }

    var items: [ColorGroupViewModel] { get set }

    var selectedItem: ColorGroupViewModel.ID? { get set }
}


@Observable
final class ColorGroupsListState: ColorGroupsListStateModeling {

    let id = UUID()

    var destination: Destination?

    var items: [ColorGroupViewModel] = []

    var selectedItem: ColorGroupViewModel.ID?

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
                }
            case .failure(let error):
                DestinationsSupport.logger.log("error \(error.localizedDescription)", category: .error)
        }
    }

    func prepareForPresentation() {
        destination?.handleThrowable(closure: { [weak destination] in
            try destination?.performAction(for: .retrieveInitialGroups)
        })
    }
}
