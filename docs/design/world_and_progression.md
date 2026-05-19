# World & Progression

## The World Graph

The world is an interconnected graph of **locations** (nodes) joined by **paths** (edges). Not every node connects to every other; the topology shapes the strategic problem of the campaign.

- **~15 nodes** in the final game, including two fixed endpoints:
  - **Rebellion HQ** — the starting node, never lost
  - **Capital** — the final node, where the campaign resolves
- **Edges** are bidirectional paths. Each edge has a **travel-day cost** (see [characters_and_combat.md](characters_and_combat.md) on travel).
- Some nodes are pure waypoints; most host **missions** that, when won, grant the player **control** of that location.
- Certain missions establish **fast-travel points** between two nodes, reducing future travel cost.

### Authoring the Graph (chosen approach)

The graph is authored as a **scene-based** structure: a `WorldMap.tscn` whose children are `WorldNodeMarker` nodes placed visually on an art-map background. Each marker exports its connections to other markers and a reference to its `MissionPool` resource. This was chosen over a custom editor plugin because:

- A 15-node graph doesn't justify the plugin tooling investment.
- Native Godot 2D editing handles position-on-art-map naturally.
- Inspector-edited `@export` connection arrays are easy to debug and review in version control.

See [../architecture/scaling_roadmap.md](../architecture/scaling_roadmap.md) for the file layout and the build sequence.

## Nodes

Each node has:

- An **id** and **display name**
- A **position** on the world art map
- A **mission pool** — the set of missions that may become available here
- A **control state** — Enemy / Contested / Player
- Optional flags: `is_starting_node`, `is_capital`, `is_fast_travel_origin` (once unlocked)

## The Campaign Loop

1. Player views the world map. Nodes show their current control state and which missions (if any) are available given current campaign conditions.
2. Player selects a node, picks a mission from its pool, and assembles a squad.
3. The squad travels — consuming in-game days based on edge cost from the squad's current location.
4. The mission resolves: **victory** typically grants control; **defeat** applies the mission's stakes (see [missions.md](missions.md)).
5. Campaign state updates: controlled nodes, completed missions, character wounds/recovery, day counter. Wounded characters tick down their recovery while idle days pass.
6. Repeat. The campaign ends when the player triggers a Capital-resolution mission (multiple variants — see [endings.md](endings.md)) or loses a high-stakes mission that triggers game over.

## Control

Winning a mission at a node generally moves it from Enemy → Contested → Player. The exact promotion rule per mission lives on the mission, not the node — a single decisive mission may grant control outright; a multi-stage location may need two or three wins.

Player-controlled nodes:

- Are safe to traverse through (no random encounters; full travel-day cost still applies).
- May expose follow-up mission pools that weren't visible while the node was enemy-held.
- Can be lost again if a low-stakes mission there is failed in a way that revokes control.

## Travel & Time

- The campaign tracks a **day counter** that advances when squads travel and when the player explicitly rests/waits.
- Wounded characters recover on this clock (see [characters_and_combat.md](characters_and_combat.md)).
- Some missions may be **time-gated** — only available within a window of days, or expiring if not addressed.

## Open Questions (deferred)

- Whether the enemy faction has its own world-state actions (e.g. retaking lost nodes) or is purely reactive.
- Whether the player can split into multiple simultaneous squads, or is restricted to one.
- Resource economy (supplies, gold, materiel) — currently not in scope.

These are intentionally not designed yet. They should be revisited only after the core loop (graph → assign → travel → mission → resolve) is working end-to-end.
