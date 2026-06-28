# Lucent Flow Stress Test Bank

## Purpose

This document collects real-world flow scenarios that can be used later to pressure-test the Lucent flow design. The goal is not to implement these now. The goal is to keep a bank of concrete examples that exercise uncommon navigation, fan-out, side effects, frame-scoped concerns, targeted input, output routing, placement extensibility, and lifecycle cleanup.

Each scenario should be implemented later in at least two ways:

- A direct style using `scope.show(content, using:)` where possible.
- A framed style using `FlowFrame` when a node has local side effects, output handling, cleanup, or stable identity.

The design passes if these flows can be written without forcing excessive boilerplate, catch-all flow actions, fragile captures, or broad `default` handling of outputs.

## Stress Dimensions

- Root replacement and restoration.
- Push, modal, sheet, tab, split, and custom placements.
- Multiple active nodes at once.
- Side effects that feed input back into active content.
- Targeted input to another frame through a handle.
- Child outputs that trigger navigation, parent output, or local effects.
- Interactive dismissal and frame task cancellation.
- Deep links and external events routed into currently active content.
- Global links that interrupt the current UI, dismiss presentations, switch app areas, then continue navigation.
- Existing-stack resumption, where a flow should pop to an already-active frame instead of creating another instance.
- Placeholder flows that replace themselves after asynchronous loading.
- Presentation lifecycle events that produce meaningful flow output.
- External coordinators, SDKs, or bridge APIs that are not themselves Lucent flows.
- A single parent screen that can branch into no navigation, sheet, push, and child-owned alerts based on the selected item and child outcomes.
- Deep-linkable navigation stacks constructed from state, including nested destinations and focused form fields.
- Long-running session flows that combine timers, permissions, streaming input, alerts, and explicit save/discard outcomes.
- Frames that are lightweight enough to prefer over loose helper methods.
- Placement extensions defined outside Lucent.

## Flow 1: Authenticated Launch With Know Your Customer Gate

### Scenario

A banking app launches into a decision tree: logged-out users see login; logged-in users may need Know Your Customer verification (KYC), device trust, terms acceptance, or the main tab shell. KYC is the identity-verification process financial products use to confirm a customer's identity and satisfy compliance requirements. Some gates are full-screen root replacements, some are modals, and some require returning from an external app or browser.

### Topology

```mermaid
flowchart TB
    Launch["Launch Flow"]
    Launch --> Login["Login Screen"]
    Launch --> DeviceTrust["Device Trust Flow"]
    Launch --> KYC["KYC Flow"]
    Launch --> Terms["Terms Screen"]
    Launch --> Shell["Main Tab Shell Flow"]
    KYC --> External["External Identity Provider"]
```

### Navigation Pressure

- `Login` starts as a window root.
- Successful login may replace root with `MainTabShell`, or replace root with `KYC`.
- `DeviceTrust` may be presented full-screen over login.
- `KYC` may launch an external identity provider and resume from a callback.
- `Terms` may be a blocking modal that unwinds back to the shell after acceptance.

### Inter-Node Communication

- External callback sends input to the active `KYC` frame.
- Login output drives root replacement.
- Device trust output may send input back to login to retry authentication.
- The launch flow emits app-level output only after the main shell is ready.

### What This Tests

- Window root placement as a custom `Placement<UIViewController>`.
- Replacement as placement policy rather than a separate `replace` verb.
- Deep-link or external callback routing to active frame handles.
- Frame task cancellation if KYC is abandoned.
- Whether launch logic can stay readable without becoming a hand-rolled graph runtime.

## Flow 2: Money Transfer With Fraud Challenge

### Scenario

A user builds a bank transfer draft, selects source and destination accounts, enters amount, reviews fees, triggers fraud scoring, may complete an OTP challenge, and lands on a receipt. The draft screen should update when selection flows complete.

### Topology

```mermaid
flowchart TB
    Transfer["Transfer Flow"]
    Draft["Draft Screen"]
    Source["Source Account Picker"]
    Destination["Recipient Picker Flow"]
    Review["Review Screen"]
    Challenge["Fraud Challenge Modal"]
    Receipt["Receipt Screen"]

    Transfer --> Draft
    Draft --> Source
    Draft --> Destination
    Draft --> Review
    Review --> Challenge
    Review --> Receipt
```

