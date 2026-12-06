//
//  SheetContentHeightTests.swift
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import Testing
import SwiftUI
@testable import Destinations

@MainActor struct SheetContentHeightTests {

    // MARK: - fitsContent detent

    @Test func fitsContent_detent_is_distinct_from_system_detents() {
        #expect(PresentationDetent.fitsContent == .fitsContent)
        #expect(PresentationDetent.fitsContent != .medium)
        #expect(PresentationDetent.fitsContent != .large)
    }

    // MARK: - ViewSheetPresentationOptions

    @Test func options_store_detents_without_a_presentation_mode() {
        let options = ViewSheetPresentationOptions(presentationDetents: [.fitsContent])

        #expect(options.presentationDetents == [.fitsContent])
        #expect(options.presentationMode == .sheet)
    }

    @Test func options_contentAlignment_defaults_to_center() {
        let options = ViewSheetPresentationOptions()

        #expect(options.contentAlignment == .center)
    }

    @Test func options_store_contentAlignment() {
        let options = ViewSheetPresentationOptions(contentAlignment: .top)

        #expect(options.contentAlignment == .top)
    }

    @available(iOS 18.0, *)
    @Test func options_with_presentation_sizing_store_other_options() {
        let options = ViewSheetPresentationOptions(presentationMode: .sheet, presentationDetents: [.fitsContent, .large], initialDetent: .fitsContent, contentInteractionMode: .scrolls, backgroundInteractionMode: .enabled, contentAlignment: .top, presentationSizing: .form)

        #expect(options.presentationMode == .sheet)
        #expect(options.presentationDetents == [.fitsContent, .large])
        #expect(options.initialDetent == .fitsContent)
        #expect(options.contentAlignment == .top)
    }

    #if swift(>=6.4)
    @available(iOS 27.0, *)
    @Test func options_with_presentation_placement_store_other_options() {
        let options = ViewSheetPresentationOptions(presentationMode: .sheet, presentationDetents: [.fitsContent, .large], initialDetent: .fitsContent, contentInteractionMode: .scrolls, backgroundInteractionMode: .enabled, contentAlignment: .top, presentationSizing: .fitted, presentationPlacement: .trailing)

        #expect(options.presentationMode == .sheet)
        #expect(options.presentationDetents == [.fitsContent, .large])
        #expect(options.initialDetent == .fitsContent)
        #expect(options.contentAlignment == .top)
    }
    #endif

    // MARK: - SheetPresentation

    @Test func sheetPresentation_applies_and_resets_sheet_options() {
        let presentation = SheetPresentation()
        let options = ViewSheetPresentationOptions(presentationMode: .sheet, presentationDetents: [.fitsContent, .large], contentAlignment: .top)
        let sheet = Sheet(destinationID: UUID(), view: ContainerView(view: AnyView(EmptyView())), options: options)

        presentation.updateSheet(sheet)

        #expect(presentation.presentationDetents == [.fitsContent, .large])
        #expect(presentation.contentAlignment == .top)
        #expect(presentation.shouldPresentSheet)

        presentation.removeCurrentSheet()

        #expect(presentation.presentationDetents.isEmpty)
        #expect(presentation.contentAlignment == .center)
        #expect(!presentation.shouldPresentSheet)
    }

    @Test func sheetPresentation_resets_detents_when_updated_sheet_options_have_none() {
        let presentation = SheetPresentation()
        let firstOptions = ViewSheetPresentationOptions(presentationDetents: [.fitsContent, .large])
        let firstSheet = Sheet(destinationID: UUID(), view: ContainerView(view: AnyView(EmptyView())), options: firstOptions)

        presentation.updateSheet(firstSheet)

        #expect(presentation.presentationDetents == [.fitsContent, .large])

        // Replacing the sheet with one whose options don't specify detents shouldn't keep the previous sheet's detents.
        let secondSheet = Sheet(destinationID: UUID(), view: ContainerView(view: AnyView(EmptyView())), options: ViewSheetPresentationOptions())

        presentation.updateSheet(secondSheet)

        #expect(presentation.presentationDetents.isEmpty)
    }

    @Test func sheetPresentation_applies_and_resets_selected_detent() {
        let presentation = SheetPresentation()
        let options = ViewSheetPresentationOptions(presentationDetents: [.fitsContent, .medium, .large], initialDetent: .fitsContent)
        let sheet = Sheet(destinationID: UUID(), view: ContainerView(view: AnyView(EmptyView())), options: options)

        presentation.updateSheet(sheet)

        #expect(presentation.selectedDetent == .fitsContent)

        presentation.removeCurrentSheet()

        #expect(presentation.selectedDetent == nil)
    }

    @Test func sheetPresentation_ignores_initial_detent_which_is_not_one_of_the_detents() {
        let presentation = SheetPresentation()
        // The initializer asserts that the initial detent is one of the detents, so the invalid initial detent is set afterwards to test the validation which happens when the sheet is presented.
        var options = ViewSheetPresentationOptions(presentationDetents: [.medium, .large])
        options.initialDetent = .fitsContent
        let sheet = Sheet(destinationID: UUID(), view: ContainerView(view: AnyView(EmptyView())), options: options)

        presentation.updateSheet(sheet)

        #expect(presentation.presentationDetents == [.medium, .large])
        #expect(presentation.selectedDetent == nil)
    }

    @Test func sheetPresentation_resets_selected_detent_when_updated_sheet_options_have_none() {
        let presentation = SheetPresentation()
        let firstOptions = ViewSheetPresentationOptions(presentationDetents: [.medium, .large], initialDetent: .large)
        let firstSheet = Sheet(destinationID: UUID(), view: ContainerView(view: AnyView(EmptyView())), options: firstOptions)

        presentation.updateSheet(firstSheet)

        #expect(presentation.selectedDetent == .large)

        // Replacing the sheet with one whose options don't specify an initial detent stops tracking the selection.
        let secondSheet = Sheet(destinationID: UUID(), view: ContainerView(view: AnyView(EmptyView())), options: ViewSheetPresentationOptions(presentationDetents: [.medium]))

        presentation.updateSheet(secondSheet)

        #expect(presentation.selectedDetent == nil)
    }
}
