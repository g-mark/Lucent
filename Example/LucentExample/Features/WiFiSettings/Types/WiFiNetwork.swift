//
//  WiFiNetwork.swift
//  LucentExample
//

import Foundation

nonisolated struct WiFiNetwork: Equatable, Identifiable, Sendable {
    typealias ID = String

    let id: ID
    var name: String
    var isSecured: Bool

    static let samples: [WiFiNetwork] = [
        .init(id: "event-ops", name: "Event Ops", isSecured: true),
        .init(id: "stage-lights", name: "Stage Lights", isSecured: true),
        .init(id: "press-wifi", name: "Press Wi-Fi", isSecured: false),
        .init(id: "concessions", name: "Concessions", isSecured: true),
        .init(id: "guest", name: "Guest", isSecured: false)
    ]
}
