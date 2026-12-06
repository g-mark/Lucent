//
//  PlacementTests.swift
//  Lucent
//
//  Created by Steven Grosmark on 6/29/26.
//

import Testing
import UIKit
import LucentCore

@Suite("Placement")
struct PlacementTests {

    @MainActor
    @Test func flowScopePlaceSendsInitialContentAndScopeToPlacement() {
        let viewController = UIViewController()
        let scope = PlacementTestScope()
        let screen = makePlacementTestScreen(viewController: viewController)
        var receivedViewController: UIViewController?
        var receivedScope: PlacementTestScope?

        let placement = Placement<UIViewController, PlacementTestScope> { initialContent, scope in
            receivedViewController = initialContent
            receivedScope = scope
            return .placed
        }

        scope.place(screen, using: placement)

        #expect(receivedViewController === viewController)
        #expect(receivedScope === scope)
    }

    @MainActor
    @Test func pushInstallsRootViewControllerWhenNavigationStackIsEmpty() {
        let viewController = UIViewController()
        let navigationController = UINavigationController()
        let screen = makePlacementTestScreen(viewController: viewController)

        navigationController.place(screen, using: .push(animated: true))

        #expect(navigationController.viewControllers.count == 1)
        #expect(navigationController.viewControllers.first === viewController)
    }

    @MainActor
    @Test func pushAppendsViewControllerWhenNavigationStackHasRoot() {
        let rootViewController = UIViewController()
        let viewController = UIViewController()
        let navigationController = UINavigationController(rootViewController: rootViewController)
        let screen = makePlacementTestScreen(viewController: viewController)

        navigationController.place(screen, using: .push(animated: false))

        #expect(navigationController.viewControllers.count == 2)
        #expect(navigationController.viewControllers.first === rootViewController)
        #expect(navigationController.viewControllers.last === viewController)
    }

    @MainActor
    @Test func pushResultUnwindsPushedViewController() {
        let rootViewController = UIViewController()
        let viewController = UIViewController()
        let navigationController = UINavigationController(rootViewController: rootViewController)
        let screen = makePlacementTestScreen(viewController: viewController)

        let result = navigationController.place(screen, using: .push(animated: false))

        result.unwind(animated: false)

        #expect(navigationController.viewControllers.count == 1)
        #expect(navigationController.viewControllers.first === rootViewController)
    }

    @MainActor
    @Test func poppedViewControllerDeallocatesWhileStoringItsPushResult() {
        let root = UIViewController()
        let navigationController = UINavigationController(rootViewController: root)
        weak var poppedViewController: UIViewController?

        autoreleasepool {
            let viewController = PushResultViewController()
            viewController.placementResult = navigationController.place(viewController, using: .push(animated: false))
            poppedViewController = viewController
            #expect(navigationController.popViewController(animated: false) === viewController)
        }

        #expect(poppedViewController == nil)
        #expect(navigationController.topViewController === root)
    }

    @MainActor
    @Test func storedPushResultAllowsNavigationControllerToDeallocate() {
        weak var placedNavigationController: UINavigationController?
        let result = autoreleasepool {
            let navigationController = UINavigationController(rootViewController: UIViewController())
            placedNavigationController = navigationController
            return navigationController.place(UIViewController(), using: .push(animated: false))
        }

        #expect(placedNavigationController == nil)
        result.unwind(animated: false)
    }

    @MainActor
    @Test func navigationRootReplacesNavigationStack() {
        let previousRootViewController = UIViewController()
        let previousDetailViewController = UIViewController()
        let viewController = UIViewController()
        let navigationController = UINavigationController()
        let screen = makePlacementTestScreen(viewController: viewController)
        navigationController.viewControllers = [
            previousRootViewController,
            previousDetailViewController
        ]

        navigationController.place(screen, using: .root())

        #expect(navigationController.viewControllers.count == 1)
        #expect(navigationController.viewControllers.first === viewController)
    }

    @MainActor
    @Test func navigationRootResultRestoresPreviousNavigationStack() {
        let previousRootViewController = UIViewController()
        let previousDetailViewController = UIViewController()
        let viewController = UIViewController()
        let navigationController = UINavigationController()
        let screen = makePlacementTestScreen(viewController: viewController)
        navigationController.viewControllers = [
            previousRootViewController,
            previousDetailViewController
        ]

        let result = navigationController.place(screen, using: .root(animated: false))
        navigationController.pushViewController(UIViewController(), animated: false)
        result.unwind(animated: false)

        #expect(navigationController.viewControllers.count == 2)
        #expect(navigationController.viewControllers.first === previousRootViewController)
        #expect(navigationController.viewControllers.last === previousDetailViewController)
    }

