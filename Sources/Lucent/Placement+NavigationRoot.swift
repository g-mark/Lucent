//
//  Placement+NavigationRoot.swift
//  Lucent
//
//  Created by Steven Grosmark on 6/30/26.
//

import UIKit

extension Placement where Artifact: UIViewController, Scope: UINavigationController {

    /// Replace the navigation stack with a single root view controller.
    public static func root(animated: Bool = false) -> Self {
        Self { viewController, navigationController in
            let previousViewControllers = navigationController.viewControllers

            navigationController.setViewControllers([viewController], animated: animated)

            return PlacementResult { [weak viewController] unwindAnimated in
                guard let viewController, navigationController.viewControllers.first === viewController else { return }
                navigationController.setViewControllers(previousViewControllers, animated: unwindAnimated)
            }
        }
    }
}