### Navigation Pressure

- `Draft` is pushed.
- Source account picker is a sheet.
- Recipient picker may be a search flow pushed inside the same navigation stack.
- Fraud challenge is a full-screen modal that may unwind independently.
- Receipt may replace the transfer stack top, preventing the user from backing into a submitted draft.

### Inter-Node Communication

- Source picker output sends input back to the draft screen.
- Recipient picker output sends input back to the draft screen and may also trigger fee recalculation.
- Fraud challenge output sends input to review, then review submits.
- A fraud failure may send input to draft to mark the amount field invalid.

### What This Tests

- Two versions of `send`: current-frame input and targeted input to another active frame.
- Capturing a `FlowFrameHandle` for the draft frame without retaining the screen store directly.
- Multiple side effects producing inputs for the same active screen.
- Placement-defined replacement of review with receipt.
- Whether frame output handling avoids a monolithic `TransferFlow.Action`.

## Flow 3: Trading Order Ticket In A Split Workspace

### Scenario

An investing app shows a split workspace on larger devices: watchlist on the left, chart/details in the center, and an order ticket on the right. On phones, the same semantic flow collapses into push/pop navigation. Live market data updates several active nodes. Submitting an order may require a risk disclosure, buying-power refresh, or price movement confirmation.

### Topology

```mermaid
flowchart LR
    Watchlist["Watchlist"]
    Detail["Instrument Detail"]
    Ticket["Order Ticket"]
    Disclosure["Risk Disclosure"]
    Confirmation["Price Movement Confirmation"]
    Receipt["Order Receipt"]

    Watchlist --> Detail
    Detail --> Ticket
    Ticket --> Disclosure
    Ticket --> Confirmation
    Ticket --> Receipt
```

### Navigation Pressure

- Watchlist, detail, and ticket are active at the same time in split columns.
- On phones, watchlist pushes detail, detail pushes ticket, and unwinding follows normal stack behavior.
- The same flow logic should not branch heavily just because the placement adapts across size classes.
- Disclosure is a modal over the ticket column.
- Price movement confirmation is a popover or sheet.
- Receipt replaces the ticket column, while watchlist and detail remain active.

### Inter-Node Communication

- Watchlist selection sends input to detail and ticket.
- Live quote stream sends input to detail and ticket.
- Buying-power refresh side effect sends input to ticket.
- Disclosure acceptance sends input back to ticket.
- Ticket output may update detail with pending order state.

### What This Tests

- Fan-out with multiple active frames and outlets.
- Placement targeting split columns.
- Adaptive placement that maps the same logical nodes to split columns on larger devices and push/pop on phones.
- Targeted input to several active frames from one effect.
- Long-lived frame tasks and cancellation when an instrument changes.
- Whether Lucent can model workspace-style UI, not just linear push flows.

## Flow 4: Healthcare Appointment Scheduling

### Scenario

A patient schedules an appointment by selecting specialty, provider, location, date, insurance, and visit type. Availability updates asynchronously. Some providers require a referral, some require insurance verification, and telehealth visits require device readiness checks.

### Topology

```mermaid
flowchart TB
    Schedule["Scheduling Flow"]
    Search["Provider Search"]
    Calendar["Availability Calendar"]
    Insurance["Insurance Verification"]
    Referral["Referral Upload"]
    Telehealth["Telehealth Readiness"]
    Review["Appointment Review"]
    Confirmation["Confirmation"]

    Schedule --> Search
    Schedule --> Calendar
    Calendar --> Insurance
    Calendar --> Referral
    Review --> Telehealth
    Review --> Confirmation
```

### Navigation Pressure

- Provider search and calendar may appear side-by-side on larger devices.
- Insurance verification is a blocking sheet.
- Referral upload uses a document picker placement.
- Telehealth readiness is a child flow that may be full-screen.
- Confirmation unwinds the whole scheduling flow back to the care dashboard.

### Inter-Node Communication

- Provider selection sends input to calendar.
- Calendar slot selection sends input to review.
- Insurance verification sends input to both calendar and review.
- Referral upload result sends input to review.
- External deep link can preselect provider and date after the flow is already active.

