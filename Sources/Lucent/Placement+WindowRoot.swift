//
//  Placement+WindowRoot.swift
//  Lucent
//
//  Created by Steven Grosmark on 6/30/26.
//

import UIKit

extension Placement where Artifact: UIViewController, Scope: UIWindow {

    /// Install a view controller as the window's root view controller.
    public static func root() -> Self {
        Self { viewController, window in
            let previousRootViewController = window.rootViewController

            window.rootViewController = viewController

            return PlacementResult { [weak viewController] _ in
                guard let viewController, window.rootViewController === viewController else { return }
                window.rootViewController = previousRootViewController
            }
        }
    }
}
