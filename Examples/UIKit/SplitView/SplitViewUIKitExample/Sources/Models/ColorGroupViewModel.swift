//
//  ColorGroupViewModel.swift
//  SplitViewUIKitExample
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import Foundation

/// A group of similar colors, such as shades of red.
public struct ColorGroupViewModel: Sendable, Hashable, Identifiable {

    public var id: UUID = UUID()
    let name: String
    let colors: [ColorViewModel]

    init(name: String, colors: [ColorViewModel]) {
        self.name = name
        self.colors = colors
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