### What This Tests

- Split placement plus modal child flows.
- Custom placement for system document picker.
- Multiple nodes reacting to the same external event.
- Flow-scoped side effects that update more than one frame.
- Unwinding an entire flow after confirmation.

## Flow 5: E-Commerce Checkout With Inventory Changes

### Scenario

A checkout flow has cart review, shipping address, delivery options, payment, promo code, fraud/risk check, and order confirmation. Inventory, tax, and delivery availability may change while the user is in the flow.

### Topology

```mermaid
flowchart TB
    Checkout["Checkout Flow"]
    Cart["Cart Review"]
    Address["Address Flow"]
    Delivery["Delivery Options"]
    Payment["Payment Flow"]
    Promo["Promo Sheet"]
    Risk["Risk Check"]
    Confirmation["Order Confirmation"]

    Cart --> Address
    Cart --> Delivery
    Cart --> Payment
    Cart --> Promo
    Payment --> Risk
    Risk --> Confirmation
```

### Navigation Pressure

- Cart is the root of the checkout stack.
- Address and payment are pushed child flows.
- Promo is a bottom sheet.
- Payment may launch Apple Pay or another external payment artifact.
- Confirmation replaces the checkout stack and emits completion to the app shell.

### Inter-Node Communication

- Address output updates cart and delivery options.
- Promo validation side effect updates cart totals.
- Inventory changes send input to cart and may invalidate delivery options.
- Payment authorization result sends input to risk check.
- Risk failure sends input back to payment or cart, depending on failure type.

### What This Tests

- Multiple active dependencies on a shared draft.
- External payment result routing.
- Replacement placement for submitted checkout.
- Side effects that invalidate active screens.
- Avoiding broad default output handling when many child flows can fail.

## Flow 6: Media Publishing Workflow

### Scenario

A creator edits a post, selects media, trims clips, uploads assets, edits metadata, previews the final result, and publishes. Uploads continue while the user moves between screens. Unsaved changes and upload cancellation must be handled carefully.

### Topology

```mermaid
flowchart TB
    Composer["Composer Flow"]
    Editor["Post Editor"]
    AssetPicker["Asset Picker"]
    ClipTrim["Clip Trim Flow"]
    Upload["Upload Progress Overlay"]
    Metadata["Metadata Screen"]
    Preview["Preview"]
    Publish["Publish Result"]

    Editor --> AssetPicker
    AssetPicker --> ClipTrim
    Editor --> Upload
    Editor --> Metadata
    Metadata --> Preview
    Preview --> Publish
```

### Navigation Pressure

- Editor is root.
- Asset picker may be a system picker placement.
- Clip trim is pushed or presented full-screen depending on media type.
- Upload progress is an overlay, not a normal push or modal.
- Preview may be full-screen and interactive.

### Inter-Node Communication

- Asset picker output sends input to editor and starts upload.
- Upload progress sends input to editor and preview.
- Clip trim result replaces the selected asset in editor.
- Metadata output updates preview.
- Interactive unwind from editor should ask about unsaved changes and cancel uploads if confirmed.

### What This Tests

- Overlay placement.
- Long-running frame tasks with progress inputs.
- System picker placement artifacts.
- Interactive unwind policy.
- Cleanup on frame release.

## Flow 7: CRM Work Order With Live Collaboration

### Scenario

A field-service CRM user edits a work order while receiving live updates from dispatch, comments from teammates, and status changes from a technician. The user can assign owners, add notes, upload photos, and open a map route.

### Topology

```mermaid
flowchart LR
    List["Work Order List"]
    Detail["Work Order Detail"]
    Assignment["Assignee Picker"]
    Comments["Comments Drawer"]
    Photo["Photo Upload Flow"]
    Map["Route Map"]

    List --> Detail
    Detail --> Assignment
    Detail --> Comments
    Detail --> Photo
    Detail --> Map
```

### Navigation Pressure

- List and detail are split-view columns.
- Comments is a drawer or side panel.
- Assignee picker is a search modal.
- Photo upload uses camera/library placement.
- Map may be an embedded child controller or external app bridge.

### Inter-Node Communication

