# Lucent Flow Design

## Motivation

Lucent currently has a formal model for screens, but not yet for the larger units that compose screens into user journeys. Lasso provided that composition layer through flows, screen placers, output observation, and child flow orchestration. It worked well enough to shape real applications, but the larger apps also exposed pressure points: app-wide navigation escaped the flow API, some launch flows became hand-rolled graph runtimes, parent screens were updated through captures beside screen creation helpers, and custom placement behavior accumulated outside the core model.

The goal for Lucent is to add a formal notion of `Flow` without losing the small, direct feel of the current screen API. A flow should describe how content becomes active, how outputs are handled, how side effects are scoped, and how active content is shown or unwound. Replacement remains possible, but as placement policy rather than a separate flow verb. It should also avoid forcing every flow into a single reducer-like action enum when local output routing would be clearer.

## Assumptions

- Lucent remains a Swift library for Apple UI applications.
- The existing `ScreenDefinition` model remains the conceptual base for leaf screens.
- A flow may be stack-like, but it is not necessarily linear. Tabs, split screens, presented content, and replacement roots are all valid flow shapes.
- A screen and a flow should look the same from outside the content boundary.
- Side effects may belong inside a screen store, or they may belong to a flow frame that exists only because one piece of content is active.
- Flow frames should be useful and lightweight, but optional.
- Public API should avoid leaking whether active content is screen-backed, flow-backed, or container-backed.
- Placement is a public extension point. Client codebases should be able to define placement behavior that Lucent does not know about.

## System Context

### Characterization

This is primarily a public API and runtime-boundary design. The hard part is not navigation mechanics alone. The hard part is defining the boundaries between screens, flows, outputs, inputs, side effects, and placement without making ordinary flow code heavy.

```mermaid
flowchart LR

    Flow -->|"Show"| Child["FlowableContent"]
    Flow -->|"Input"| Child
    Child -->|"Output"| Flow
```

### Lasso Lessons

Lasso established the useful baseline:

- A flow starts content.
- A flow observes content output.
- A flow places screens or child flows.
- A flow may emit its own output to a parent.
- Placement can be composed through objects like `ScreenPlacer`.

The real-world rough edges were just as important:

- App-wide navigation often escaped into global protocols or singleton-like bridges.
- Some launch/navigation flows became graph runtimes instead of Lasso `Flow` values.
- Parent screen updates from child outputs often lived near leaf screen creation helpers, which mixed local side effects, captures, and navigation.
- Applications needed placement variants beyond the core helpers, such as root replacement, full-screen embeddings, no-animation pushes, tab roots, page placement, and `hidesBottomBarWhenPushed`.
- Tests sometimes depended on retained child flow properties and direct output dispatch.

### Boundary

In scope:

- `FlowableContent` as the shared outside shape for screens and flows.
- `Input` and `Output` as the public message boundary.
- `FlowFrame` as an optional authoring unit over one active piece of content.
- Flow-scoped side effects and their relationship to active content.
- Placement and fan-out as flow concerns.

Out of scope for this design pass:

- Exact UIKit implementation details.
- The final test harness API.
- Full macro implementation details.
- A complete migration plan from Lasso.

## Guiding Principles

- From outside, a screen and a flow should not be philosophically different.
- A screen is leaf content. A flow is composite content.
- Both screens and flows are `FlowableContent`.
- `Output` is the upward message surface.
- `Input` is the downward message surface.
- `Action` remains an internal screen-store message type.
- A flow should not require one catch-all `Action` enum for every child output.
- Public API should expose flow operations, not content storage kind.
- Placement should be represented as a value, not as an expanding list of `FlowScope` overloads.
- `FlowableContent` and placement are separate ideas: content defines lifecycle, message boundaries, and the artifact it activates into; placement defines how that artifact is put onscreen.
- A `FlowFrame` should collect local active-content concerns, not become a mini-flow.
- Every shown piece of content has an internal activation record, but named frames are optional authoring structure.
- Side effects should feed back through explicit inputs or flow operations, not by reaching through arbitrary captured stores.

## Flowable Content

`FlowableContent` describes a capability. It does not imply ownership by a flow.

```swift
@MainActor
public protocol FlowableContent {
    associatedtype Input: Sendable = Never
    associatedtype Output: Sendable = Never
    associatedtype PlacementArtifact
}
```

