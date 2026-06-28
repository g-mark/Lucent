//
//  ConnectToNetworkScreenStore.swift
//  LucentExample
//

import Lucent

final class ConnectToNetworkScreenStore: Store<ConnectToNetworkScreen> {

    override func handleAction(action: Action, state: inout State, store: StoreAccess) {
        switch action {

        case .passwordChanged(let password):
            guard !state.isJoining else { return }
            state.password = password

        case .joinButtonTapped:
            guard !state.isJoining else { return }
            state.isJoining = true
            state.isIncorrectPasswordAlertPresented = false
            let password = state.password
            store.runSideEffect {
                try? await Task.sleep(for: .seconds(1))
                await $0.send(.joinAttemptCompleted(isValid: password == "blob"))
            }

        case .cancelButtonTapped:
            store.sendOutput(.cancelled)

        case .incorrectPasswordAlertDismissed:
            state.isIncorrectPasswordAlertPresented = false

        case .joinAttemptCompleted(isValid: let isValid):
            state.isJoining = false

            if isValid {
                store.sendOutput(.joined(networkID: state.network.id))
            }
            else {
                state.isIncorrectPasswordAlertPresented = true
            }
        }
    }
}