- List selection sends input to detail.
- Live work-order updates send input to list and detail.
- Comment events send input to detail badge state.
- Assignee picker output updates detail and emits a flow output for analytics.
- Photo upload progress updates detail and comments.

### What This Tests

- Concurrent active screens with live event fan-out.
- Targeted sends to stale handles after a selected work order changes.
- Custom drawer placement.
- Frame identity and test handles.
- Cleanup of subscriptions when a work order detail frame unwinds.

## Flow 8: Travel Disruption Rebooking

### Scenario

A travel app detects a disrupted trip and guides the user through affected segments, passenger selection, alternate flight search, seat selection, payment difference, and confirmation. The flow may need to preserve state across app backgrounding and deep links from airline notifications.

### Topology

```mermaid
flowchart TB
    Disruption["Disruption Flow"]
    Summary["Affected Trip Summary"]
    Passenger["Passenger Selection"]
    Search["Alternate Flight Search"]
    Seats["Seat Selection"]
    Payment["Fare Difference Payment"]
    Confirm["Rebooking Confirmation"]

    Summary --> Passenger
    Passenger --> Search
    Search --> Seats
    Seats --> Payment
    Payment --> Confirm
```

### Navigation Pressure

- Summary may appear as an interrupting full-screen flow from anywhere in the app.
- Flight search can be tabbed by airport/date.
- Seat selection may be a custom canvas-like placement.
- Payment may launch an external payment challenge.
- Confirmation should unwind the interrupting flow and return the user to the trip detail.

### Inter-Node Communication

- Passenger selection sends input to flight search.
- Search result sends input to seats and payment estimate.
- Airline inventory updates may invalidate selected seats.
- Deep link from a push notification sends input to the active disruption flow.
- Payment challenge output sends input to confirmation or back to payment.

### What This Tests

- Interrupting full-screen placement from arbitrary app state.
- Tabbed child search within a larger flow.
- Custom artifact placement for seat maps.
- Deep-link routing into an already-active flow.
- Recovering after external challenge or background resume.

## Flow 9: Marketplace Dispute Resolution

### Scenario

A buyer opens a dispute for an order. The flow gathers evidence, starts a chat with the seller, offers refund choices, escalates to support, and may require identity or payment verification.

### Topology

```mermaid
flowchart TB
    Dispute["Dispute Flow"]
    Reason["Reason Screen"]
    Evidence["Evidence Upload"]
    Chat["Seller Chat"]
    Refund["Refund Options"]
    Support["Support Escalation"]
    Verify["Identity/Payment Verify"]
    Result["Resolution Result"]

    Reason --> Evidence
    Evidence --> Chat
    Chat --> Refund
    Refund --> Support
    Refund --> Verify
    Verify --> Result
```

### Navigation Pressure

- Evidence upload can be a camera/library/document picker flow.
- Chat may be a persistent drawer while other dispute screens are pushed.
- Support escalation may be a modal child flow.
- Verification may replace the current step and return to refund options.

### Inter-Node Communication

- Evidence upload progress sends input to reason and chat.
- Chat settlement offer sends input to refund options.
- Support escalation result sends input to dispute summary.
- Verification result resumes refund.
- Dispute status updates from the server can unwind the whole flow if resolved externally.

### What This Tests

- Persistent side panel plus stack navigation.
- Server event that invalidates the whole active flow.
- Cross-node input from chat to refund choices.
- Multiple system picker placements.
- Cleanup of uploads and chat subscriptions.

## Flow 10: Education Course Builder

### Scenario

An instructor builds a course module by editing lessons, adding media, creating quizzes, previewing student view, and publishing. Several editing panels can be active at once, and validation runs continuously.

### Topology

```mermaid
flowchart LR
    Outline["Module Outline"]
    Lesson["Lesson Editor"]
    Media["Media Library"]
    Quiz["Quiz Builder"]
    Preview["Student Preview"]
    Publish["Publish Review"]

    Outline --> Lesson
    Lesson --> Media
    Lesson --> Quiz
    Lesson --> Preview
    Preview --> Publish
```

### Navigation Pressure

- Outline, lesson editor, and preview can be active in a three-column layout.
- Media library is a drawer or sheet.
- Quiz builder is a nested flow.
- Publish review is a blocking modal that may send validation failures back to active editors.

