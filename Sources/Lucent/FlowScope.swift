//
//  FlowScope.swift
//  Lucent
//
//  Created by Steven Grosmark on 6/30/26.
//

import UIKit

/// A type that can place flowable content using placements defined for its concrete scope.
@MainActor
public protocol FlowScope: AnyObject { }

extension FlowScope {

    @discardableResult
    public func place<Content: FlowableContent>(
        _ content: Content,
        using placement: Placement<Content.InitialContent, Self>
    ) -> PlacementResult {
        placement.place(content.initialContent, on: self)
    }
}

extension UIViewController: FlowScope { }

extension UIWindow: FlowScope { }
