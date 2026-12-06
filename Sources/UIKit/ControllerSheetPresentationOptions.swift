//
//  ControllerSheetPresentationOptions.swift
//  Destinations
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit

/// A closure used for configuring a `UISheetPresentationController` before the sheet is presented.
public typealias SheetPresentationControllerConfigurationClosure = (_ presentationController: UISheetPresentationController) -> Void

/// A closure used for configuring a `UIPopoverPresentationController` before a popover is presented. The `presentingController` is the view controller which presents the popover, which can be used to find the popover's anchor.
public typealias PopoverPresentationControllerConfigurationClosure = (_ presentationController: UIPopoverPresentationController, _ presentingController: UIViewController) -> Void

/// A model providing configuration options for UIKit sheet presentations.
public struct ControllerSheetPresentationOptions {
    
    /// Used to set the `UIModalPresentationStyle` of a presented controller.
    public var presentationStyle: UIModalPresentationStyle?
    
    /// Used to set the `UIModalTransitionStyle` of a presented controller.
    public var transitionStyle: UIModalTransitionStyle?
    
    /// Provides a `UIViewControllerTransitioningDelegate` object to be used for custom presentation transitions.
    ///
    /// - Note: This holds a weak reference to the delegate object, so you should save a reference to this object until the transition is complete.
    public weak var transitionDelegate: UIViewControllerTransitioningDelegate?
    
    /// Used to determine whether the sheet controller should be animated when being presented.
    public var isAnimated: Bool = true
    
    /// A closure used for configuring a `UISheetPresentationController` before the sheet is presented. Note that this closure is only called when the presentation style utilizes a `UISheetPresentationController`, and not for styles like `.fullScreen` or `.custom`.
    public var configurationClosure: SheetPresentationControllerConfigurationClosure?

    /// A closure used for configuring a `UIPopoverPresentationController` before a popover is presented. This closure is only called when the `presentationStyle` is `.popover`. Use it to set the popover's anchor with its `sourceView`, `sourceItem`, or `barButtonItem` properties. The closure's `presentingController` parameter can be used to find the anchor view. To configure the sheet that a popover adapts to in compact size classes, use the presentation controller's `adaptiveSheetPresentationController` property. Unless a `backgroundColor` is set here, the popover's background color is set to the background color of the presented controller's view, so that the popover's arrow matches its content.
    ///
    /// - Important: UIKit requires a popover to have an anchor. If none is set, the popover is centered over the presenting controller's view without an arrow, and a warning is logged.
    public var popoverConfigurationClosure: PopoverPresentationControllerConfigurationClosure?
    
    /// The initializer.
    /// - Parameters:
    ///   - presentationStyle: Sets the `UIModalPresentationStyle` of a presented controller.
    ///   - transitionStyle: Sets the `UIModalTransitionStyle` of a presented controller.
    ///   - transitionDelegate: Provides a `UIViewControllerTransitioningDelegate` object to be used for custom presentation transitions.
    ///   - isAnimated: Determines whether the sheet controller should be animated when being presented.
    ///   - configurationClosure: A closure used for configuring a `UISheetPresentationController` before the sheet is presented.
    ///   - popoverConfigurationClosure: A closure used for configuring a `UIPopoverPresentationController` before a popover is presented, when the `presentationStyle` is `.popover`.
    public init(presentationStyle: UIModalPresentationStyle? = nil, transitionStyle: UIModalTransitionStyle? = nil, transitionDelegate: UIViewControllerTransitioningDelegate? = nil, isAnimated: Bool? = nil, configurationClosure: SheetPresentationControllerConfigurationClosure? = nil, popoverConfigurationClosure: PopoverPresentationControllerConfigurationClosure? = nil) {
        self.presentationStyle = presentationStyle
        self.transitionStyle = transitionStyle
        self.transitionDelegate = transitionDelegate
        if let isAnimated {
            self.isAnimated = isAnimated
        }
        self.configurationClosure = configurationClosure
        self.popoverConfigurationClosure = popoverConfigurationClosure
    }
}
