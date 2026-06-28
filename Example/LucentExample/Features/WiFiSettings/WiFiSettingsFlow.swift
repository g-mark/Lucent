//
//  WiFiSettingsFlow.swift
//  LucentExample
//

import Lucent
import UIKit

@MainActor
final class WiFiSettingsFlow {

    private let navigationController: UINavigationController

    private var wiFiSettingsScreen: WiFiSettingsScreen.ScreenType?
    private weak var connectToNetworkScreenController: UIViewController?

    init(navigationController: UINavigationController) {
        self.navigationController = navigationController
    }

    func start() {
        let screen = WiFiSettingsScreen
            .create()
            .observe { [weak self] output in
                switch output {

                case .connectToNetwork(let network):
                    self?.showConnectToNetwork(for: network)
                }
            }

        // TODO: this should be handled by Lucent, once proper Flows are implemented:
        screen.viewController.holdReference(to: self)

        wiFiSettingsScreen = screen

        // TODO: the call site that creates the WiFiSettingsFlow, is responsible for placing it in the view hierarchy. This push shouldn't be done here.
        navigationController.pushViewController(screen.viewController, animated: true)
    }

    private func showConnectToNetwork(for network: WiFiNetwork) {
        let screen = ConnectToNetworkScreen
            .create(initialState: .init(network: network))
            .observe { [weak self] output in
                if case let .joined(networkID) = output {
                    self?.wiFiSettingsScreen?.send(.networkJoined(networkID))
                }
                self?.connectToNetworkScreenController?.dismiss(animated: true)
            }

        screen.viewController.modalPresentationStyle = .formSheet
        connectToNetworkScreenController = screen.viewController
        wiFiSettingsScreen?.viewController.present(screen.viewController, animated: true)
    }
}