### Inter-Node Communication

- Outline selection sends input to lesson editor and preview.
- Lesson edits send input to preview.
- Quiz validation sends input to publish review.
- Publish review sends input back to the specific invalid editor frame.
- Background autosave sends input to outline and lesson editor.

### What This Tests

- Multi-column fan-out.
- Continuous parent-mediated communication between editors and preview.
- Targeted sends to a specific invalid editor.
- Autosave side effects scoped to active content.
- Whether complex editor workflows still feel lightweight with frames.

## Flow 11: Sports App Global Link Router

### Scenario

A live sports app receives universal links and push-notification taps while the user may be anywhere in the app. Links can target a live game, a team page, a player profile, ticket details, notification settings, or a special event hub. The router may need to dismiss currently presented content, switch tabs, wait for a selected app area to become ready, then push or present the target destination.

### Topology

```mermaid
flowchart TB
    Router["Global Link Router"]
    Current["Current UI State"]
    Tabs["App Tab Shell"]
    Game["Live Game Flow"]
    Team["Team Hub"]
    Player["Player Profile"]
    Tickets["Ticket Detail"]
    Settings["Notification Settings"]

    Router --> Current
    Router --> Tabs
    Tabs --> Game
    Tabs --> Team
    Team --> Player
    Tabs --> Tickets
    Tabs --> Settings
```

### Navigation Pressure

- Some links dismiss the currently presented modal before routing.
- Some links switch tabs without animation, then push into that tab's navigation stack.
- Some links present a full-screen flow over the current tab.
- Some links should be ignored or queued while a sensitive blocking flow is active.
- Some links target content that may already be visible.

### Inter-Node Communication

- The router sends input to the tab shell to select a tab.
- The router may send input to an already-active game or team frame after switching tabs.
- If a blocking flow is active, the router records or rejects the link instead of navigating immediately.
- A link that requires network resolution starts a side effect, then routes after the resolved target is known.

### What This Tests

- App-wide routing that is broader than one child flow.
- Interrupting navigation that dismisses, switches tabs, and continues.
- Link suppression or queueing while sensitive frames are active.
- Whether Lucent needs a first-class way to route external events into active frames.
- Whether placement can express "select app area, then push" without leaking tab-shell internals everywhere.

## Flow 12: Sports Highlight Loader

### Scenario

A user opens a highlight video from a feed. The app first shows a skeleton player while it loads media metadata. The result may be a standard video player, an audio-only player, a premium access gate, or an error screen. Retrying from the error screen should either update the existing error node or replace it with loading again.

### Topology

```mermaid
flowchart TB
    Highlight["Highlight Loader Flow"]
    Skeleton["Skeleton Player"]
    Error["Error Screen"]
    Video["Video Player"]
    Audio["Audio Player"]
    Gate["Premium Gate"]

    Highlight --> Skeleton
    Skeleton --> Error
    Skeleton --> Video
    Skeleton --> Audio
    Skeleton --> Gate
    Error --> Skeleton
```

### Navigation Pressure

- The skeleton is pushed immediately.
- The skeleton is replaced in-place by the realized player, premium gate, or error screen.
- Retry from error may update the existing error screen if the same frame is still active.
- A successful load should release the loader frame so the realized player owns the new lifetime.

### Inter-Node Communication

- Loading completion sends input to the skeleton or loader frame.
- Retry output starts another load.
- Error output may update the active error screen with a newer failure.
- A premium gate output may unwind back to the feed or show account upgrade.

### What This Tests

- Async placeholder replacement.
- Replacement of the top placed artifact without a separate flow verb.
- Frame lifetime transfer from loader to realized content.
- Updating an already-active error node through input rather than direct store capture.
- Task cancellation if the user unwinds before loading completes.

## Flow 13: Player Profile Existing Stack Resumption

### Scenario

A sports app can open player profiles from many places: roster, live game, search, fantasy lineup, and news articles. If the requested player profile is already in the current navigation stack, the app should pop back to it and update its selected section instead of pushing a duplicate profile.

### Topology

```mermaid
flowchart LR
    Source["Any Source"]
    Stack["Navigation Stack"]
    Existing["Existing Player Profile"]
    New["New Player Profile"]
    Section["Selected Section Input"]

    Source --> Stack
    Stack --> Existing
    Stack --> New
    Existing --> Section
```