A `Screen` conforms as leaf content. A `Flow` conforms as composite content.

```mermaid
flowchart TB
    Content["FlowableContent"] --> Screen["Screen"]
    Content --> Flow["Flow"]
    Flow -->|"activates"| Child["FlowableContent"]
```

The outside contract is the same for both:

- A parent may send `Input` to active content.
- Active content may emit `Output` to its parent.
- The parent may show or unwind active content through flow operations.

This gives Lucent a stable boundary while still allowing screens and flows to have different internals.

This should probably remain `FlowableContent`, not `PlaceableContent`. The type is not only about being put onscreen. It is also about being activated, observed, sent input, released, and possibly composed. Placement is one operation a flow performs on content; it is not the whole content contract.

`PlacementArtifact` is the bridge between content and placement. A screen or flow can activate into a UIKit artifact such as a `UIViewController`, while placement remains responsible only for putting that artifact onscreen.

## Screen Inputs

For screens, `Input` is the public downward subset of `Action`.

That means an input is not a separate behavior path. It is an externally-sendable action. The screen store still routes the resulting action through normal action handling.

```swift
public protocol ScreenDefinition: Sendable {
    associatedtype State: Sendable
    associatedtype Action: Sendable
    associatedtype Input: Sendable = Never
    associatedtype Output: Sendable

    static var inputToAction: @Sendable (Input) -> Action { get }
}
```

The default `Input` is `Never`, which keeps simple screens simple.

### `@Input`

Most screen inputs should be expressible by marking action cases:

```swift
@Inputs
enum Action: Sendable {
    case view(ViewAction)

    @Input
    case searchCompleted(Result<[Food], Error>)

    @Input
    case trackingCompleted(Food)
}
```

This would synthesize:

```swift
enum Input: Sendable {
    case searchCompleted(Result<[Food], Error>)
    case trackingCompleted(Food)
}

static var inputToAction: @Sendable (Input) -> Action {
    {
        switch $0 {
        case .searchCompleted(let result):
            .searchCompleted(result)
        case .trackingCompleted(let food):
            .trackingCompleted(food)
        }
    }
}
```

This mirrors Lucent's existing `@ViewActions` and `@ViewFacing` pattern. The case-level `@Input` is the concept users care about. The enum-level generator may be needed mechanically so the macro can collect all marked cases and synthesize one `Input` enum plus one mapper.

Screens that need a public input shape different from their internal action shape can still declare `Input` and `inputToAction` manually.

### Input Usage

Use `Input` for messages that arrive after content activation:

- Async work completed by a flow frame.
- A child flow completed and the parent screen should update.
- An external refresh event.
- A deep-link or app event routed to active content.
- A selected date, account, or context changed outside the screen.

Do not use `Input` for:

- Initial configuration. That belongs in initial state or flow construction.
- Ordinary button taps. Those are view actions.
- Arbitrary state mutation from outside.
- Exposing every internal action case.

## Flow

A `Flow` is composite `FlowableContent`. It activates other `FlowableContent`, observes outputs, performs flow-scoped side effects, and emits its own outputs.

The core flow operation is not "dispatch action." The core operation is "change active content" or "emit output."

Examples of flow operations:

- Show a flow node.
- Unwind content.
- Send input to active content.
- Emit output to the parent.
- Start a scoped side effect.

Child outputs should usually route directly into those operations:

```swift
scope.show {
    FlowFrame("search") {
        SearchScreen.create(initialState: .empty)
    }
    .placement(.push())
    .onOutput { output, frame in
        switch output {
        case .didFinish:
            frame.unwind()
        case .didSelect(let food):
            frame.show(FoodDetailFlow(food: food), using: .push())
        }
    }
}
```

A reducer-style flow action layer can exist later as an adapter, but it should not be the core requirement.

## Flow Nodes

A `FlowNode` is anything a scope can show.

This is distinct from `FlowableContent`. Content is the screen or child flow boundary. A node is an authored activation unit. Raw content can be lifted into an anonymous node by pairing it with a placement. A `FlowFrame` is an authored node with local concerns attached.

```mermaid
flowchart TB
    Scope["Flow scope"] -->|"show"| Node["FlowNode"]
    Node -->|"activates"| Content["FlowableContent"]
    Content -->|"produces"| Artifact["PlacementArtifact"]
    Node -->|"uses"| Placement["Placement<Artifact>"]
```

Roughly:

