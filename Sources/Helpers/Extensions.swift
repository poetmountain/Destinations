//
//  Extensions.swift
//  Destinations
//
//  Copyright © 2024 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit

extension UIViewController {
    
    /// Adds a view controller as a child of this view controller, and constrains its view to fill this controller's view.
    /// - Parameter viewController: The view controller to add.
    public func attach(viewController: UIViewController) {
        self.addChild(viewController)
        self.view.addSubview(viewController.view)

        // A view controller's view starts out sized to the main screen, which can differ from this controller's view, such as on the inner display of iPhone Duo, so the child's view is constrained to fill this controller's view
        viewController.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            viewController.view.topAnchor.constraint(equalTo: self.view.topAnchor),
            viewController.view.bottomAnchor.constraint(equalTo: self.view.bottomAnchor),
            viewController.view.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
            viewController.view.trailingAnchor.constraint(equalTo: self.view.trailingAnchor)
        ])

        viewController.didMove(toParent: self)
    }
    
    public func detach(viewController: UIViewController) {
        viewController.willMove(toParent: nil)
        viewController.removeFromParent()
        viewController.view.removeFromSuperview()
    }
}

extension Array {
    mutating func popFirst() -> Element? {
        if self.count > 0 {
            return self.removeFirst()
        } else {
            return nil
        }
    }
}

extension Collection {
    /// Returns the element at the specified index if it is within bounds, otherwise nil.
    subscript (safe index: Index) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}

public extension UINavigationController {
    func replaceLastController(with newController: UIViewController) {
        if viewControllers.count > 1 {
            popViewController(animated: false)
            pushViewController(newController, animated: false)
            popToViewController(newController, animated: false)
        } else {
            setViewControllers([newController], animated: false)
        }
    }
    
    func previousController() -> UIViewController? {
        if viewControllers.count > 1 {
            let currentIndex = viewControllers.count - 1
            let previousIndex = currentIndex - 1
            if (previousIndex >= 0) {
                return viewControllers[previousIndex]
            }
        }
        return nil
    }
}