### Navigation Pressure

- If the target profile exists, pop to that frame.
- If not, push a new profile frame.
- The target profile may need to select a section such as stats, bio, news, or game log after being resumed.
- The app should avoid duplicate instances for the same player unless explicitly requested.

### Inter-Node Communication

- The router needs to identify active profile frames by stable identity.
- Resuming an existing frame sends input to update the selected section.
- Pushing a new frame passes initial state for player identity and selected section.
- If a stale handle is found, the router should discard it and create a new frame.

### What This Tests

- Stable frame identity and lookup.
- Pop-to-existing placement behavior.
- Targeted input to an already-active frame after navigation.
- Handle invalidation after unwind.
- Avoiding duplicate flows for the same semantic destination.

## Flow 14: Stadium Seat Upgrade With External Bridge

### Scenario

A stadium app lets a user upgrade seats during an event. The Lucent flow owns the upgrade screens, but seat-map rendering and payment authorization are provided by external coordinator or SDK objects that are not Lucent flows. Sheet dismissal should count as a meaningful result because it may abandon a reserved seat hold.

### Topology

```mermaid
flowchart TB
    Upgrade["Seat Upgrade Flow"]
    Offers["Upgrade Offers"]
    SeatMap["External Seat Map Coordinator"]
    Payment["External Payment SDK"]
    Hold["Seat Hold Timer"]
    Receipt["Upgrade Receipt"]
    Abandoned["Abandoned Hold Cleanup"]

    Offers --> SeatMap
    SeatMap --> Hold
    Hold --> Payment
    Payment --> Receipt
    Hold --> Abandoned
```

### Navigation Pressure

- Offers are presented as a sheet over the event screen.
- Seat map is driven by an external coordinator that returns selected seats through a callback.
- Payment authorization uses an external SDK artifact.
- Interactive sheet dismissal should release any active seat hold.
- Successful payment replaces the upgrade sheet with a receipt.

### Inter-Node Communication

- External seat-map callback sends input to the offer frame.
- Seat hold timer sends input to offers and payment.
- Payment result sends input to receipt or back to offers with a failure.
- Presentation dismissal emits an abandonment output and runs cleanup.

### What This Tests

- Interop with non-Lucent coordinators and SDKs.
- Presentation lifecycle events as meaningful flow outputs.
- Timer-scoped side effects tied to frame lifetime.
- Cleanup on interactive dismissal.
- Whether placement artifacts can include or wrap external UI objects.

## Flow 15: Training Plan Dashboard With Many Child Editors

### Scenario

A training app shows a weekly plan dashboard. From the dashboard, users can edit a workout, bulk-add exercises, review a week summary, fast-log a completed workout, or open a recovery recommendation. Most child flows return changes that should update the original dashboard without recreating it.

### Topology

```mermaid
flowchart TB
    Dashboard["Weekly Plan Dashboard"]
    Edit["Workout Editor"]
    Bulk["Bulk Add Exercises"]
    Summary["Week Summary"]
    FastLog["Fast Log"]
    Recovery["Recovery Recommendation"]

    Dashboard --> Edit
    Dashboard --> Bulk
    Dashboard --> Summary
    Dashboard --> FastLog
    Dashboard --> Recovery
```

### Navigation Pressure

- Dashboard is pushed or tab-rooted.
- Editors are usually presented with navigation embedding.
- Week summary may be over-full-screen.
- One child may dismiss and immediately present another child.
- Some child flows update dashboard state without changing navigation.

### Inter-Node Communication

- Dashboard frame handle is retained by the parent flow.
- Edit output sends updated plan input to dashboard.
- Bulk-add output sends tracked items input to dashboard.
- Week summary output may dismiss summary and show bulk-add.
- Fast-log output sends completion input to dashboard and unwinds.
- Recovery output may update dashboard badges.

### What This Tests

- Many children updating one parent frame.
- Targeted `send(_:to:)` as the replacement for direct controller/store capture.
- Dismiss-then-present sequencing.
- Avoiding `default` in broad child-output switches.
- Whether frames reduce helper-method clutter instead of adding ceremony.

