# Lucent Flow Base First Design

## Motivation

The current Flow design is trying to solve two problems at once:

- Define the durable boundary for screens, flows, inputs, outputs, placement, and active content.
- Provide an authored structure, `FlowNode` and `FlowFrame`, for packaging placement, output handling, scoped effects, identity, cleanup, and test-facing activation scopes.

Those are related, but they do not need to be introduced at the same time. If `FlowNode` and `FlowFrame` become part of the first public shape, Lucent may commit to an authoring model before ordinary flows have proven that they need it. A smaller base model gives Lucent room to validate the core abstraction first, then add node and frame concepts only where the raw flow surface becomes cumbersome.

This design answers the question directly: yes, Lucent can create the base Flow types first and augment them later with node and frame concepts. The important condition is that the base model must keep an internal activation record, even if it does not expose `FlowFrame` as public authoring structure yet.

## Assumptions

- Lucent remains a Swift library for Apple UI applications.
- `ScreenDefinition` remains the conceptual model for leaf screens.
- A `Screen` is leaf content. A `Flow` is composite content.
- Screens and child flows should share one outside shape.
- `Input` and `Output` are public message boundaries.
- Placement is a public extension point from the first Flow version.
- The first Flow version should avoid public `FlowNode` and `FlowFrame` unless they are necessary for the base contract.
- Future `FlowNode` and `FlowFrame` APIs must be additive over the base model, not a replacement for it.

## System Context

### Characterization

This is a public API staging design. The complexity is concentrated in preserving future expressiveness without introducing public structure before the library needs it. The top-level subjects are the base flow contract, the active-content runtime record, the direct authoring surface, and the deferred node/frame layer.

```mermaid
flowchart LR
    Flow["Flow"] -->|"shows"| Content["FlowableContent"]
    Flow -->|"uses"| Placement["Placement"]
    Content -->|"emits"| Flow
    Flow -->|"may later wrap as"| Frame["FlowFrame"]
```

### Boundary

In scope:

- The smallest public set of Flow types that can compose screens and child flows.
- How direct `show` authoring works without public nodes or frames.
- The internal activation record that preserves lifetime and future frame compatibility.
- The conditions under which `FlowNode` and `FlowFrame` should be added later.
- Compatibility rules that keep the future layer additive.

Out of scope:

- Exact UIKit placement internals.
- Macro expansion details.
- A full test harness design.
- A migration plan from Lasso.
- Final spelling of every generic parameter and overload.

## Guiding Principles

- Prove the base boundary before committing to a richer authoring vocabulary.
- Keep placement public and extensible from the start.
- Do not expose runtime storage kind as public API.
- Every shown piece of content needs an activation record, but not every activation needs a public frame.
- The base flow surface should be enough for simple and moderately complex flows.
- A future frame should package repeated local concerns; it should not become required ceremony for every screen.
- A future node should be a showable value; it should not change what content is.
- Direct flow code should remain valid if node and frame APIs are added later.
- Scopes should be capability boundaries. `send(_:)` and `unwind()` target the scope itself, not arbitrary content selected by a caller-provided token.

## Base Flow Contract

The base model needs three public concepts:

- `FlowableContent`: the outside shape shared by screens and flows.
- `Flow`: composite content that can show other content and emit output.
- `Placement`: a value describing how an activated artifact enters the UI.

`FlowableContent` remains the shared content boundary:

```swift
@MainActor
public protocol FlowableContent {
    associatedtype Input: Sendable = Never
    associatedtype Output: Sendable = Never
    associatedtype PlacementArtifact
}
```

A screen conforms as leaf content. A flow conforms as composite content. From the parent boundary, both can be shown, sent input, observed for output, and released.

The base `Flow` contract should be oriented around flow operations, not around dispatching a monolithic flow action enum. At minimum, a flow needs a scope that can:

- Show child content with a placement.
- Observe child output.
- Send input to the scope's own active content when that content accepts input.
- Emit output to its own parent.
- Unwind the scope's own active content.

The exact names can change, but the base contract should preserve this shape:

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

The important distinction is not two public scope types. It is that every scope has a target. `Definition` is the owning flow whose output can be emitted. `Target` is the active content this particular scope can send input to or unwind. The scope holds the hidden activation identity for that target, so `send(_:)` and `unwind()` do not need a caller-provided token.

The flow's own body can receive this same scope shape, likely as `FlowScope<Self, Self>` if a flow definition is itself the composite content type. If implementation needs a special root target for app launch, that should be a spelling detail rather than a second public scope concept.