```swift
public protocol FlowNode<Definition> {
    associatedtype Definition: FlowDefinition
}

public struct PlacedContentNode<Definition: FlowDefinition, Content: FlowableContent>: FlowNode {
    public init(
        _ content: Content,
        using placement: Placement<Content.PlacementArtifact>
    )
}

extension FlowFrame: FlowNode { }
```

The real protocol may carry internal activation requirements or be backed by type erasure. The important public idea is that a node is showable, while content remains the input/output boundary.

This gives `show` one conceptual input:

```swift
scope.show(node)
```

Ergonomic overloads can still lift raw content into a node:

```swift
scope.show(SearchScreen.create(), using: .push())
```

That overload should be understood as sugar for constructing an anonymous `PlacedContentNode`.

### Result Builders

Result builders can hide tedious generic return types without making `FlowFrame` pretend to be content.

For content factories, a builder can make opaque content returns work across simple branches:

```swift
@FlowableContentBuilder
private func launchContent(isLoggedIn: Bool) -> some FlowableContent {
    if isLoggedIn {
        HomeFlow()
    } else {
        LoginFlow()
    }
}
```

The branches still need to produce compatible `Input`, `Output`, and `PlacementArtifact` types, either through a static conditional wrapper or through type erasure.

For authored flow nodes, a node builder is more useful:

```swift
@FlowNodeBuilder
private func searchNode() -> some FlowNode<Self> {
    FlowFrame("search") {
        SearchScreen.create(initialState: .empty)
    }
    .placement(.pushHidingBottomBar())
    .onOutput { output, frame in
        switch output {
        case .selected(let food):
            frame.emit(.selectedFood(food))
        case .cancelled:
            frame.unwind()
        }
    }
}
```

The call site stays small:

```swift
scope.show(searchNode())
```

The same builder can also work inline:

```swift
scope.show {
    FlowFrame("search") {
        SearchScreen.create(initialState: .empty)
    }
    .placement(.push())
    .onOutput { output, frame in
        // Handle output locally.
    }
}
```

The rough scope shape:

```swift
public func show<Node: FlowNode>(
    _ node: Node
) where Node.Definition == Definition

public func show<Node: FlowNode>(
    @FlowNodeBuilder _ build: () -> Node
) where Node.Definition == Definition
```

This keeps the authoring model terse while preserving the separation of responsibilities:

- `FlowableContent` is the screen or flow boundary.
- `Placement<Artifact>` puts activated artifacts onscreen.
- `FlowFrame` packages local activation concerns.
- `FlowNode` is the thing a scope can show.
- Builders improve syntax; they do not change the runtime model.

## Flow Frames

A `FlowFrame` collects the concerns that exist because one piece of `FlowableContent` is active.

It is optional authoring structure over a required internal activation record.

Every `show` creates an internal frame. A named `FlowFrame` is useful when one active node has enough local concerns that a loose helper function starts to feel messy.

```mermaid
stateDiagram-v2
    [*] --> Defined
    Defined --> Active
    Active --> HandlingOutput
    HandlingOutput --> Active
    Active --> RunningEffect
    RunningEffect --> Active
    Active --> Released
    Released --> [*]
```

A frame may collect:

- Content creation.
- Placement policy.
- Output handling.
- Scoped side effects.
- Cleanup.
- Local captures.
- Stable identity.
- Test handles.

A frame should not own:

- The whole flow graph.
- Parent flow state.
- Whether content is screen-backed or flow-backed.
- Broad application navigation.

If a frame grows into a graph, it should become a child flow.

### Frame Shape

The rough API shape:

```swift
@MainActor
public struct FlowFrame<Definition: FlowDefinition, Content: FlowableContent> {
    public init(
        _ name: String? = nil,
        makeContent: @escaping @MainActor () -> Content
    )

    public func placement(_ placement: Placement<Content.PlacementArtifact>) -> Self

    public func onActivate(
        _ handler: @escaping @MainActor (FlowFrameScope<Definition, Content>) -> Void
    ) -> Self

    public func task(
        _ operation: @escaping @MainActor (FlowFrameScope<Definition, Content>) async -> Void
    ) -> Self

    public func onOutput(
        _ handler: @escaping @MainActor (Content.Output, FlowFrameScope<Definition, Content>) -> Void
    ) -> Self

    public func onRelease(
        _ handler: @escaping @MainActor (FlowFrameScope<Definition, Content>) -> Void
    ) -> Self
}
```

