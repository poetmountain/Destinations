//
//  DestinationPresentation.swift
//  Destinations
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

#if canImport(UIKit)
import UIKit
#endif

#if canImport(SwiftUI)
import SwiftUI
#endif

///  This is a model used to configure how a Destination is presented or removed. It contains information such as the type of Destination to present, the type of presentation to be made, and the type of content to pass along. They are typically associated with a particular ``InterfaceAction`` and used to trigger a new presentation when a user interaction is made with the current UI.
///
///  Destinations has several built-in presentation types which `DestinationPresentation` supports to enable native SwiftUI and UIKit UI navigation, as well as more complex or custom behavior.
///
///  * `navigationStack(type: NavigationPresentationType)` This presentation type will add and present a Destination in a navigation stack such as a `UINavigationController` or SwiftUI's `NavigationStack`.
///  * `tabBar(tab: TabType)` This presentation type will present a Destination in the specified tab of a tab bar component, such as a `UITabBarController` or SwiftUI's `TabView`. If no `destinationType` is present in the `DestinationPresentation` model, the specified tab will simply be selected, becoming the active tab within the interface.
///  * `splitView(column: SplitViewColumn)` This presentation type will present a Destination in a column of a split view interface, such as a `UISplitViewController` or SwiftUI's `NavigationSplitView`.
///  * `addToCurrent` This presentation type adds a Destination as a child of the currently-presented Destination. Note that this type only works with UIKit and utilizes `UIViewController`'s `addChild` method.
///  * `replaceRoot` This presentation type removes all Destinations that are currently presented and adds a new root Destination. This is useful in use cases such as a user signing out, where you need to remove all the current UI and present a new screen.
///  * `replaceCurrent` This presentation type replaces the currently-presented Destination with a new Destination in system UI components which allow that.
///  * `sheet(type: SheetPresentationType, options: SheetPresentationOptions?)` This presentation type presents (or dismisses) a Destination in a sheet. The `options` parameter allows you to customize how the sheet is presented, configuring SwiftUI-specific options with a `ViewSheetPresentationOptions` model and UIKit-specific options with a `ControllerSheetPresentationOptions` model.
///  * `destinationPath(path: [DestinationPresentation])` This presentation type presents a path of multiple Destination objects, useful for providing deep linking functionality or building complex state with one event. This presentation could be used for instance to rebuild a navigation stack when resuming a user's state.
///  * `custom(presentation: CustomPresentation<DestinationPresentation>)` This presentation type enables you to present a custom presentation of a Destination. It can be used to support the presentation of custom UI, as well as system components which Destinations does not directly support. The `presentation` parameter allows you to use a `CustomPresentation` model with specialized closures to provide whatever functionality you need.
@MainActor public final class DestinationPresentation<DestinationType: RoutableDestinations, ContentType: ContentTypeable, TabType: TabTypeable> {
    
    /// An enum which defines all routable Destinations in the app.
    public typealias DestinationType = DestinationType
    /// An enum which defines the types of content that are able to be sent through Destinations.
    public typealias ContentType = ContentType
    /// An enum which defines types of tabs in a tab bar.
    public typealias TabType = TabType

    /// A ``DestinationPresentationType`` configured for this configuration object.
    public typealias PresentationType = DestinationPresentationType<DestinationType, ContentType, TabType>

    
    /// A unique identifier.
    public let id = UUID()
    
    /// An enum representing the type of Destination to be presented.
    public var destinationType: DestinationType?
    
    /// An enum type representing the way this Destination should be presented.
    public var presentationType: PresentationType
    
    /// An enum type representing the content to be used with this presentation.
    public var contentType: ContentType?
    
    /// An enum representing the type of action used with this presentation.
    public var actionType: DestinationActionType
        
    /// The unique identifier of the target of this presentation, if one exists.
    public var actionTargetID: UUID?

