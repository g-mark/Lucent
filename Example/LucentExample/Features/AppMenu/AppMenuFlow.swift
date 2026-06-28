//
//  AppMenuFlow.swift
//  LucentExample
//

import Lucent
import UIKit

@MainActor
final class AppMenuFlow {

    private let navigationController: UINavigationController

    init(navigationController: UINavigationController) {
        self.navigationController = navigationController
    }

    func start() {
        let screen = AppMenuScreen
            .create()
            .observe { [weak self] output in
                await self?.handle(output)
            }

        // TODO: all flows need a strong refrence to themselves. `holdReference` should be done automatically by Lucent.
        screen.viewController.holdReference(to: self)

        navigationController.setViewControllers([screen.viewController], animated: false)
    }

    private func handle(_ output: AppMenuScreen.Output) async {
        switch output {

        case .openFeature(let feature):
            show(feature)
        }
    }

    private func show(_ feature: ExampleFeature) {
        switch feature {

        case .counter:
            let screen = CounterScreen.create(initialState: .init())
            navigationController.pushViewController(screen.viewController, animated: true)

        case .wiFiSettings:
            // TODO: the Wifi settings flow just needs a VC, not a more specific nav VC. I.e., it should be able to be presented, pushed, and/or at the root of a tab bar (e.g.).
            let flow = WiFiSettingsFlow(navigationController: navigationController)
            flow.start() // TODO: Lucent placement
        }
    }
}
