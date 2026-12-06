//
//  Placement+Present.swift
//  Lucent
//
//  Created by Steven Grosmark on 6/30/26.
//

import UIKit

extension Placement where Artifact: UIViewController, Scope: UIViewController {

    /// Present a view controller from the scope view controller.
    public static func present(animated: Bool = true) -> Self {
        Self { viewController, presentingViewController in
            presentingViewController.present(viewController, animated: animated)

            return PlacementResult { [weak viewController] unwindAnimated in
                guard let viewController,
                      let presenter = viewController.presentingViewController,
                      presenter.presentedViewController === viewController
                else { return }

                presenter.dismiss(animated: unwindAnimated)
            }
        }
    }
}