    /// The type of `InterfaceAction` assistant to be used to configure this presentation.
    public var assistantType: ActionAssistantType
    
    /// The unique identifier of the currently presented Destination.
    public var currentDestinationID: UUID?

    /// The unique identifier of the parent of the Destination to be presented.
    public var parentDestinationID: UUID?
    
    /// The ``DestinationPathNavigating`` object associated with the Destination to be presented.
    public weak var navigator: (any DestinationPathNavigating)?
    
    /// An options model that configures how a Destination is presented within a navigation stack, either for SwiftUI's `NavigationStack` or UIKit's `UINavigationController`. This includes the ability to disable the system animation when the Destination is presented.
    public var navigationStackOptions: NavigationStackPresentationOptions?

#if canImport(SwiftUI)
    /// A reference to a ``TabBarViewDestinationable`` object, should one currently exist in the UI hierarchy.
    public weak var tabBarDestination: (any TabBarViewDestinationable<DestinationType, ContentType, TabType>)?
#endif
    
#if canImport(UIKit)
    /// A reference to a ``TabBarControllerDestinationable`` object, should one currently exist in the UI hierarchy.
    public weak var tabBarControllerDestination: (any TabBarControllerDestinationable<DestinationType, ContentType, TabType>)?
#endif
    
    /// A Boolean which determines whether the presentation's completion closure, referenced in the ``completionClosure`` property, should be delayed. The default value of this property is `false`.
    ///
    /// - Important: This property doesn't prevent the completion closure from running when the presentation itself completes, so setting it to `true` causes the closure to run a second time when the `View` disappears.
    public var shouldDelayCompletionActivation: Bool = false
    
    /// A Boolean which determines whether the Destination configured by this presentation should become the current one within the `Flowable` and `GroupedDestinationable` objects which manage it. Custom classes which conform to one of these protocols should handle this property appropriately. The default value of this property is `true`.
    ///
    /// The Destinations protocols and classes which handle UINavigationControllers/NavigationStacks and UITabController/TabBars ignore this property. Custom classes which conform to one of these protocols should handle this property appropriately, though generally speaking if a Destination is added to a `GroupedDestinationable` object, it would be a good user experience for that Destination to become the focus. This may vary based on how your custom group's children are displayed to the user.
    ///
    /// - Important: Setting this property to `false` can have side effects on the presentation of future Destinations within `GroupedDestinationable` objects whose placement depends on the location of a previous Destination. For example, if you present a Destination in a non-active child of a  `GroupedDestinationable` object with this property set to `false`, then present another Destination with a `presentationType` of `navigationStack`, depending on how you handle this property the Destination may not be put into the same child of the group because the active child will be different than if this property had been `true`. To overcome this, you would need to use a `presentationType` on the second presentation that targets the same child directly.
    public var shouldSetDestinationAsCurrent: Bool = true
    
    /// Determines whether the `NavigationStack` has already removed the Destination from its path, such as from the system back button or the edge swipe gesture. When `true`, a `goBack` navigation runs its bookkeeping without changing the path.
    var isNavigationPathAlreadyUpdated: Bool = false
        
    /// A completion closure which should be run upon completion of the presentation of the Destination.
    public var completionClosure: ((Bool) -> Void)?
    
    public var removalClosure: (() -> Void)?