This prevents broad router-style APIs. If code is running in the scope for a search screen, `scope.send(.searchCompleted(result))` targets that search screen. If code is running in the scope for a tab bar, `scope.send(...)` can only send the tab bar's own input, not an arbitrary input into one of the tab contents. Reaching into a tab's active content should require being inside that tab content's scope or being explicitly handed a capability for that content.

Ergonomic overloads can omit `onOutput` only when `Content.Output == Never`. If a content type can emit output, the parent should either handle it or explicitly ignore it in an `onOutput` closure. That keeps the compiler useful when a child's `Output` changes from `Never` to a real message type.

This is deliberately not a final API sketch. The durable decision is that the base operation is `show(content, using: placement, onOutput:)`, and the returned value is a target-bound `FlowScope`. That scope is the capability for sending input to the shown content, unwinding that content, and correlating later work with the exact child that was shown. It is not a frame. It does not own callbacks, placement, side effects, or authored lifecycle hooks.

## Active Content Runtime

The base implementation still needs an internal activation record for every shown piece of content. The activation record and returned target-bound scope are related, but they are not the same thing.

```mermaid
flowchart TB
    Show["show(content, placement)"] --> Record["Internal activation record"]
    Record --> Content["FlowableContent"]
    Record --> Artifact["PlacementArtifact"]
    Record --> Placement["Placement"]
    Record --> Output["Output observation"]
    Record --> Scope["FlowScope<Definition, Target>"]
```

The activation record owns runtime facts:

- The activated content.
- The placement artifact produced by that content.
- The placement result or unwind policy.
- Output observation.
- Lifetime and release state.
- Any internal cancellation needed by the runtime.
- The identity represented by the returned target-bound scope.

`FlowScope<Definition, Target>` is the public typed capability that refers to that record. The record is runtime storage; the scope is what flow code keeps. Keeping them separate lets Lucent hide runtime storage while still giving flow code a stable way to target one active child.

The activation record is the compatibility anchor for future frames. If `FlowFrame` is added later, a public frame should lower into this same record rather than require a new runtime model.

`FlowScope<Definition, Target>` should be intentionally narrow:

- It identifies active content.
- It is typed by the content boundary so input can remain typed.
- It can become invalid after unwind or release.
- It does not expose whether the content is screen-backed, flow-backed, stack-backed, tab-backed, or container-backed.

The base API can decide whether invalid scopes no-op, assert in debug, or report failure. That policy is important, but it is not a reason to expose `FlowFrame` early.

## Direct Flow Authoring

Without public nodes or frames, ordinary flows are written directly in terms of flow operations.

```swift
let searchScope = scope.show(
    SearchScreen.create(initialState: .empty),
    using: .push()
) { output, searchScope in
    switch output {
    case .didSubmitQuery(let query):
        searchService.search(query) { result in
            Task { @MainActor in
                searchScope.send(.searchCompleted(result))
            }
        }

    case .didFinish:
        searchScope.unwind()

    case .didSelect(let food):
        searchScope.show(
            FoodDetailFlow(food: food),
            using: .push()
        ) { output, detailScope in
            switch output {
            case .closed:
                detailScope.unwind()
            }
        }
    }
}

searchScope.send(.restoreDraft(savedDraft))
```

This keeps the first public model small:

- Content is shown directly.
- Placement is explicit.
- Child output routes near the show site.
- The flow can still emit parent output directly.
- Targeted input can use the returned target-bound scope.

For simple flows, this may be enough. For moderately complex flows, private helper methods can group repeated authoring without adding public abstractions:

```swift
private func showSearch<Target: FlowableContent>(
    in scope: FlowScope<Self, Target>
) {
    scope.show(
        SearchScreen.create(initialState: .empty),
        using: .push(),
        onOutput: handleSearchOutput
    )
}
```

The base design should allow this style to feel first-class. If the direct style is readable in sample apps, Lucent can avoid adding public node/frame APIs until a clearer need appears.

## Placement

Placement should remain public in the base model. If placement is deferred, the base flow API will either grow one `show` overload per navigation variant or leak UIKit mechanics through flow code.

`Placement<Artifact>` owns presentation mechanics only:

- It receives an activated artifact.
- It puts that artifact into a target outlet or UI surface.
- It returns enough runtime information for unwind or release.
- It does not activate content.
- It does not observe output.
- It does not decide whether content is a screen or a flow.

