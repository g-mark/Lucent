//
//  Placement+Push.swift
//  Lucent
//
//  Created by Steven Grosmark on 6/30/26.
//

import UIKit

extension Placement where Artifact: UIViewController, Scope: UINavigationController {

    /// Push a view controller onto the context's navigation stack.
    public static func push(animated: Bool = true) -> Self {
        Self { viewController, navigationController in
            if navigationController.viewControllers.isEmpty {
                navigationController.viewControllers = [viewController]
            }
            else {
                navigationController.pushViewController(viewController, animated: animated)
            }

            return PlacementResult { [weak viewController, weak navigationController] unwindAnimated in
                guard let viewController,
                      let navigationController,
                      let index = navigationController.viewControllers.firstIndex(where: { $0 === viewController })
                else { return }

                if navigationController.topViewController === viewController,
                   navigationController.viewControllers.count > 1 {
                    navigationController.popViewController(animated: unwindAnimated)
                }
                else if index > 0 {
                    let targetController = navigationController.viewControllers[index - 1]
                    navigationController.popToViewController(targetController, animated: unwindAnimated)
                }
                else {
                    // TODO: purple runtime warning
                    navigationController.setViewControllers([], animated: unwindAnimated)
                }
            }
        }
    }
}
