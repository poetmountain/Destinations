//
//  BindableContainerView.swift
//  Destinations
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import SwiftUI

/// This `View` provides a way to display a `View` that is fed from an external binding. For instance, in Destinations it is used to wrap the content of the columns in `NavigationSplitViewDestinationInterfacing`-conforming views so that Destinations can present new views into each column.
@MainActor public struct BindableContainerView: View, Identifiable {

    /// A unique identifier.
    public var id = UUID()
    
    /// The SwiftUI `View` to contain.
    public var content: Binding<ContainerView<AnyView>>

    /// The horizontal size class, which is compact when a split view is collapsed into a single column.
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    
    /// An initializer.
    /// - Parameter content: A bindable container for a `View` to be displayed in this `View`.
    public init(content: Binding<ContainerView<AnyView>>) {
        self.content = content
    }
    
    public var body: some View {
        content.wrappedValue
        .id(content.wrappedValue.id)
        .onDisappear {
            // This view is used to wrap the content of the columns in `NavigationSplitViewDestinationInterfacing`-conforming views. In a collapsed split view only one column is visible, so a column disappearing tells Destinations which column the user went back from. This is a workaround for the fact that SwiftUI doesn't otherwise report going back from the root of a column's NavigationStack.
            guard horizontalSizeClass == .compact else { return }
            content.wrappedValue.disappearanceClosure?()
        }
    }
    
    nonisolated public static func == (lhs: BindableContainerView, rhs: BindableContainerView) -> Bool {
        lhs.id == rhs.id
    }
}
