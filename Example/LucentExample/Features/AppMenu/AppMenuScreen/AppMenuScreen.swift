//
//  AppMenuScreen.swift
//  LucentExample
//

import SwiftUI
import Lucent

enum AppMenuScreen: ScreenDefinition {

    @ViewState
    struct State: Equatable, Sendable {
        @ViewFacing(.readOnly) var items: [AppMenuItem]
    }

    @ViewActions
    enum Action: Sendable {
        @ViewFacing case itemTapped(ExampleFeature)
    }

    enum Output: Sendable {
        case openFeature(ExampleFeature)
    }

    static func create(initialState: State = State()) -> ScreenType {
        let store = AppMenuScreenStore(state: initialState)
        return Screen(
            view: AppMenuScreenView(viewModel: store.viewModel)
                .navigationTitle("App Menu"),
            store: store
        )
    }
}

extension AppMenuScreen.State {

    public init() {
        items = [
            .init(
                id: .counter,
                name: "Counter",
                caption: "The canonical sample screen; shows basic action handling."
            ),
            .init(
                id: .wiFiSettings,
                name: "Wifi Settings",
                caption: "Shows screen input by validating a secured network join from outside the screen."
            )
        ]
    }
}
