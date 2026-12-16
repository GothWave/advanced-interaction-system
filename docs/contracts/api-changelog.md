# API change log

The API remains pre-1.0 and follows the patch policy in `core-api.md`.

## 0.1.27 — Roadmap phases 02–27

Consolidated the compatible contract additions introduced while implementing phases 02–27: shared payload/results, component/world APIs, detectors and selection, conditions, execution/session contracts, channels, ownership/reservations, cooldowns and use state, and versioned persistence. No released 1.0 compatibility promise exists yet.

## 0.1.28 — Versioned persistence

Added schema v1 persistence for stable object IDs, binding runtime state and opted-in resumable sessions. Restore validates before applying, reports skipped unknown records, assigns fresh session tokens and does not replay effects.

## 0.1.29 — Controller bridge contract

Added a generic semantic-intent controller bridge and fake adapter. Concrete controller integration is intentionally not claimed until a target controller API is supplied.

## 0.1.30 — Core integration gate

Added a real scene lifecycle integration fixture covering scoped registration, a validated request/effect commit, and participant deletion cleanup.

## 0.1.31 — Optional input adapter

Added configurable host action mappings, per-interactor press/release/value signals, adapter disabling and isolated state for multiple interactors. The adapter does not mutate `InputMap`.

## 0.1.32 — Presentation models and views

Added target/action prompt snapshots, localization fallback, optional world-space prompt and screen action menu with progress display. Views emit action selection and remain outside execution.

## 0.1.33 — Highlighting and audio modules

Added multi-observer highlight tracking with priority selection and original overlay restoration, plus optional audio routing for session lifecycle events.

## 0.1.34 — Bounded physics interactions

Added a spring based grab/carry module with range and force caps, capped push/pull/rotation impulses, and cleanup on session or node teardown.

## 0.1.35 — Mechanical state behaviors

Added bounded mechanical state controllers for doors, drawers, switches, levers and valves with structured host callback validation. No animation player or playback is used.

## 0.1.36 — Cooperative sessions

Added cooperative session participant joining, readiness quorum, guarded host commit callbacks, participant-loss failure and session cleanup integration.

## 0.1.37 — Editor foundation

Added an optional editor plugin that registers AIS component node types and provides a dialog to create interaction definition resources, with teardown and runtime/editor isolation.

## 0.1.38 — Inspectors and gizmos

Added configuration inspector feedback, range/direction gizmos for interaction points, and an undoable selected-point range tool.

## 0.1.39 — Scene validation tools

Added a read-only scene validator with path-specific suggestions and an undoable editor action to attach an interactable component to the selected node.

## 0.1.40 — Debug snapshots

Added safe ownership token/reservation snapshots and an optional debug monitor for candidate scores, condition failures, sessions, ownership and rate-limited diagnostic events.

## 0.1.41 — Demo environments

Added first-person and third-person demo scenes with independent manual player and NPC interaction requests, plus a generic bridge-only controller intent fixture.

## 0.1.42 — Example object fixtures

Added reproducible door, drawer, switch, container, terminal, pickup and cooperative vehicle fixtures demonstrating timed, continuous, instant and quorum-gated behaviors.

## 0.1.43 — Idle session processing

Session managers now disable frame processing when they have no active sessions and enable it when sessions start. This preserves manual `tick()` behavior and reduces idle scheduling.

## 0.1.45 — Server connection generations

Added explicit peer connection mapping and generation-scoped request IDs to the transport-neutral server intent adapter. Reconnects may restart sequence numbering without colliding with the executor's earlier idempotency cache. The adapter continues to resolve stable interaction IDs, replay duplicate outcomes and cancel peer-owned sessions on disconnect. Projects provide authenticated peer IDs and their transport.

## 0.2.0 — Stabilized pre-1.0 contract

Breaking change before API 1.0: the networking adapter's mutable `peer_interactor_ids` dictionary is now private. Hosts must use `connect_peer()` and `disconnect_peer()` so peer mapping changes follow server validation and lifecycle cleanup. No other public method or signal was removed or renamed. Persistence remains schema 1; no older schema migration is available.
