//
//  AppMenuScreenStore.swift
//  LucentExample
//

import Lucent

final class AppMenuScreenStore: Store<AppMenuScreen> {

    override func handleAction(action: Action, state: inout State, store: StoreAccess) {
        switch action {

        case .itemTapped(let feature):
            store.sendOutput(.openFeature(feature))
        }
    }
}
