//
//  WiFiSettingsFlow.swift
//  LucentExample
//

import Lucent
import UIKit

@MainActor
final class WiFiSettingsFlow: FlowableContent {

    private let wiFiSettingsScreen: WiFiSettingsScreen.ScreenType
    private var connectToNetworkPlacement: PlacementResult?

    let initialContent: UIViewController

    init() {
        let screen = WiFiSettingsScreen.create()

        wiFiSettingsScreen = screen
        initialContent = screen.viewController

        screen
            .extendLifetime(of: self)
            .observe { [weak self] output in
                switch output {

                case .connectToNetwork(let network):
                    self?.showConnectToNetwork(for: network)
                }
            }
    }

    private func showConnectToNetwork(for network: WiFiNetwork) {
        let presenter = wiFiSettingsScreen.viewController

        let screen = ConnectToNetworkScreen
            .create(connectionTo: network)
            .observe { [weak self] output in
                if case let .joined(networkID) = output {
                    self?.wiFiSettingsScreen.send(.networkJoined(networkID))
                }
                self?.connectToNetworkPlacement?.unwind(animated: true)
                self?.connectToNetworkPlacement = nil
            }

        screen.viewController.modalPresentationStyle = .formSheet
        connectToNetworkPlacement = presenter.place(screen, using: .present(animated: true))
    }
}
