//
//  WiFiSettingsScreen.swift
//  LucentExample
//

import Lucent

enum WiFiSettingsScreen: ScreenDefinition {

    @ViewState
    struct State: Equatable, Sendable {
        @ViewFacing(.readOnly) var isWiFiEnabled: Bool
        @ViewFacing(.readOnly) var networks: [WiFiNetwork]
        @ViewFacing(.readOnly) var selectedNetworkID: WiFiNetwork.ID?
    }

    @ViewActions
    @Inputs
    enum Action: Sendable {
        @ViewFacing case wiFiEnabledChanged(Bool)
        @ViewFacing case networkTapped(WiFiNetwork.ID)
        @Input case networkJoined(WiFiNetwork.ID)
    }

    enum Output: Sendable {
        case connectToNetwork(WiFiNetwork)
    }

    static func create(initialState: State = State()) -> ScreenType {
        let store = WiFiSettingsScreenStore(state: initialState)
        return Screen(
            view: WiFiSettingsScreenView(viewModel: store.viewModel),
            store: store
        )
    }
}

extension WiFiSettingsScreen.State {

    init() {
        isWiFiEnabled = true
        networks = WiFiNetwork.samples
    }
}