    /// Initializer.
    /// - Parameters:
    ///   - destinationType: The type of Destination to present.
    ///   - presentationType: The type of Destination presentation.
    ///   - contentType: The type of content.
    ///   - actionType: The type of presentation action.
    ///   - actionTargetID: The target identifier for the presentation action.
    ///   - assistantType: The type of assistant for the presentation.
    ///   - currentDestinationID: The identifier of the currently presented Destination.
    ///   - parentDestinationID: The identifier of the parent of the current Destination.
    ///   - navigator: The ``DestinationPathNavigating`` object associated with the Destination to be presented.
    ///   - shouldDelayCompletionActivation: Determines whether the activation of the presentation's completion closure, referenced in the ``completionClosure`` property, should be delayed.
    ///   - completionClosure: A completion closure which should be run upon completion of the presentation of the Destination.
    public init(destinationType: DestinationType? = nil, presentationType: PresentationType, contentType: ContentType? = nil, actionType: DestinationActionType = .presentation, actionTargetID: UUID? = nil, assistantType: ActionAssistantType, currentDestinationID: UUID? = nil, parentDestinationID: UUID? = nil, navigator: (any DestinationPathNavigating)? = nil, navigationStackOptions: NavigationStackPresentationOptions? = nil, shouldDelayCompletionActivation: Bool? = false, completionClosure: ( (Bool) -> Void)? = nil) {
        self.destinationType = destinationType
        self.presentationType = presentationType
        self.contentType = contentType
        self.actionType = actionType
        self.actionTargetID = actionTargetID
        self.assistantType = assistantType
        self.currentDestinationID = currentDestinationID
        self.parentDestinationID = parentDestinationID
        self.navigator = navigator
        self.navigationStackOptions = navigationStackOptions
        
        self.completionClosure = completionClosure
        
        if let shouldDelayCompletionActivation {
            self.shouldDelayCompletionActivation = shouldDelayCompletionActivation
        }
    }
    
    
    public func copy() -> DestinationPresentation<DestinationType, ContentType, TabType> {
        return DestinationPresentation<DestinationType, ContentType, TabType>(
            destinationType: self.destinationType,
            presentationType: self.presentationType,
            contentType: self.contentType,
            actionType: self.actionType,
            actionTargetID: self.actionTargetID,
            assistantType: self.assistantType,
            currentDestinationID: self.currentDestinationID,
            parentDestinationID: self.parentDestinationID,
            navigator: self.navigator,
            navigationStackOptions: self.navigationStackOptions,
            shouldDelayCompletionActivation: self.shouldDelayCompletionActivation,
            completionClosure: self.completionClosure)
    }
    
#if canImport(SwiftUI)
    
