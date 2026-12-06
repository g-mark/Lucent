//
//  AppMenuFlow.swift
//  LucentExample
//

import Lucent
import UIKit

@MainActor
final class AppMenuFlow: FlowableContent {

    private unowned let navigationController: UINavigationController
    let initialContent: UIViewController

    init(navigationController: UINavigationController) {
        self.navigationController = navigationController

        let screen = AppMenuScreen.create()

        initialContent = screen.viewController

        screen
            .extendLifetime(of: self)
            .observe { [weak self] output in
                await self?.handle(output)
            }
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
            navigationController.place(screen, using: .push(animated: true))

        case .wiFiSettings:
            let flow = WiFiSettingsFlow()
            navigationController.place(flow, using: .push(animated: true))
        }
    }
}