    @MainActor
    @Test func navigationRootUnwindPreservesReplacementStack() {
        let navigationController = UINavigationController(rootViewController: UIViewController())
        let placedRoot = UIViewController()
        let replacementRoot = UIViewController()
        let detail = UIViewController()

        let result = navigationController.place(placedRoot, using: .root())
        navigationController.place(replacementRoot, using: .root())
        navigationController.pushViewController(detail, animated: false)
        result.unwind(animated: false)

        #expect(navigationController.viewControllers.count == 2)
        #expect(navigationController.viewControllers.first === replacementRoot)
        #expect(navigationController.viewControllers.last === detail)
    }

    @MainActor
    @Test func presentPresentsViewControllerFromScope() {
        let presenter = RecordingViewController()
        let presented = RecordingViewController()
        let screen = makePlacementTestScreen(viewController: presented)

        presenter.place(screen, using: .present(animated: true))

        #expect(presenter.presentedViewController === presented)
        #expect(presenter.presentWasAnimated == true)
    }

    @MainActor
    @Test func presentResultDismissesPlacedControllerAndNestedModal() {
        let presenter = RecordingViewController()
        let presented = RecordingViewController()
        let nestedModal = RecordingViewController()

        let result = presenter.place(presented, using: .present(animated: false))
        presented.present(nestedModal, animated: false)

        result.unwind(animated: true)

        #expect(presenter.dismissWasAnimated == true)
        #expect(presenter.presentedViewController == nil)
        #expect(presented.presentedViewController == nil)
    }

    @MainActor
    @Test func presentResultPreservesReplacementModal() {
        let presenter = RecordingViewController()
        let presented = RecordingViewController()
        let replacement = RecordingViewController()

        let result = presenter.place(presented, using: .present(animated: false))
        presenter.dismiss(animated: false)
        presenter.present(replacement, animated: false)

        result.unwind(animated: true)

        #expect(presenter.dismissWasAnimated == false)
        #expect(presenter.presentedViewController === replacement)
    }

    @MainActor
    @Test func viewControllerCanBePlacedDirectlyAsFlowableContent() {
        let presenter = RecordingViewController()
        let presented = RecordingViewController()

        presenter.place(presented, using: .present(animated: false))

        #expect(presenter.presentedViewController === presented)
        #expect(presenter.presentWasAnimated == false)
    }

    @MainActor
    @Test func windowRootInstallsRootViewController() {
        let viewController = UIViewController()
        let window = UIWindow()
        let screen = makePlacementTestScreen(viewController: viewController)

        window.place(screen, using: .root())

        #expect(window.rootViewController === viewController)
    }

    @MainActor
    @Test func windowRootResultRestoresPreviousRootViewController() {
        let previousRootViewController = UIViewController()
        let viewController = UIViewController()
        let window = UIWindow()
        let screen = makePlacementTestScreen(viewController: viewController)
        window.rootViewController = previousRootViewController

        let result = window.place(screen, using: .root())
        result.unwind(animated: true)

        #expect(window.rootViewController === previousRootViewController)
    }

    @MainActor
    @Test func windowRootUnwindPreservesReplacementRoot() {
        let window = UIWindow()
        window.rootViewController = UIViewController()
        let placedRoot = UIViewController()
        let replacementRoot = UIViewController()

        let result = window.place(placedRoot, using: .root())
        window.place(replacementRoot, using: .root())
        result.unwind(animated: false)

        #expect(window.rootViewController === replacementRoot)
    }
}

@MainActor
private func makePlacementTestScreen(
    viewController: UIViewController
) -> Screen<Never, Never> {
    Screen(
        viewController: viewController,
        store: Store<PlacementTestScreen>(state: .init())
    )
}

private final class PlacementTestScope: FlowScope { }

private final class PushResultViewController: UIViewController {
    var placementResult: PlacementResult?
}

private final class RecordingViewController: UIViewController {

    private var presentedController: UIViewController?
    private weak var presentingController: RecordingViewController?
    private(set) var presentWasAnimated: Bool?
    private(set) var dismissWasAnimated: Bool?

    override var presentedViewController: UIViewController? { presentedController }
    override var presentingViewController: UIViewController? { presentingController }

    override func present(
        _ viewControllerToPresent: UIViewController,
        animated flag: Bool,
        completion: (() -> Void)? = nil
    ) {
        presentedController = viewControllerToPresent
        (viewControllerToPresent as? RecordingViewController)?.presentingController = self
        presentWasAnimated = flag
        completion?()
    }

    override func dismiss(
        animated flag: Bool,
        completion: (() -> Void)? = nil
    ) {
        dismissWasAnimated = flag
        removePresentedControllers()
        completion?()
    }

    private func removePresentedControllers() {
        if let presented = presentedController as? RecordingViewController {
            presented.removePresentedControllers()
            presented.presentingController = nil
        }
        presentedController = nil
    }
}

private enum PlacementTestScreen: ScreenDefinition {
    struct State: Sendable { }

    static func create(initialState: State) -> ScreenType {
        fatalError("PlacementTestScreen does not create a real screen.")
    }
}