    /// Handles the presentation of a SwiftUI-based Destination.
    /// - Parameters:
    ///   - destinationToPresent: The ``ViewDestinationable`` Destination to present.
    ///   - currentDestination: A ``ViewDestinationable`` object, representing the currently presented Destination.
    ///   - parentOfCurrentDestination: A ``ViewDestinationable`` object, representing the parent of the current Destination.
    ///   - removeDestinationClosure: An optional closure to the run when the Destination is removed from the UI hierarchy.
    @MainActor public func handlePresentation(destinationToPresent: (any ViewDestinationable<DestinationType, ContentType, TabType>)? = nil, currentDestination: (any ViewDestinationable<DestinationType, ContentType, TabType>)?, parentOfCurrentDestination: (any ViewDestinationable)?, removeDestinationClosure: RemoveDestinationFromFlowClosure?)  {
        
        switch presentationType {
            case .navigationStack(type: let navigationType):
                
                var navigationDestination: (any NavigatingViewDestinationable<DestinationType, ContentType, TabType>)?
                
                if let navDestination = currentDestination as? any NavigatingViewDestinationable<DestinationType, ContentType, TabType> {
                    navigationDestination = navDestination
                } else if let navDestination = parentOfCurrentDestination as? any NavigatingViewDestinationable<DestinationType, ContentType, TabType> {
                    navigationDestination = navDestination
                }
                
                if let navigationDestination {
                    switch navigationType {
                        case .present:
                            if let destinationToPresent {
                                navigationDestination.addChild(childDestination: destinationToPresent, shouldSetDestinationAsCurrent: shouldSetDestinationAsCurrent, shouldAnimate: navigationStackOptions?.shouldAnimate)
                                completionClosure?(true)
                            } else {
                                completionClosure?(false)
                            }
                        case .goBack:
                            if !isNavigationPathAlreadyUpdated {
                                navigationDestination.navigateBackInStack(previousPresentationID: id)
                            }
                            completionClosure?(true)

                    }
                    
                } else if let navigationDestination = destinationToPresent as? any NavigatingViewDestinationable<DestinationType, ContentType, TabType> {
                    switch navigationType {
                        case .present:
                            completionClosure?(false)
                        case .goBack:
                            navigationDestination.navigateBackInStack(previousPresentationID: id)
                            completionClosure?(true)
                    }

                } else {
                    completionClosure?(false)
                }

                
            case .splitView(column: let columnModel):
                if let destinationToPresent, let splitViewDestination = currentDestination as? any NavigationSplitViewDestinationable<DestinationType, ContentType, TabType>, let column = columnModel.swiftUI {
                    splitViewDestination.presentDestination(destination: destinationToPresent, in: column, removeDestinationFromFlowClosure: removeDestinationClosure)
                    completionClosure?(true)

                }  else {
                    completionClosure?(false)
                }
        
                
            case .tabBar(tab: let tab):

                if let tabBarDestination {
                    do {
                        if let destinationToPresent {
                            try tabBarDestination.presentDestination(destination: destinationToPresent, in: tab, shouldUpdateSelectedTab: true, presentationOptions: navigationStackOptions, removeDestinationFromFlowClosure: removeDestinationClosure)
                        } else {
                            // there's no specified Destination so we should just switch tabs
                            try tabBarDestination.updateSelectedTab(type: tab)
                        }
                        completionClosure?(true)
                    } catch {
                        DestinationsSupport.logger.log("\(error)")
                        completionClosure?(false)
                    }
                    
                } else {
                    completionClosure?(false)
                }
            
            case .addToCurrent:
                completionClosure?(false)
                
                
            case .replaceCurrent:
                
                if let currentDestination, let groupedDestination = parentOfCurrentDestination as? any GroupedViewDestinationable<DestinationType, ContentType, TabType> {
                    if let destinationToPresent {
                        groupedDestination.replaceChild(currentID: currentDestination.id, with: destinationToPresent, removeDestinationFromFlowClosure: removeDestinationClosure)

                        completionClosure?(true)

                    } else {
                        completionClosure?(false)
                    }

                } else {
                    completionClosure?(true)
                }
            
            case .replaceRoot:
                if let currentDestination, let navDestination = parentOfCurrentDestination as? any GroupedViewDestinationable<DestinationType, ContentType, TabType> {
                    if let destinationToPresent {
                        navDestination.replaceChild(currentID: currentDestination.id, with: destinationToPresent, removeDestinationFromFlowClosure: removeDestinationClosure)
                        
                        completionClosure?(true)
                    }
                } else {
                    completionClosure?(true)
                }
                
            case .moveToNearest:
                completionClosure?(true)
                
            case .sheet(type: .present, options: let options):

                if let destinationToPresent, let view = destinationToPresent.currentView(), let currentDestination = currentDestination {

                    let container = ContainerView(view: AnyView(view))

                    let sheet = Sheet(destinationID: destinationToPresent.id, view: container, options: options?.swiftUI)
                    let isPresenting = currentDestination.presentSheet(sheet: sheet)
 
                    completionClosure?(isPresenting)
                    
                } else {
                    completionClosure?(false)
                }
            case .sheet(type: .dismiss, options: _):
                if let parentOfCurrentDestination {
                    parentOfCurrentDestination.dismissSheet()
                    completionClosure?(true)
                } else {
                    completionClosure?(false)
                }
                
            case .destinationPath(path: _):
                completionClosure?(true)
                
            case .custom(presentation: let presentation):
                guard let presentationClosure = presentation.swiftUI else {
                    completionClosure?(false)
                    return
                }
                presentationClosure(destinationToPresent, currentDestination, parentOfCurrentDestination, completionClosure)
        }
        
    }
#endif
    
#if canImport(UIKit)
    
