//
//  FitsContentSheetDetent.swift
//  Destinations
//
//  Copyright © 2026 Poet & Mountain, LLC. All rights reserved.
//  https://github.com/poetmountain
//
//  Licensed under MIT License. See LICENSE file in this repository.

import UIKit

public extension UISheetPresentationController.Detent.Identifier {
    /// The identifier of a detent created with ``UIKit/UISheetPresentationController/Detent/fitsContent(in:)``.
    static var fitsContent: UISheetPresentationController.Detent.Identifier {
        UISheetPresentationController.Detent.Identifier("com.poetmountain.destinations.fitsContent")
    }
}

public extension UISheetPresentationController.Detent {

    /// A custom detent whose height matches the height of a sheet's content.
    ///
    /// Create this detent in the `configurationClosure` of a ``ControllerSheetPresentationOptions`` model, using the sheet passed to the closure. UIKit sheets require their detents to be ordered from smallest to largest.
    /// ```swift
    /// ControllerSheetPresentationOptions(configurationClosure: { sheet in
    ///     sheet.detents = [.fitsContent(in: sheet), .large()]
    /// })
    /// ```
    /// When the sheet's view controller is a `UINavigationController`, the height of its top view controller is used, plus the height of its navigation bar and toolbar.
    ///
    /// UIKit only measures a custom detent again when it is invalidated. When the height of other content changes, call `invalidateFitsContentDetent()` on the content controller's Destination to resize the sheet:
    /// ```swift
    /// destination().invalidateFitsContentDetent()
    /// ```
    /// A SwiftUI `View` presented in a ``SwiftUIContainerController`` resizes the sheet automatically when its size changes.
    ///
    /// - Note: Content which has no height of its own, such as a `UITableView` or `UICollectionView`, should be given a `preferredContentSize` or a height constraint. When the content's height can't be determined, the detent falls back to the height of a medium detent.
    ///
    /// - Parameter sheet: The sheet presentation controller this detent is for.
    /// - Returns: A detent which fits the height of the sheet's content.
    @MainActor static func fitsContent(in sheet: UISheetPresentationController) -> UISheetPresentationController.Detent {
        .custom(identifier: .fitsContent) { [weak sheet] context in
            guard let sheet else { return nil }

            let presentedController = sheet.presentedViewController
            let viewWidth = presentedController.viewIfLoaded?.bounds.width ?? 0
            let width = viewWidth > 0 ? viewWidth : (sheet.containerView?.bounds.width ?? 0)

            guard width > 0, let height = contentHeight(of: presentedController, width: width) else {
                return UISheetPresentationController.Detent.medium().resolvedValue(in: context)
            }

            return min(height, context.maximumDetentValue)
        }
    }

    /// Returns the height of a view controller's content within its safe area, or `nil` if it has no height.
    /// - Parameters:
    ///   - controller: The view controller to measure.
    ///   - width: The width the content is measured at.
    @MainActor private static func contentHeight(of controller: UIViewController, width: CGFloat) -> CGFloat? {
        if let navigationController = controller as? UINavigationController {
            return contentHeight(ofNavigationController: navigationController, width: width)
        }

        if controller.preferredContentSize.height > 0 {
            return controller.preferredContentSize.height
        }

        guard let view = controller.viewIfLoaded else { return nil }

        let fittingSize = view.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )

        // A detent's height is within the sheet's safe area, so safe area insets which are included in the fitted height are removed.
        let height = fittingSize.height - view.safeAreaInsets.top - view.safeAreaInsets.bottom
        return height > 0 ? height : nil
    }

    /// Returns the height of a navigation controller's top view controller plus the height of its visible bars, or `nil` if the top view controller has no height. The top view controller's height excludes its safe area, which includes the navigation bar, so the space the navigation bar takes up is added back.
    @MainActor private static func contentHeight(ofNavigationController navigationController: UINavigationController, width: CGFloat) -> CGFloat? {
        guard let topController = navigationController.topViewController, let topHeight = contentHeight(of: topController, width: width) else {
            return nil
        }

        var barsHeight: CGFloat = 0
        if !navigationController.isNavigationBarHidden {
            // In a sheet, the navigation bar is inset from the top of the sheet, so its bottom edge is used rather than only its height.
            let navigationBar = navigationController.navigationBar
            barsHeight += navigationBar.frame.maxY > 0 ? navigationBar.frame.maxY : barHeight(of: navigationBar, width: width)
        }
        if !navigationController.isToolbarHidden {
            barsHeight += barHeight(of: navigationController.toolbar, width: width)
        }

        return topHeight + barsHeight
    }

    /// Returns the height of a bar, using its current height when it's been laid out.
    @MainActor private static func barHeight(of bar: UIView, width: CGFloat) -> CGFloat {
        if bar.bounds.height > 0 {
            return bar.bounds.height
        }
        return bar.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height
    }
}
