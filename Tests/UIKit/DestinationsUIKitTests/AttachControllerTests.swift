//
//  AttachControllerTests.swift
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import XCTest
import UIKit
@testable import Destinations

@MainActor final class AttachControllerTests: XCTestCase {

    func test_attached_controller_fills_and_resizes_with_parent() {
        let parent = UIViewController()
        parent.view.frame = CGRect(x: 0, y: 0, width: 951, height: 669)

        // a view controller's view starts out sized to the main screen, which can differ from its parent's view, such as on the inner display of iPhone Duo
        let child = UIViewController()
        child.view.frame = CGRect(x: 0, y: 0, width: 466, height: 678)

        parent.attach(viewController: child)
        parent.view.layoutIfNeeded()

        XCTAssertFalse(child.view.translatesAutoresizingMaskIntoConstraints, "Expected the child's view to be laid out with constraints")
        XCTAssertEqual(child.view.frame, parent.view.bounds, "Expected the child's view to fill the parent's view")

        parent.view.frame = CGRect(x: 0, y: 0, width: 466, height: 678)
        parent.view.layoutIfNeeded()
        XCTAssertEqual(child.view.frame, parent.view.bounds, "Expected the child's view to resize with the parent's view")
    }

    func test_detached_controller_is_removed_with_its_constraints() {
        let parent = UIViewController()
        let child = UIViewController()

        parent.attach(viewController: child)
        parent.detach(viewController: child)

        XCTAssertNil(child.parent)
        XCTAssertNil(child.view.superview)
        XCTAssertFalse(parent.view.constraints.contains { $0.firstItem === child.view || $0.secondItem === child.view }, "Expected the child's constraints to be removed along with its view")
    }
}