    /// Handles the presentation of a UIKit-based Destination.
    /// - Parameters:
    ///   - destinationToPresent: The ``ControllerDestinationable`` Destination to present.
    ///   - rootController: A ``ControllerDestinationInterfacing`` object representing the root of the UI hierarchy.
    ///   - currentDestination: A ``ControllerDestinationable`` object, representing the currently presented Destination.
    ///   - parentOfCurrentDestination: A ``ControllerDestinationable`` object, representing the parent of the current Destination.
    ///   - removeDestinationClosure: An optional closure to the run when the Destination is removed from the UI hierarchy.
    ///   - presentationDelegate: An optional delegate assigned to a popover's presentation controller before the popover is presented, which is notified when the user dismisses the popover.
    public func handlePresentation(destinationToPresent: (any ControllerDestinationable<DestinationType, ContentType, TabType>)? = nil, rootController: (any ControllerDestinationInterfacing)? = nil, currentDestination: (any ControllerDestinationable)? = nil, parentOfCurrentDestination: (any ControllerDestinationable)? = nil, removeDestinationClosure: RemoveDestinationFromFlowClosure? = nil, presentationDelegate: (any UIAdaptivePresentationControllerDelegate)? = nil) {
        
        switch presentationType {
        case .navigationStack(type: let navigationType):
                
            switch navigationType {
                case .present:
                    if let destinationToPresent {
                        if let navController = currentDestination as? any NavigatingControllerDestinationable<DestinationType, ContentType, TabType> {
                            navController.addChild(childDestination: destinationToPresent, shouldSetDestinationAsCurrent: shouldSetDestinationAsCurrent, shouldAnimate: navigationStackOptions?.shouldAnimate)
                            completionClosure?(true)
                            
                        } else if let navDestination = parentOfCurrentDestination as? any NavigatingControllerDestinationable<DestinationType, ContentType, TabType>{
                
                            navDestination.addChild(childDestination: destinationToPresent, shouldSetDestinationAsCurrent: shouldSetDestinationAsCurrent, shouldAnimate: navigationStackOptions?.shouldAnimate)
                            
                            completionClosure?(true)
                            
                        } else if let navController = rootController as? UINavigationController, let newController = destinationToPresent.currentController() {
                            let shouldAnimate = navigationStackOptions?.shouldAnimate ?? true
                            navController.pushViewController(newController, animated: shouldAnimate)
                            completionClosure?(true)
                            
                        } else {
                            completionClosure?(false)
                        }
                        
                    } else if let swiftUIContainer = currentDestination as? any SwiftUIContainerDestinationable<DestinationType, ContentType, TabType> {
                        swiftUIContainer.presentDestination(presentation: self)
                        
                    } else if let swiftUIContainer = parentOfCurrentDestination as? any SwiftUIContainerDestinationable<DestinationType, ContentType, TabType> {
                        swiftUIContainer.presentDestination(presentation: self)
                        
                    } else {
                        completionClosure?(false)
                    }
                    
                case .goBack:
                    
                    if let navDestination = parentOfCurrentDestination as? any NavigatingControllerDestinationable<DestinationType, ContentType, TabType>, let currentDestination {
                        let shouldAnimate = navigationStackOptions?.shouldAnimate ?? true
                        navDestination.currentController()?.popViewController(animated: shouldAnimate)
                        navDestination.removeChild(identifier: currentDestination.id, removeDestinationFromFlowClosure: nil)
                        completionClosure?(true)
                        
                    } else if let navController = rootController as? UINavigationController, currentDestination != nil {
                        let shouldAnimate = navigationStackOptions?.shouldAnimate ?? true
                        navController.popViewController(animated: shouldAnimate)
                        completionClosure?(true)
                        
                    } else {
                        completionClosure?(false)
                    }
                    
            }
            
                
        case .splitView(let columnModel):
            if let splitViewDestination = currentDestination as? any SplitViewControllerDestinationable<DestinationType, ContentType, TabType>, let column = columnModel.uiKit {
                
                // only pass the presentation to a SwiftUI container in the column if it contains a NavigationStack, otherwise the column's Destination is replaced
                if let swiftUIContainer = splitViewDestination.currentDestination(for: column) as? any SwiftUIContainerDestinationable<DestinationType, ContentType, TabType>, let currentViewDestination = swiftUIContainer.viewFlow?.activeDestinations.last as? any ViewDestinationable, swiftUIContainer.viewFlow?.findNavigatorInViewHierarchy(searchDestination: currentViewDestination) != nil {
                    swiftUIContainer.presentDestination(presentation: self)
                    splitViewDestination.showColumnIfCollapsed(column)
                    completionClosure?(true)

                } else if let destinationToPresent {
                    splitViewDestination.presentDestination(destination: destinationToPresent, in: column, removeDestinationFromFlowClosure: removeDestinationClosure)
                    completionClosure?(true)

                } else {
                    completionClosure?(false)
                }
                

            } else {
                completionClosure?(false)
            }
                
                
        case .tabBar(let tab):
            if let tabBarControllerDestination {
                    do {
                        if let destinationToPresent {
                            try tabBarControllerDestination.presentDestination(destination: destinationToPresent, in: tab, shouldUpdateSelectedTab: true, presentationOptions: navigationStackOptions, removeDestinationFromFlowClosure: removeDestinationClosure)
                        } else {
                            // there's no specified Destination so we should just switch tabs
                            try tabBarControllerDestination.updateSelectedTab(type: tab)
                        }
                        completionClosure?(true)

                    } catch {
                        DestinationsSupport.logger.log("\(error)")
                        completionClosure?(false)
                    }

                
            } else {
                completionClosure?(false)
            }
                
        case .addToCurrent:
                if let currentDestination, let currentController = currentDestination.currentController(), let destinationToPresent, let newController = destinationToPresent.currentController() {
                    currentController.attach(viewController: newController)

                    destinationToPresent.setParentID(id: currentDestination.id)
                    
                    completionClosure?(true)
                } else {
                    completionClosure?(false)
                }
                
        case .replaceCurrent:
                guard let destinationToPresent, let rootController, let newController = destinationToPresent.currentController() else {
                    completionClosure?(false)
                    return
                }

                if let currentDestination, let currentController = currentDestination.currentController() {
                    let parent = currentController.parent
                    
                    if let navController = parent as? UINavigationController {
                        navController.replaceLastController(with: newController)
                        removeDestinationClosure?(currentDestination.id)
                        
                    } else {
                        parent?.detach(viewController: currentController)
                        parent?.attach(viewController: newController)
                        removeDestinationClosure?(currentDestination.id)
                    }
                    
                } else if let currentDestination, let groupedDestination = parentOfCurrentDestination as? any GroupedControllerDestinationable<DestinationType, ContentType, TabType> {
                    let currentID = currentDestination.id
                    groupedDestination.replaceChild(currentID: currentID, with: destinationToPresent, removeDestinationFromFlowClosure: removeDestinationClosure)
                    
                } else {
                    rootController.attach(viewController: newController)
                }
                
                completionClosure?(true)
               
        case .replaceRoot:
                guard let destinationToPresent, destinationToPresent.currentController() != nil, rootController != nil else {
                    completionClosure?(false)
                    return
                }
                
                completionClosure?(true)
                
        case .moveToNearest:
            completionClosure?(true)
                
        case .sheet(type: .present, options: let options):
            guard let destinationToPresent, let presentingController = currentDestination?.currentController(), let sheetController = destinationToPresent.currentController() else {
                completionClosure?(false)
                return
            }
                            
            if let options = options?.uiKit {
                // The presentation style, transition style, and transitioning delegate are set before the sheet presentation controller is accessed. Accessing it creates the presentation controller with the controller's current presentation style, and changes after that have no effect until the controller is presented again.
                if let presentationStyle = options.presentationStyle {
                    sheetController.modalPresentationStyle = presentationStyle
                }
                if let transitionStyle = options.transitionStyle {
                    sheetController.modalTransitionStyle = transitionStyle
                }
                sheetController.transitioningDelegate = options.transitionDelegate

                if let configurationClosure = options.configurationClosure, let presentationController = sheetController.sheetPresentationController {
                    configurationClosure(presentationController)
                }

                if let popoverConfigurationClosure = options.popoverConfigurationClosure, let popoverController = sheetController.popoverPresentationController {
                    popoverConfigurationClosure(popoverController, presentingController)
                }
            }

            // UIKit throws an exception when a popover without an anchor is presented, so a popover without one is centered over the presenting controller's view without an arrow.
            if let popoverController = sheetController.popoverPresentationController, popoverController.sourceView == nil, popoverController.sourceItem == nil, popoverController.barButtonItem == nil, let presentingView = presentingController.viewIfLoaded {
                popoverController.sourceView = presentingView
                popoverController.sourceRect = CGRect(x: presentingView.bounds.midX, y: presentingView.bounds.midY, width: 0, height: 0)
                popoverController.permittedArrowDirections = []
                DestinationsSupport.logger.log("The popover for \(String(describing: type(of: sheetController))) has no anchor, so it was centered over the presenting controller's view. Set an anchor in the popoverConfigurationClosure of its ControllerSheetPresentationOptions.", category: .error, level: .warning)
            }

            // In iOS 26 and later, a popover's default background doesn't match content with an opaque background, which leaves its arrow a different color than the content. Unless the popover configuration closure set a background color, the popover's background matches the content's.
            if let popoverController = sheetController.popoverPresentationController, popoverController.backgroundColor == nil {
                sheetController.loadViewIfNeeded()
                popoverController.backgroundColor = sheetController.viewIfLoaded?.backgroundColor
            }

            // A popover's delegate is assigned before the popover is presented, unless the popover configuration closure assigned one. A popover which adapts to a sheet in a compact size class, such as on iPhone, only reports the user's dismissal of the sheet to a delegate it had when it was presented.
            if let popoverController = sheetController.popoverPresentationController, popoverController.delegate == nil, let presentationDelegate {
                (popoverController as UIPresentationController).delegate = presentationDelegate
            }
            
            let isAnimated: Bool = options?.uiKit?.isAnimated ?? true
            
            presentingController.present(sheetController, animated: isAnimated) {
                self.completionClosure?(true)
            }
                
        case .sheet(type: .dismiss, options: let options):

            guard let currentController = currentDestination?.currentController() else {
                completionClosure?(false)
                return
            }

            let options = options?.uiKit

            if let presentationStyle = options?.presentationStyle {
                currentController.modalPresentationStyle = presentationStyle
            }
            if let transitionStyle = options?.transitionStyle {
                currentController.modalTransitionStyle = transitionStyle
            }
            currentController.transitioningDelegate = options?.transitionDelegate

            let isAnimated: Bool = options?.isAnimated ?? true
            currentController.dismiss(animated: isAnimated) {
                self.completionClosure?(true)
            }
                
                
        case .destinationPath(path: _):
            completionClosure?(true)
                
        case .custom(presentation: let presentation):
            guard let presentationClosure = presentation.uiKit else {
                completionClosure?(false)
                return
            }
            presentationClosure(destinationToPresent, rootController, currentDestination, parentOfCurrentDestination, completionClosure)

        }
        
    }
#endif
    
}

extension DestinationPresentation: Hashable, Equatable {
    nonisolated public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    nonisolated public static func == (lhs: DestinationPresentation, rhs: DestinationPresentation) -> Bool {
        return (lhs.id == rhs.id)
    }
}
