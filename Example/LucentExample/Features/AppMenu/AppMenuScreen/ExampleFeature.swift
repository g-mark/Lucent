//
//  ExampleFeature.swift
//  LucentExample
//

enum ExampleFeature: String, Sendable {
    case counter
    case wiFiSettings
}

nonisolated struct AppMenuItem: Equatable, Identifiable, Sendable {
    let id: ExampleFeature
    var name: String
    var caption: String
}
