//
//  Placement.swift
//  Lucent
//
//  Created by Steven Grosmark on 6/29/26.
//

/// A value that places an already-activated artifact into a UI surface.
@MainActor
public struct Placement<Artifact, Scope: FlowScope> {

    private let _place: @MainActor (Artifact, Scope) -> PlacementResult

    public init(
        _ place: @escaping @MainActor (Artifact, Scope) -> PlacementResult
    ) {
        self._place = place
    }

    @discardableResult
    public func place(
        _ artifact: Artifact,
        on scope: Scope
    ) -> PlacementResult {
        _place(artifact, scope)
    }
}

/// Runtime information returned after placing an artifact.
@MainActor
public struct PlacementResult {

    private let _unwind: @MainActor (_ animated: Bool) -> Void

    public init(
        unwind: @escaping @MainActor (_ animated: Bool) -> Void = { _ in }
    ) {
        self._unwind = unwind
    }

    public func unwind(animated: Bool = true) {
        _unwind(animated)
    }
}

extension PlacementResult {

    public static var placed: Self {
        Self()
    }
}
