//
//  SwiftUIContainerController.swift
//  Destinations
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit

/// A controller that serves as a container for a SwiftUI `View`.
public final class SwiftUIContainerController<Content: SwiftUIHostedInterfacing>: UIViewController, SwiftUIContainerInterfacing {
        
    public typealias InteractorType = Content.InteractorType
    public typealias EventType = Content.EventType
    public typealias DestinationType = Content.DestinationType
    public typealias ContentType = Content.ContentType
    public typealias TabType = Content.TabType
    public typealias StateModel = DefaultDestinationState<Destination>

    public typealias DestinationState = SwiftUIHostingState<Content, EventType, DestinationType, ContentType, TabType, InteractorType>
    
    
    public typealias Destination = SwiftUIContainerDestination<Content, EventType, DestinationType, ContentType, TabType, InteractorType>

    
    /// The Destination associated with the contained SwiftUI `View`.
    public var destinationState: SwiftUIHostingState<Content, EventType, DestinationType, ContentType, TabType, InteractorType> {
        get {
            return adapter.view.hostingState
        }
        
        set {
            
        }
    }
    

    /// The SwiftUI `View` contained by this controller.
    public var swiftUIView: Content {
        return adapter.view
    }
    
    /// The adapter which holds the associated SwiftUI `View` and presents it in a `UIHostingController`.
    public var adapter: SwiftUIAdapter<Content>
    
    /// The initializer.
    /// - Parameter adapter: The adapter which holds the associated SwiftUI `View` and presents it in a `UIHostingController`.
    public init(adapter: SwiftUIAdapter<Content>) {
        self.adapter = adapter
        
        super.init(nibName: nil, bundle: nil)
        
        self.adapter.parentController = self
        
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    public override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    func setupUI() {
        self.attach(viewController: adapter.hostingController)

        // The hosting controller's preferred content size follows the SwiftUI content, so that this controller is notified when the content's size changes.
        adapter.hostingController.sizingOptions = [.intrinsicContentSize, .preferredContentSize]
    }

    // Xcode 27.0 has the same Swift version as Xcode 27.1, but its SDK lacks this iOS 27.1 property, so Xcode 27.0 isn't supported
    #if compiler(>=6.4)
    /// The hosting controller of the SwiftUI content determines the vertical bar behavior, so that the content can opt out of the vertical bar with the `toolbarVerticalBehavior(_:)` modifier.
    @available(iOS 27.1, *)
    public override var childForPreferredVerticalBarBehavior: UIViewController? {
        adapter.hostingController
    }
    #endif

    public override func preferredContentSizeDidChange(forChildContentContainer container: any UIContentContainer) {
        super.preferredContentSizeDidChange(forChildContentContainer: container)

        // When this controller is presented in a sheet with a fits content detent, the sheet is resized to fit the SwiftUI content's new size.
        if container === adapter.hostingController {
            destination().invalidateFitsContentDetent()
        }
    }

    public func cleanupResources() {
        adapter.cleanupResources()
    }
}
