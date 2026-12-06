//
//  Screen.swift
//  Lucent
//
//  Created by Steven Grosmark on 3/7/26.
//

import UIKit
import SwiftUI


/// Ephemeral type used during screen creation
@MainActor
public struct Screen<Input: Sendable, Output: Sendable> {

    public let viewController: UIViewController

    private let _sendInput: @MainActor @Sendable (Input) -> Void

    fileprivate let _observe: (@escaping @MainActor @Sendable (Output) async -> Void) -> Void

    /// Create a Screen usinf a SwiftUI `View`.
    public init<Content: View, Module: ScreenDefinition>(
        view: Content,
        store: Store<Module>
    ) where Module.Input == Input, Module.Output == Output {
        self.init(
            viewController: UIHostingController(rootView: view),
            store: store
        )
    }

    /// Create a screen with a `UIViewController`.
    public init<Module: ScreenDefinition>(
        viewController: UIViewController,
        store: Store<Module>
    ) where Module.Input == Input, Module.Output == Output {
        self.viewController = viewController
        self._sendInput = { input in
            store.send(input: input)
        }
        self._observe = { handler in
            store.observe(outputHandler: handler)
        }

        // The view controller owns the store's lifetime
        viewController.holdReference(to: store)
    }
}

extension Screen {

    /// Send external `Input` into the screen.
    public func send(_ input: Input) {
        _sendInput(input)
    }

    /// Observe the screen's `Output` events.
    @discardableResult
    public func observe(handler: @escaping @MainActor @Sendable (Output) async -> Void) -> Self {
        _observe(handler)
        return self
    }
}

extension Screen {

    /// Capture the screen's `UIViewController`.
    @discardableResult
    public func capture(_ controller: inout UIViewController?) -> Self {
        controller = viewController
        return self
    }

    @discardableResult
    public func extendLifetime(of objects: AnyObject ...) -> Self {
        for object in objects {
            viewController.holdReference(to: object)
        }
        return self
    }
}
