//
//  WiFiSettingsScreenStore.swift
//  LucentExample
//

import Lucent

final class WiFiSettingsScreenStore: Store<WiFiSettingsScreen> {

    override func handleAction(action: Action, state: inout State, store: StoreAccess) {
        switch action {

        case .wiFiEnabledChanged(let isEnabled):
            state.isWiFiEnabled = isEnabled

        case .networkTapped(let networkID):
            guard let network = state.networks.first(where: { $0.id == networkID }) else {
                return
            }

            if network.isSecured {
                store.sendOutput(.connectToNetwork(network))
            }
            else {
                state.selectedNetworkID = networkID
            }

        case .networkJoined(let networkID):
            state.selectedNetworkID = networkID
        }
    }
}
