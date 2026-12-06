//
//  ActionConfiguration.swift
//  Destinations
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import Foundation

/// An object which configures and builds an ``Action`` in an ``ActionSequence``. These configuration objects should be used in conjunction with an ``ActionSequenceConfiguration`` object, representing either a single sequence step, or a group of actions defined by an ``ActionSequenceGroupConfiguration`` object.
public struct ActionConfiguration<InteractorType: InteractorTypeable, ContentType: ContentTypeable, Interactor: AbstractInteractable>: ActionConfiguring {

    public typealias ActionType = Interactor.Request.ActionType

    public let interactorType: InteractorType?
    public let actionType: ActionType
    public let assistant: InteractorAssistantType
    public var outputConduit: (any ActionSequenceConduiting<ContentType>)?
    public let identifier: (any ActionIdentifying)?
    public let shouldEndParentTaskOnFailure: Bool
    public let shouldSaveResult: Bool

    /// An optional result transformer for an action sequence step whose assistant is ``InteractorAssistantType/custom(_:)``. If assigned, this transformer converts the Interactor's `Request.ResultData` into this step's `ContentType` in place of the custom assistant's own ``AsyncInteractorAssisting/resultTransformer`` property. Use it when one step needs a different transformation than the assistant's own.
    ///
    /// Custom assistants which overrides the ``AsyncInteractorAssisting/resolveAsyncRequest(destination:actionType:content:resultTransformer:)`` method should apply it with `ContentTransformerWrapper`'s `transform(result:)` method.
    ///
    /// For the built-in assistants, use the ``InteractorAssistantType/transformer(request:result:)`` assistant type to transform content types instead. See ``ContentTransformable`` for more information.
    public let resultTransformer: (any ContentTransformable<Interactor.Request.ResultData, ContentType>)?

    public init(interactorType: InteractorType, action: ActionType, assistant: InteractorAssistantType, identifier: (any ActionIdentifying)?, shouldEndParentTaskOnFailure: Bool? = nil, shouldSaveResult: Bool? = nil, resultTransformer: (any ContentTransformable<Interactor.Request.ResultData, ContentType>)? = nil) {
        self.interactorType = interactorType
        self.actionType = action
        self.assistant = assistant
        self.identifier = identifier
        self.shouldEndParentTaskOnFailure = shouldEndParentTaskOnFailure ?? false
        self.shouldSaveResult = shouldSaveResult ?? true
        self.resultTransformer = resultTransformer
    }

    public func buildAssistant() throws -> any AsyncInteractorAssisting<InteractorType, ContentType> {

        switch assistant {
            case .basic:
                // basic assistants are non-async, and as such aren't supported in ActionSequences
                let template = DestinationsSupport.errorMessage(for: .unsupportedInteractorAssistantType(message: ""))
                let message = String(format: template, "\(actionType)")
                throw DestinationsError.unsupportedInteractorAssistantType(message: message)

            case .basicAsync:
                guard let interactorType else {
                    let template = DestinationsSupport.errorMessage(for: .missingInteractorType(message: ""))
                    let message = String(format: template)
                    throw DestinationsError.missingInteractorType(message: message)
                }
                // .basicAsync casts the Interactor's raw result directly to ContentType, so it only works when the two types are the same, unless a resultTransformer is supplied to transform them. The mismatch is caught here rather than letting it fail later inside the step's actual request.
                guard resultTransformer != nil || Interactor.Request.ResultData.self == ContentType.self else {
                    let template = DestinationsSupport.errorMessage(for: .unsupportedInteractorAssistantType(message: ""))
                    let message = String(format: template, "\(actionType)")
                    throw DestinationsError.unsupportedInteractorAssistantType(message: message)
                }
                return DefaultAsyncInteractorAssistant<InteractorType, Interactor.Request, ContentType>(interactorType: interactorType)

            case .custom(let customAssistant):
                guard let customAssistant = customAssistant as? any AsyncInteractorAssisting<InteractorType, ContentType> else {
                    let template = DestinationsSupport.errorMessage(for: .missingInterfaceActionAssistant(message: ""))
                    let message = String(format: template, "\(actionType)")
                    throw DestinationsError.missingInterfaceActionAssistant(message: message)
                }
                return customAssistant

            case .transformer(let request, let result):
                guard let interactorType else {
                    let template = DestinationsSupport.errorMessage(for: .missingInteractorType(message: ""))
                    let message = String(format: template)
                    throw DestinationsError.missingInteractorType(message: message)
                }

                var typedResult: (any ContentTransformable<Interactor.Request.ResultData, ContentType>)?
                if let result {
                    typedResult = result as? any ContentTransformable<Interactor.Request.ResultData, ContentType>
                    guard typedResult != nil else {
                        let template = DestinationsSupport.errorMessage(for: .unsupportedInteractorAssistantType(message: ""))
                        let message = String(format: template, "\(actionType)")
                        throw DestinationsError.unsupportedInteractorAssistantType(message: message)
                    }
                } else {
                    // No result transformer supplied: same ResultData/ContentType match requirement as .basicAsync, unless this step's own `resultTransformer` will transform them instead
                    guard resultTransformer != nil || Interactor.Request.ResultData.self == ContentType.self else {
                        let template = DestinationsSupport.errorMessage(for: .unsupportedInteractorAssistantType(message: ""))
                        let message = String(format: template, "\(actionType)")
                        throw DestinationsError.unsupportedInteractorAssistantType(message: message)
                    }
                }

                var typedRequest: (any ContentTransformable<ContentType, Interactor.Request.RequestContentType>)?
                if let request {
                    typedRequest = request as? any ContentTransformable<ContentType, Interactor.Request.RequestContentType>
                    guard typedRequest != nil else {
                        let template = DestinationsSupport.errorMessage(for: .unsupportedInteractorAssistantType(message: ""))
                        let message = String(format: template, "\(actionType)")
                        throw DestinationsError.unsupportedInteractorAssistantType(message: message)
                    }
                }

                return DefaultAsyncInteractorAssistant<InteractorType, Interactor.Request, ContentType>(interactorType: interactorType, inputTransformer: typedRequest, outputTransformer: typedResult)
        }
    }

    /// Builds a runnable sequence step from this configuration, constructing the interactor assistant the step will use to make its request. Building the assistant here allows access to the concrete Interactor type, which is erased at the sequence level.
    /// - Parameter resultHandler: The object which should handle the results of the step's interactor request.
    /// - Returns: A `Result` containing the step, or a failure if the configured assistant is incompatible with this configuration's types.
    public func buildAction(resultHandler: any InteractorResultHandling<InteractorType, ContentType>) throws -> any ActionPerformable<ContentType> {
        let interactorAssistant = try buildAssistant()
        let erasedResultTransformer = resultTransformer.map { ContentTransformerWrapper($0) }
        return Action(actionType: actionType, identifier: identifier, assistant: interactorAssistant, resultHandler: resultHandler, outputConduit: outputConduit, shouldEndParentTaskOnFailure: shouldEndParentTaskOnFailure, shouldSaveResult: shouldSaveResult, resultTransformer: erasedResultTransformer)
    }
}
