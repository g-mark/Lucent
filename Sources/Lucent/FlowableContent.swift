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
    associatedtype PlacementArtifact
}

extension Screen: FlowableContent {
    public typealias PlacementArtifact = UIViewController
}
