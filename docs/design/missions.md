# Missions

## Mission Types

The campaign uses a small set of mission types. Each is implemented as a concrete `Objective` subclass (and any required BattleMap hooks) so that a mission's win condition can vary independently of its terrain and enemy placement.

| Type | Win condition | Typical use |
|------|---------------|-------------|
| **Route the enemy** | Defeat all enemy units on the map | The existing prototype default; "open battle" missions |
| **Search & Destroy** | Find and destroy a specific target unit or object on the map | Saboteur strikes, eliminating a named officer, destroying a piece of infrastructure |
| **Capture** | Hold or reach a specific tile/object for N turns | Securing a strongpoint, seizing a building |
| **Rescue** | Escort an NPC unit to a safe tile (or off the map) before it dies | Freeing a prisoner, extracting a defector |
| **Recruit** | Convince a target NPC (often via specific in-battle actions) to join the roster | The primary way new characters enter the roster |

These five cover the planned mission space. Additional types should only be added if a future mission can't be expressed as one of these — not preemptively.

## Mission Pools per Node

Each world node has a **mission pool** — an ordered or conditional list of missions that can become available there. Not all missions are available at once; the pool exposes missions based on **campaign conditions** (other missions completed, days elapsed, characters recruited, etc.).

The intent is that a single location has a small arc. For example, a town node might expose, across the campaign:

- **Early**: a stealthy Recruit mission (low stakes — get the local sympathizer to join)
- **Mid**: a Search & Destroy on the local garrison commander (medium stakes)
- **Late**: a Capture-the-town siege (high stakes — large battle)

The same location, the same terrain, three different mission flavors at three different points in the campaign.

## Terrain Reuse

**Battle maps are reused across missions.** Each location has one (or a small number of) terrain `.tscn` files. Mission variation comes from:

- The `Objective` subclass (the win condition)
- The `enemy_placements` array (who's on the map and where)
- The `player_start_cells` array (where the squad deploys)
- Optional pre/victory/defeat vignettes
- Optional `MissionBehavior` hooks for special turn events

Spawn cells are authored visually: open `scenes/tools/SpawnEditor.tscn`, assign the mission, and click on its terrain (the `spawn_editor` plugin writes `player_start_cells` / `enemy_placements` back to the `.tres`). The terrain scene itself is never touched.

This means authoring a new mission for an existing location is a `.tres` file, not a new scene. Authoring a new location is a new terrain `.tscn` plus a `MissionPool` plus its first mission `.tres`.

## Mission Stakes

Every mission declares its **stakes**. Two levels for now:

| Stakes | On victory | On defeat |
|--------|-----------|-----------|
| **LOW** | Normal control change / reward | **Lose access to this node** (or this branch of the pool). Often unlocks an alternate branch, character, or ending path. The campaign continues. |
| **HIGH** | Normal control change / reward | **Game over.** The run ends. |

This is intentionally asymmetric. Most missions should be LOW — failure should reshape the campaign, not end it. HIGH stakes are reserved for moments where the design wants real "you lose the run" weight (typically late campaign, Capital approach, or specific narrative beats).

A failed LOW mission can be a *good* outcome from a player-story perspective — it cuts off one path but opens another. This is the mechanic by which "your campaign tells your story" (see [overview.md](overview.md)) works.

## Pre-/Post-Battle Vignettes

Missions can declare `pre_battle_vignette`, `victory_vignette`, and `defeat_vignette` — already supported by `VignetteScreen` from the prototype. These are how the narrative of a mission is told without needing in-battle dialogue.

## Authoring Checklist (for a new mission)

1. Pick the location (existing terrain `.tscn` or author a new one).
2. Pick the mission type (existing `Objective` subclass or add a new one if truly new).
3. Author a `MissionData` `.tres` with: objective, enemy_placements, player_start_cells, terrain_scene, stakes, and any vignettes.
4. Add the mission to the location's `MissionPool` `.tres` with its availability condition (e.g. "after mission X completed", "after day N").
5. If a new objective subclass was added, register it under `scripts/missions/objectives/`.

## Open Questions (deferred)

- Whether mission pools support truly procedural generation (e.g. randomized enemy compositions) or remain hand-authored variants.
- Whether to have "ambient" enemy-initiated missions that pop up unprompted.
- Side-objective rewards (bonus loot for sub-conditions).

Hand-authored is the default until the system is in use and these questions can be answered from play, not speculation.
