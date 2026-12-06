//
//  FlowableContent.swift
//  Lucent
//
//  Created by Steven Grosmark on 6/28/26.
//

import UIKit

@MainActor
public protocol FlowableContent {
    associatedtype Input: Sendable = Never
    associatedtype Output: Sendable = Never
    associatedtype InitialContent

    var initialContent: InitialContent { get }
}

extension Screen: FlowableContent {

    public var initialContent: UIViewController {
        viewController
    }
}

extension UIViewController: FlowableContent {

    public var initialContent: UIViewController {
        self
    }
}