## Flow 16: Smart Venue Network Settings

### Scenario

A venue-operations app lets a staff member manage nearby private networks for event hardware. The main screen lists available networks, highlights the selected network, and branches into different user experiences depending on the selected network: immediate selection, a connection sheet, a pushed detail screen, or a destructive confirmation.

### Topology

```mermaid
flowchart TB
    Settings["Network Settings"]
    Connect["Connect Sheet"]
    Incorrect["Incorrect Password Alert"]
    Detail["Network Detail"]
    Forget["Forget Confirmation Alert"]

    Settings --> Connect
    Connect --> Incorrect
    Settings --> Detail
    Detail --> Forget
```

### Navigation Pressure

- Tapping an unsecured network updates selection without navigation.
- Tapping a secured, unselected network presents a connection form in a navigation-wrapped sheet.
- Tapping the selected network pushes a detail screen.
- Tapping an info accessory pushes the same detail screen without selecting the network first.
- Connection and detail screens each own local alerts.
- Successful connection or confirmed forget dismisses the active destination and updates parent state.

### Inter-Node Communication

- The connection node runs an async join attempt.
- A failed join presents a local alert without unwinding the sheet.
- A successful join sends input/output to the parent settings node to set the selected network and dismiss the sheet.
- The detail node confirms a destructive forget action through an alert, then tells the parent to clear selection and unwind.

### What This Tests

- Multiple destination shapes from one parent: no navigation, sheet, push, and alert.
- Imperative flow code that still reads clearly when one user action can choose different placement paths.
- Nested presentation owned by child nodes.
- Child-to-parent updates that also dismiss the child.
- Whether closure-style callbacks from small child models should become outputs, inputs, or frame-local handlers.

## Flow 17: Team Standup Recorder

### Scenario

A collaboration app manages recurring team standups. Users can create a standup, edit details, view past sessions, and start a live recording session. The recording flow requests permissions, runs a timer, streams transcript updates, advances speakers, and asks the user whether to save or discard when ending early.

### Topology

```mermaid
flowchart TB
    List["Standup List"]
    Add["Add Standup Sheet"]
    Detail["Standup Detail"]
    Edit["Edit Sheet"]
    Past["Past Session Detail"]
    Record["Recording Session"]
    Permission["Permission Alert"]
    End["End Session Alert"]

    List --> Add
    List --> Detail
    Detail --> Edit
    Detail --> Past
    Detail --> Record
    Detail --> Permission
    Record --> End
```

### Navigation Pressure

- The root can be launched with a prebuilt navigation path, such as list -> detail -> recording.
- Add and edit are sheets with their own navigation containers.
- Detail can push a read-only past session.
- Starting a recording pushes a long-running session screen.
- Permission denial presents an alert that may continue without recording, open system settings, or cancel.
- Ending a recording presents an alert that can save, discard, or resume.
- Save/delete outcomes may mutate shared state, then dismiss the current screen after a short delay.

### Inter-Node Communication

- The list and detail nodes share the same underlying standup state.
- Add/edit forms use local draft state before committing back to shared state.
- Detail starts recording by appending to the navigation path rather than presenting a modal.
- Recording runs concurrent timer and transcript tasks.
- Recording sends saved session data back into shared state.
- Deleting the current standup causes the detail node to dismiss itself.

### What This Tests

- Deep-linkable stack construction from explicit state.
- Shared mutable state across list, detail, edit, and recording nodes.
- Draft editing with commit/cancel semantics.
- Permission-gated navigation and system-settings escape hatches.
- Long-running frame tasks with streaming input and save/discard outcomes.
- Whether Lucent can represent path-driven SwiftUI-style navigation as well as UIKit placement.

## Later Evaluation Checklist

For each flow implementation attempt, record:

- Which nodes were raw `FlowableContent` and which became `FlowFrame`.
- Which placements were built-in versus client-defined.
- Whether a flow action enum was avoided.
- Whether output handling stayed local and explicit.
- Whether any output switch needed `default`.
- Whether targeted sends required awkward handle management.
- Whether frame cleanup and task cancellation were obvious.
- Whether tests could identify frames without depending on runtime internals.
- Whether the resulting code felt simpler than a Lasso-style helper-function flow.
