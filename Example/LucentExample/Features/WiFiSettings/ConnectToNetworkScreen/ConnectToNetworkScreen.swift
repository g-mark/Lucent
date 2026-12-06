//
//  ConnectToNetworkScreen.swift
//  LucentExample
//

import Lucent

enum ConnectToNetworkScreen: ScreenDefinition {

    @ViewState
    struct State: Equatable, Sendable {
        @ViewFacing(.readOnly) var network: WiFiNetwork
        @ViewFacing(.readOnly) var password: String = ""
        @ViewFacing(.readOnly) var isJoining: Bool = false
        @ViewFacing(.readOnly) var isIncorrectPasswordAlertPresented: Bool = false
    }

    @ViewActions
    enum Action: Sendable {
        @ViewFacing case passwordChanged(String)
        @ViewFacing case joinButtonTapped
        @ViewFacing case cancelButtonTapped
        @ViewFacing case incorrectPasswordAlertDismissed
        case joinAttemptCompleted(isValid: Bool)
    }

    enum Output: Sendable {
        case joined(networkID: WiFiNetwork.ID)
        case cancelled
    }

    static func create(connectionTo network: WiFiNetwork) -> ScreenType {
        create(initialState: .init(network: network))
    }

    static func create(initialState: State) -> ScreenType {
        let store = ConnectToNetworkScreenStore(state: initialState)
        return Screen(
            view: ConnectToNetworkScreenView(viewModel: store.viewModel),
            store: store
        )
    }
}