```mermaid
flowchart LR
    Content["FlowableContent"] -->|"activates into"| Artifact["PlacementArtifact"]
    Placement["Placement<Artifact>"] -->|"places"| Artifact
    Flow["Flow"] -->|"chooses"| Placement
```

Keeping placement in the base layer also makes future nodes and frames simpler. A future node can package content plus placement, but placement does not need to know that a node exists.

## Deferred Node And Frame Layer

`FlowNode` and `FlowFrame` should be treated as an optional authoring layer over the base model.

Add `FlowNode` later if Lucent needs a reusable "thing a scope can show" value. The promotion trigger is repeated packaging of:

- Content factory.
- Placement.
- Output routing.
- Optional identity.
- Optional test-facing activation scopes.

Add `FlowFrame` later if direct flow authoring makes activation-local concerns feel scattered. The promotion trigger is repeated need to collect:

- Content creation.
- Placement policy.
- Output handling.
- Side effects tied to one active child.
- Cleanup.
- Stable identity.
- Local captures.

A future frame should lower to the base operation:

```swift
scope.show(frame)
```

should be equivalent in meaning to:

```swift
let content = frame.makeContent()
let contentScope = scope.show(
    content,
    using: frame.placement,
    onOutput: frame.outputHandler
)
frame.bind(contentScope)
```

This is not intended as literal implementation code. It records the ownership rule: a frame packages authoring concerns, while the base runtime still owns activation.

### Compatibility Rules

The base design should reserve these future extension points:

- `show(content, using:onOutput:)` remains public even if `show(node)` is added.
- A future `FlowNode` is accepted by overload, not by replacing raw-content show.
- A future `FlowFrame` is an authored node or node-like adapter, not the only way to show content.
- `FlowScope<Definition, Target>` remains the typed activation capability returned by `show`, or becomes the backing capability used by frame scopes.
- Placement remains separate from frame identity.
- Public APIs do not branch on screen-backed versus flow-backed content.

These rules keep node/frame adoption incremental. A flow can start direct and later extract one noisy activation into a frame without rewriting the rest of the flow.

## Promotion Criteria

The base-first approach should be evaluated against real sample flows before adding the deferred layer.

`Flow` alone is probably sufficient when:

- A flow has a small number of child activations.
- Output handling is local and short.
- Side effects mostly belong inside screen stores.
- Placement is simple and explicit.
- Tests can observe flow output or inspect UI state without named frame scopes.

`FlowFrame` becomes justified when:

- Output handling plus side effects starts to obscure the main flow.
- One active child needs lifecycle hooks or cancellation policy that is awkward to express at the show site.
- Tests need stable scopes for specific active children.
- Repeated content plus placement plus output handling wants to become a reusable unit.
- Helper methods are only hiding a missing concept rather than clarifying flow code.

`FlowNode` becomes justified when:

- The library needs a common value accepted by `show`.
- Builders need a single return shape for authored activation units.
- Client code wants to construct showable units independently from the moment they are shown.

The decision point should come from code written against sample flows, not from theoretical completeness.

## Verification And Risks

### Verification Notes

This design preserves the most important parts of the current Flow direction:

- Screens and flows share `FlowableContent`.
- Input and output remain the public message surfaces.
- Placement stays extensible.
- Every activation still has runtime identity and lifecycle.
- Future node/frame APIs can be added without changing what content is.

The design removes one early commitment:

- Public `FlowNode` and `FlowFrame` are not required in the first Flow version.

### Residual Risks

The direct `show` closure may become noisy faster than expected. If that happens, the deferred frame layer should be added rather than forcing teams into large helper methods.

Child-scoped side effects are the weakest part of the base-only model. Flow-scoped tasks and screen-store effects may cover many cases, but effects that truly belong to one active child are a strong signal for `FlowFrame`.

Target-bound scopes need careful failure semantics after unwind. This is a base-model problem either way; exposing frames early does not remove it.

Builder ergonomics may suffer without a node return type. That is acceptable for the first version if direct authoring is the primary API, but it is a likely reason to introduce `FlowNode` later.

### Detail Audit

The persistent decisions in this document are:

- Base Flow can ship without public node/frame concepts.
- The base must still maintain an internal activation record.
- Direct raw-content `show` remains a public first-class API.
- Placement is part of the base model.
- Future node/frame APIs must lower to the same activation runtime and remain additive.

The omitted details are intentional:

- Exact generic spelling.
- UIKit placement internals.
- Macro implementation.
- Test harness shape.
- Step-by-step implementation sequencing.
