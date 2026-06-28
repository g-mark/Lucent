# Lucent Flow Base First Implementation Plan

## Purpose

Implement the base Flow model from `Lucent Flow Base First Design.md` without introducing public `FlowNode` or `FlowFrame` APIs yet.

The implementation should prove the public content boundary first:

- `Screen<Input, Output>` is the leaf content value.
- `ScreenDefinition.ScreenType` is the authoring return alias.
- `Input` and `Output` are the public message boundaries.
- `FlowableContent` is the shared outside shape for screens and future flows.
- Placement and activation runtime are added next, while runtime storage remains internal.

## Current Status

- [x] `Screen` is now `Screen<Input, Output>`.
- [x] `ScreenDefinition` includes `Input`, `inputToAction`, and `ScreenType`.
- [x] `Store` can receive external input through `send(input:)`.
- [x] `Screen` can receive external input through `send(_:)`.
- [x] `@Inputs` and `@Input` synthesize a screen `Input` enum and `inputToAction`.
- [x] `FlowableContent` exists, and `Screen` conforms with `UIViewController` as its placement artifact.
- [ ] No activation runtime has been added yet.
- [ ] No public `Placement`, `FlowDefinition`, `FlowScope`, `FlowNode`, or `FlowFrame` has been added yet.

## Verification So Far

The current base work has been verified with:

```sh
xcodebuild -scheme Lucent -destination generic/platform=iOS -derivedDataPath /tmp/LucentDerived build
```

```sh
xcodebuild -scheme Lucent -destination platform=iOS\ Simulator,id=CB68D5DE-F3E8-4623-B3CD-DC717E5BA20D -derivedDataPath /tmp/LucentDerived test -only-testing:LucentTests
```

The new `InputsMacroTests` also pass when the built `LucentMacrosTests.xctest` bundle is run directly. The full macro bundle still has pre-existing `ViewStateMacroTests` formatting expectation failures unrelated to Flow.

## Phase 1: Screen Boundary

Status: complete.

Keep `Screen` generic only over the public flow-facing contract:

```swift
@MainActor
public struct Screen<Input: Sendable, Output: Sendable>
```

`ScreenDefinition` owns authoring details and exposes a concise factory return spelling:

```swift
typealias ScreenType = Screen<Self.Input, Self.Output>

static func create(initialState: Self.State) -> Self.ScreenType
```

Design rule:

- Parent flows should see `Input`, `Output`, and placement artifact.
- Parent flows should not need `State`, `Action`, `ViewState`, `ViewAction`, or the concrete store type.

## Phase 2: Screen Input Authoring

Status: complete.

`Input` is the public downward subset of a screen's `Action`.

Core API:

```swift
associatedtype Input: Sendable
static var inputToAction: @Sendable (Self.Input) -> Self.Action { get }
```

Default:

```swift
extension ScreenDefinition where Input == Never {
    public static var inputToAction: @Sendable (Self.Input) -> Self.Action { ... }
}
```

Macro authoring:

```swift
@Inputs
enum Action: Sendable {
    @Input case searchCompleted(Result<[Food], Error>)
    @Input case restoreDraft(Draft)
}
```

Generated shape:

```swift
enum Input: Sendable {
    case searchCompleted(Result<[Food], Error>)
    case restoreDraft(Draft)
}

static var inputToAction: @Sendable (Input) -> Action { ... }
```

## Phase 3: Flowable Content Boundary

Status: complete.

Add the common outside shape:

```swift
@MainActor
public protocol FlowableContent {
    associatedtype Input: Sendable = Never
    associatedtype Output: Sendable = Never
    associatedtype PlacementArtifact
}
```

Make screens leaf content:

```swift
extension Screen: FlowableContent {
    public typealias PlacementArtifact = UIViewController
}
```

Design rule:

- `FlowableContent` says what a parent can do with active content.
- It does not expose whether the content is screen-backed, flow-backed, stack-backed, tab-backed, or container-backed.

## Phase 4: Internal Activation Runtime

Status: not started.

Add the internal runtime record before public `FlowScope` depends on it.

The activation record should own:

- The activated content.
- The activated placement artifact.
- The placement result or unwind policy.
- Output observation.
- Lifetime and release state.
- Internal cancellation hooks, if needed.
- A stable activation identity used by returned typed scopes.

Initial implementation shape:

- Keep the activation record internal.
- Store typed operations as erased closures where needed.
- Preserve enough identity to let a future `FlowFrame` lower into the same runtime.
- Do not expose storage kind or content backing kind publicly.

Open decision before implementation:

- Decide invalid-scope behavior after unwind or release: no-op, debug assertion, returned failure, or some combination.

Recommended first policy:

- Make `send(_:)` and `unwind()` no-op after invalidation in release builds.
- Assert in debug builds when a stale scope is used.
- Keep the public API void for now unless tests show callers need explicit failure handling.

## Phase 5: Placement

Status: not started.

Add public placement as the first navigation extension point:

```swift
@MainActor
public struct Placement<Artifact>
```

Placement should:

- Receive an already-activated artifact.
- Put that artifact into a UI surface.
- Return enough internal information to unwind or release.
- Avoid activating content.
- Avoid observing output.
- Avoid branching on screen-backed versus flow-backed content.

Implementation tasks:

- Define `PlacementResult` or equivalent internal/public result shape.
- Define the smallest placement context needed by built-in UIKit placements.
- Add UIKit placements for the minimum useful catalog.
- Migrate or bridge the current `Screen.push(onto:animated:)` helper toward `Placement<UIViewController>.push(...)`.

Open decisions:

- Exact shape of `PlacementResult`.
- Whether the first placement context is navigation-controller-specific, outlet-based, or more general.
- Which placements belong in the first built-in catalog.

## Phase 6: Flow Definition And Scope

Status: not started.

Add the base composite content model after activation and placement exist.

Target shape:

```swift
@MainActor
public struct FlowScope<Definition: FlowDefinition, Target: FlowableContent> {
    public func send(_ input: Target.Input)
    public func unwind(animated: Bool = true)

    @discardableResult
    public func show<Content: FlowableContent>(
        _ content: Content,
        using placement: Placement<Content.PlacementArtifact>,
        onOutput: @escaping @MainActor (Content.Output, FlowScope<Definition, Content>) -> Void
    ) -> FlowScope<Definition, Content>

    public func emit(_ output: Definition.Output)
}
```

Design rules:

- `Definition` is the owning flow that can emit output.
- `Target` is the active content this specific scope can send input to or unwind.
- `send(_:)` and `unwind()` target the scope's own activation.
- Raw-content `show(content, using:onOutput:)` remains public and first-class.
- A no-output overload may omit `onOutput` only when `Content.Output == Never`.

Open decisions:

- Whether `FlowDefinition` should mirror `ScreenDefinition` or whether flows should be plain `FlowableContent` conformers.
- Exact launch/root flow spelling.
- How flow output observation is represented before parent flows exist.

## Phase 7: Tests

Status: partially complete for phases 1-3.

Existing complete coverage:

- Store input routing.
- Screen input forwarding.
- `Screen` as `FlowableContent`.
- `@Inputs` macro expansion.

Add coverage for remaining phases:

- Activation records retain active content for the expected lifetime.
- Child output routes to the `show` output handler.
- Returned child scope sends input to the exact child activation.
- Returned child scope unwinds only its own activation.
- Stale scopes follow the chosen invalidation policy.
- Placement receives the activated artifact.
- Placement result drives unwind/release behavior.
- Screen-backed and flow-backed content use the same public `show` surface.

## Phase 8: Example Validation

Status: not started.

Convert one small example path to direct flow authoring before adding public nodes or frames.

Recommended first example:

- Replace the current app-launch handoff with a simple flow that shows `AppLaunchScreen`, observes its output, and then shows `CounterScreen`.

Use the example to evaluate:

- Whether direct `show` closures stay readable.
- Whether placement values keep navigation logic out of flow scope overloads.
- Whether child-scoped side effects are awkward enough to justify `FlowFrame`.
- Whether helper methods are enough for moderately complex flows.

## Deferred Work

Do not add these until direct base flows have been tried in sample code:

- Public `FlowNode`.
- Public `FlowFrame`.
- Flow builders.
- Frame-scoped side-effect APIs.
- Test-facing named frame scopes.
- Lasso migration helpers.

Promotion criteria remain the same as the design doc:

- Add `FlowFrame` when repeated activation-local concerns become scattered.
- Add `FlowNode` when Lucent needs a reusable showable value or builder return shape.
- Keep both additive over raw-content `show(content, using:onOutput:)`.