The scope provides the flow operations available to the frame:

```swift
@MainActor
public struct FlowFrameScope<Definition: FlowDefinition, Content: FlowableContent> {
    public var id: FlowFrameID { get }

    public func send(_ input: Content.Input)
    public func send<Target: FlowableContent>(
        _ input: Target.Input,
        to handle: FlowFrameHandle<Target>
    )
    public func emit(_ output: Definition.Output)

    public func show<Node: FlowNode>(
        _ node: Node
    ) where Node.Definition == Definition

    public func show<Node: FlowNode>(
        @FlowNodeBuilder _ build: () -> Node
    ) where Node.Definition == Definition

    public func show<C: FlowableContent>(
        _ content: C,
        using placement: Placement<C.PlacementArtifact>
    )

    public func unwind(animated: Bool = true)
}
```

The conceptual scope surface is `send`, `emit`, `show`, and `unwind`. The raw-content `show` overload is sugar for constructing an anonymous `FlowNode`.

There are two `send` shapes:

- `send(_:)` sends input to the content activated by the current frame.
- `send(_:to:)` sends input to another active frame through a typed handle.

```swift
public struct FlowFrameHandle<Content: FlowableContent> {
    public let id: FlowFrameID
}
```

The exact generic shape of handle-based sending may need refinement, but the semantic point is stable: frame-scoped side effects feed back through typed input rather than captured stores.

`unwind` is the flow-level removal operation. A frame should know how it entered the UI because the placement result records that. For a push, unwind may pop. For a presentation, unwind may dismiss. For a replacement, unwind follows the placement's policy.

## Side Effects

Side effects can live in two places:

- Inside a screen store, when the effect is part of handling a screen action.
- Inside a flow frame, when the effect exists because that active content exists.

Flow-frame effects should feed back through flow operations:

```mermaid
sequenceDiagram
    participant Screen
    participant Frame
    participant Service
    participant Store

    Screen->>Frame: Output
    Frame->>Service: Start side effect
    Service-->>Frame: Result
    Frame->>Store: Input
    Store->>Store: Action handling
```

Example:

```swift
FlowFrame("search") {
    SearchScreen.create(initialState: .empty)
}
.onOutput { output, frame in
    switch output {
    case .didSubmitQuery(let query):
        frame.task {
            let result = await searchService.search(query)
            await frame.send(.searchCompleted(result))
        }
    case .didCancel:
        frame.unwind()
    }
}
```

The important boundary is that the effect does not reach into a captured store to mutate the screen. It sends a typed input to the active content. The screen maps that input to an internal action and handles it normally.

Frame-scoped effects should be tied to frame lifetime. Releasing the frame should cancel active frame tasks unless the API explicitly opts into detached work.

## Placement

`Placement<Artifact>` is the abstraction for how an activated artifact is put onscreen.

The type should be public and extensible. Lucent can provide common placements, but client codebases should be able to define application-specific placements without waiting for Lucent to add every variation.

```swift
@MainActor
public struct Placement<Artifact> {
    public init(
        _ place: @escaping @MainActor (Artifact, PlacementScope) -> PlacementResult
    )
}
```

The exact shape of `Artifact`, `PlacementScope`, and `PlacementResult` still needs implementation design. The durable idea is that placement is a value that packages presentation mechanics. It does not activate content and it does not observe content output.

Common Lucent-provided placements might include:

- Push.
- Present.
- Replace root.
- Replace top.
- Embed in navigation.
- Set tab root.
- Set split column.
- Dismissible presentation.

Client code can add placements for local conventions:

```swift
extension Placement where Artifact == UIViewController {
    static func pushHidingBottomBar(animated: Bool = true) -> Self {
        Placement { viewController, scope in
            viewController.hidesBottomBarWhenPushed = true
            scope.navigationController.pushViewController(viewController, animated: animated)
            return .placed
        }
    }
}
```

That single placement works for any `FlowableContent` whose placement artifact is `UIViewController`, whether the content is a screen or a child flow.

This keeps `FlowScope` small. Instead of growing one overload for every presentation variant, scope accepts a placement value:

```swift
scope.show(SearchScreen.create(), using: .push())
scope.show(ProfileFlow(userID: id), using: appShell.detailColumn)
scope.show(LoginFlow(), using: .windowRoot(window))
```

