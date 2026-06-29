# Lucent Flow Base First Implementation Plan

## Purpose

Implement the base Flow model from `Lucent Flow Base First Design.md` without introducing public `FlowNode` or `FlowFrame` APIs yet.

The implementation should prove the public content boundary first:

- `Screen<Input, Output>` is the leaf content value.
- `ScreenDefinition.ScreenType` is the authoring return alias.
- `Input` and `Output` are the public message boundaries.
- `FlowableContent` is the shared outside shape for screens and future flows.
- Activation semantics, placement, and flow boundaries are refined before the internal activation runtime is implemented.

## Current Status

- [x] `Screen` is now `Screen<Input, Output>`.
- [x] `ScreenDefinition` includes `Input`, `inputToAction`, and `ScreenType`.
- [x] `Store` can receive external input through `send(input:)`.
- [x] `Screen` can receive external input through `send(_:)`.
- [x] `@Inputs` and `@Input` synthesize a screen `Input` enum and `inputToAction`.
- [x] `FlowableContent` exists, and `Screen` conforms with `UIViewController` as its placement artifact.
- [x] `Screen.extendLifetime(of:)` exists as a manual proof of the flow lifetime rule used by the example app.
- [ ] Flow-owned content does not automatically extend the owning flow's lifetime yet.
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

## Phase 4: Activation Semantics

Status: not started.

Settle the runtime facts that materially shape the public placement and flow APIs before implementing the runtime itself.

Semantic rules to codify:

- An activation is the lifecycle unit for one shown `FlowableContent` value.
- `FlowScope<Definition, Target>` is a typed handle to one activation.
- `send(_:)` and `unwind()` target the scope's own activation.
- Showing content should not require callers to retain the created screen or child flow outside Lucent.
- A flow's lifetime is defined by the lifetime of the screen-backed content it owns. As long as any screen owned by a flow is alive, the owning flow should be alive.
- For screen-backed content, Lucent should automatically apply the current example-app pattern represented by `Screen.extendLifetime(of:)`: the shown screen's placement artifact should retain the owning flow for the screen's lifetime.
- Flow-owned lifetime retention should be automatic when content is shown through flow APIs, not manually wired in each example flow.
- Output observation should be installed before content can emit output through the activation.
- Activation identity should be stable enough for returned typed scopes and future `FlowFrame` support.

Open decisions before public API work:

- Decide invalid-scope behavior after unwind or release: no-op, debug assertion, returned failure, or some combination.
- Decide whether placement can fail. If placement can fail, decide whether `show` returns optional/result/throws or whether placement failure remains a programmer error.
- Decide whether `unwind(animated:)` is synchronous and void for the first pass, or whether it needs completion/async behavior.
- Decide what happens if output is emitted during activation or placement.
- Decide which placement artifacts count as owner-retention anchors for automatic flow lifetime extension.

Recommended first policy:

- Make `send(_:)` and `unwind()` no-op after invalidation in release builds.
- Assert in debug builds when a stale scope is used.
- Keep the public API void for now unless tests show callers need explicit failure handling.
- Treat built-in placements as non-failing programmer contracts for the first pass.
- Keep `unwind(animated:)` synchronous and void for the first pass.
- Install output observation and flow lifetime retention before placement is considered active.

## Phase 5: Placement Boundary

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
- Return or identify the artifact anchors that can retain the owning flow for automatic flow lifetime extension.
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
- Whether owner-retention anchors are part of `PlacementResult`, inferred from the artifact, or managed entirely by activation runtime.

## Phase 6: Flow Definition And Scope

Status: not started.

Add the base composite content model after activation semantics and placement boundaries are settled.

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
- `show` automatically keeps the owning flow alive for as long as the shown screen-backed activation is alive.
- Flow authors should not need to call `extendLifetime(of:)` manually when showing content through a `FlowScope`.

Open decisions:

- Whether `FlowDefinition` should mirror `ScreenDefinition` or whether flows should be plain `FlowableContent` conformers.
- Exact launch/root flow spelling.
- How flow output observation is represented before parent flows exist.
- Whether flow-owned child flows also need explicit retention anchors, or whether their screen-backed activations are sufficient.

## Phase 7: Internal Activation Runtime

Status: not started.

Implement the internal runtime record after the public boundaries have been shaped by the semantic pass.

The activation record should own:

- The activated content.
- The activated placement artifact.
- The placement result or unwind policy.
- Output observation.
- Lifetime and release state.
- Owner-retention anchors used to keep the owning flow alive while its screen-backed content is alive.
- Internal cancellation hooks, if needed.
- A stable activation identity used by returned typed scopes.

Initial implementation shape:

- Keep the activation record internal.
- Store typed operations as erased closures where needed.
- Preserve enough identity to let a future `FlowFrame` lower into the same runtime.
- Do not expose storage kind or content backing kind publicly.
- Reuse or lower through the existing `Screen.extendLifetime(of:)` retention mechanism where appropriate.
- Release or invalidate owner-retention anchors when the activation unwinds or its placement artifact deallocates.

## Phase 8: Tests

Status: partially complete for phases 1-3.

Existing complete coverage:

- Store input routing.
- Screen input forwarding.
- `Screen` as `FlowableContent`.
- `@Inputs` macro expansion.

Add coverage for remaining phases:

- Activation records retain active content for the expected lifetime.
- A shown screen automatically keeps its owning flow alive.
- A flow is released after its owned screen-backed activations are unwound or deallocated.
- Flow authors do not need to call `extendLifetime(of:)` manually for content shown through a `FlowScope`.
- Child output routes to the `show` output handler.
- Returned child scope sends input to the exact child activation.
- Returned child scope unwinds only its own activation.
- Stale scopes follow the chosen invalidation policy.
- Placement receives the activated artifact.
- Placement result drives unwind/release behavior.
- Screen-backed and flow-backed content use the same public `show` surface.

## Phase 9: Example Validation

Status: not started.

Convert one small example path to direct flow authoring before adding public nodes or frames.

Recommended first example:

- Convert `AppMenuFlow` to use the base flow APIs for showing `AppMenuScreen`, `CounterScreen`, and `WiFiSettingsFlow`.
- Remove manual `extendLifetime(of:)` calls from the flow examples once Lucent automatically owns flow lifetime through shown screens.
- Keep the WiFi flow as the first input-driven sample once the base flow API can express it cleanly.

Use the example to evaluate:

- Whether direct `show` closures stay readable.
- Whether placement values keep navigation logic out of flow scope overloads.
- Whether automatic flow lifetime retention matches the current manual example behavior.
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
