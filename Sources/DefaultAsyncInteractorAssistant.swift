//
//  DefaultAsyncInteractorAssistant.swift
//  Destinations
//
//  Copyright © 2025 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import Foundation

/// A default assistant to be used to configure async interactor actions. This assistant passes along the given action type and optional content along with the request to the Interactor. If the incoming content is the same type as the Request's `RequestContentType`, it is also passed to the request's ``InteractorRequestConfiguring/init(action:content:)`` initializer, otherwise no content is passed in.
///
/// If the Interactor's `Request.RequestContentType`/`Request.ResultData` differ from `ContentType`, supply `inputTransformer`/`outputTransformer` to convert them instead of relying on the direct cast. This is the mechanism that backs ``InteractorAssistantType/transformer(request:result:)``.
public struct DefaultAsyncInteractorAssistant<InteractorType: InteractorTypeable, Request: InteractorRequestConfiguring, ContentType: ContentTypeable>: AsyncInteractorAssisting {

    public let interactorType: InteractorType

    public var requestMethod: InteractorRequestMethod = .async

    /// Converts `ContentType` into `Request.RequestContentType` before a request is made. When `nil`, a direct cast is attempted instead, which succeeds when the two types are the same.
    private let inputTransformer: (any ContentTransformable<ContentType, Request.RequestContentType>)?

    /// Converts `Request.ResultData` into `ContentType` after a request completes. When `nil`, a direct cast is attempted instead, which succeeds when the two types are the same.
    public let resultTransformer: (any ContentTransformable<Request.ResultData, ContentType>)?

    public init(interactorType: InteractorType, inputTransformer: (any ContentTransformable<ContentType, Request.RequestContentType>)? = nil, outputTransformer: (any ContentTransformable<Request.ResultData, ContentType>)? = nil) {
        self.interactorType = interactorType
        self.inputTransformer = inputTransformer
        self.resultTransformer = outputTransformer
    }

    public func handleAsyncRequest<Destination>(destination: Destination, actionType: Request.ActionType, content: ContentType?) async where Destination : Destinationable, InteractorType == Destination.InteractorType {

        let typedContent = typedRequestContent(from: content)
        let request = Request(action: actionType, content: typedContent)
        let result = await destination.performRequest(interactor: interactorType, request: request)
        await destination.handleAsyncInteractorResult(result: result, for: request)

    }

    public func asyncRequest<Destination>(destination: Destination, actionType: Request.ActionType, content: ContentType?) async -> Result<Request.ResultData, any Error> where Destination : InteractorResultHandling, InteractorType == Destination.InteractorType {

        let typedContent = typedRequestContent(from: content)
        let request = Request(action: actionType, content: typedContent)
        return await destination.performRequest(interactor: interactorType, request: request)

    }

    private func typedRequestContent(from content: ContentType?) -> Request.RequestContentType? {
        guard let content else { return nil }

        if let inputTransformer, let transformed = try? inputTransformer.transform(input: content) {
            return transformed
        }

        return content as? Request.RequestContentType
    }

    #if swift(>=6.1)
    public func asyncRequest<Interactor: AsyncInteractable>(interactor: Interactor, actionType: Request.ActionType, content: ContentType?) async -> Result<Request.ResultData, Error> where Interactor.Request == Request {

        let typedContent = typedRequestContent(from: content)
        let request = Request(action: actionType, content: typedContent)
        return await interactor.perform(request: request)

    }
    #else
    // Prior to Swift 6.1, `AsyncInteractable.ResultData` is a standalone associated type rather than being defined as `Request.ResultData`, so `Interactor.Request == Request` doesn't imply the two match.
    public func asyncRequest<Interactor: AsyncInteractable>(interactor: Interactor, actionType: Request.ActionType, content: ContentType?) async -> Result<Request.ResultData, Error> where Interactor.Request == Request, Interactor.ResultData == Request.ResultData {

        let typedContent = typedRequestContent(from: content)
        let request = Request(action: actionType, content: typedContent)
        return await interactor.perform(request: request)

    }
    #endif

}
