//
//  SceneDelegate.swift
//  LucentExample
//
//  Created by Steven Grosmark on 4/15/26.
//

import UIKit
import Lucent

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    private var navigationController: UINavigationController?
    private var appMenuFlow: AppMenuFlow?


    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = (scene as? UIWindowScene) else { return }

        let window = UIWindow(windowScene: windowScene)

        let screen = AppLaunchScreen
            .create()
            .observe { [weak self] output in
                guard case let .appLaunchFinished(error) = output else { return }

                if let error {
                    print("error at app launch:", error)
                }

                self?.showAppMenuFlow()
            }

        window.rootViewController = screen.viewController




        self.window = window
//        self.navigationController = navigationController
//        self.appMenuFlow = appMenuFlow
//
//        appMenuFlow.start()
//        window.rootViewController = navigationController
        window.makeKeyAndVisible()
    }

    private func showAppMenuFlow() {
        let navigationController = UINavigationController()
        let appMenuFlow = AppMenuFlow(navigationController: navigationController)
        window?.rootViewController = navigationController
        appMenuFlow.start()
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        // Called as the scene is being released by the system.
        // This occurs shortly after the scene enters the background, or when its session is discarded.
        // Release any resources associated with this scene that can be re-created the next time the scene connects.
        // The scene may re-connect later, as its session was not necessarily discarded (see `application:didDiscardSceneSessions` instead).
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        // Called when the scene has moved from an inactive state to an active state.
        // Use this method to restart any tasks that were paused (or not yet started) when the scene was inactive.
    }

    func sceneWillResignActive(_ scene: UIScene) {
        // Called when the scene will move from an active state to an inactive state.
        // This may occur due to temporary interruptions (ex. an incoming phone call).
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        // Called as the scene transitions from the background to the foreground.
        // Use this method to undo the changes made on entering the background.
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        // Called as the scene transitions from the foreground to the background.
        // Use this method to save data, release shared resources, and store enough scene-specific state information
        // to restore the scene back to its current state.
    }


}