Frames can also carry placement so the eventual show call stays minimal:

```swift
FlowFrame("search") {
    SearchScreen.create(initialState: .empty)
}
.placement(.pushHidingBottomBar())
```

`FlowFrameKind` should not be public. Knowing that a frame is screen-backed, flow-backed, stack-backed, tab-backed, or container-backed is runtime storage detail. The public API should describe placement policy and target outlet, not require users to branch on frame kind.

### Fan-Out

Fan-out should be modeled as active content in outlets or branches, not as frame kinds. Placement is the mechanism that targets those outlets.

```mermaid
flowchart TB
    Flow["Flow"]
    Flow --> Root["Root outlet"]
    Flow --> TabA["Tab A outlet"]
    Flow --> TabB["Tab B outlet"]
    TabA --> AFrame["Active frame"]
    TabB --> BFrame["Active frame"]
```

## Addendum: Frame As Content Adapter

One possible future simplification is to remove placement and parent-flow commands from `FlowFrame`, then make `FlowFrame` itself conform to `FlowableContent`.

In that shape, a frame would be a pure adapter around child content:

```swift
private func searchFrame() -> some FlowableContent {
    FlowFrame {
        SearchScreen.create(initialState: .empty)
    }
    .onOutput { output, frame in
        switch output {
        case .submittedQuery(let query):
            frame.task {
                let result = await searchService.search(query)
                await frame.send(.searchCompleted(result))
            }

        case .selectedFood(let food):
            frame.emit(.selectedFood(food))
        }
    }
}
```

Then placement would always live at the show site:

```swift
scope.show(searchFrame(), using: .pushHidingBottomBar())
```

This has an appealing responsibility split:

- `FlowFrame` adapts child output, runs local effects, and sends input back to its child.
- `FlowScope` owns navigation through `show` and `unwind`.
- `Placement` owns presentation mechanics.

The risk is that it may trade one public abstraction for many small output types. If every frame needs to expose a new parent-meaningful output, clients may end up creating extra frame output enums and boilerplate mapping. That moves away from the original lightweight, laissez-faire frame idea, where a frame can locally observe child output, perform side effects, and directly use flow commands when that is the least ceremonial expression.

This is worth keeping as a future direction if `FlowNode` proves too heavy, but it should not replace the current design yet.

## Open Design Questions

- What exact shape should `Screen` take once input is typed: `Screen<Input, Output>`, `Screen<Output, Input = Never>`, or `Screen<Module>`?
- Should `FlowDefinition` mirror `ScreenDefinition`, or should flows be plain types that conform directly to `FlowableContent`?
- Should macro naming be `@Inputs` plus `@Input`, matching the existing `@ViewActions` pattern, or should Lucent try to make case-level `@Input` stand alone if Swift macros allow it?
- What is the exact lifetime policy for frame tasks, especially when content is unwound or dismissed interactively by UIKit?
- What is the exact shape of `PlacementArtifact`, `PlacementScope`, and `PlacementResult`?
- What exact handle API should support targeted `send(_:to:)`, and how should handles behave after their frames unwind?
- What exact protocol and wrapper types should back `FlowNode`, `PlacedContentNode`, `FlowNodeBuilder`, and `FlowableContentBuilder`?
- Should raw-content `show(content, using:)` remain as public sugar, or should all nontrivial activation go through explicit nodes/builders?
- How much of the built-in placement catalog should be UIKit-specific versus abstract enough for future SwiftUI/AppKit surfaces?
- What test handles should frames expose without encouraging tests to couple to runtime internals?

## Current Position

The design position so far:

> A `Flow` activates `FlowableContent`. A `Screen` is leaf `FlowableContent`; a child `Flow` is composite `FlowableContent`. `Input` is the public downward message surface. `Output` is the public upward message surface. For screens, `Input` is usually a macro-synthesized subset of `Action`. `Placement<Artifact>` is the extensible value that describes how an activated artifact is put onscreen. A `FlowNode` is anything a scope can show. A `FlowFrame` is an authored node over one active content activation, useful for collecting placement, output handling, side effects, cleanup, captures, and identity without forcing those concerns into loose helper methods or a monolithic flow action enum. Frame scopes expose two input paths: `send(_:)` to the current frame's content and `send(_:to:)` to another active frame through a typed handle. Result builders can hide generic frame and content return types while preserving those boundaries.
