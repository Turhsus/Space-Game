# Scaling Roadmap

## Purpose

The prototype handles a single battle end-to-end. This document is the bridge from "single battle" to the full campaign described in [../design/overview.md](../design/overview.md). It defines:

1. The **target file structure** — where new code lives once the campaign layer is in place.
2. An **incremental build order** — small steps, each one playable, each one a candidate for the next "what should I work on?" prompt.

## Guiding Principle

From saved feedback: **empty plumbing + one concrete implementation, no seeded content, no speculative subclasses.** Every step on the roadmap adds the minimum new infrastructure plus one working example. Each step leaves the game runnable. We do not bulk-author content (15 nodes, dozens of missions) ahead of the systems that consume it.

## Target File Structure (additive to current layout)

```
scripts/
  campaign/                          NEW — campaign-layer logic, distinct from single battle
    WorldGraph.gd                    Resource: array of WorldNode + array of WorldEdge
    WorldNode.gd                     Resource: id, display_name, mission_pool, fast_travel flag
    WorldEdge.gd                     Resource: from, to, travel_days
    MissionPool.gd                   Resource: ordered/conditional list of MissionData
    MissionStakes.gd                 Enum: LOW, HIGH
    CampaignState.gd                 Runtime: controlled_nodes, completed_missions, day_counter, squad_locations
    SquadAssignment.gd               Resource: characters → node, in-transit days remaining
    EndingResolver.gd                Static: evaluates CampaignState → ending mission

  characters/                        NEW — persistent per-character runtime state
    CharacterStatus.gd               Resource: current_hp, wound_state (Healthy/Wounded/Dead), days_to_recover
    RecruitableCharacter.gd          Resource: gated character unlocked by a mission

  missions/
    objectives/                      NEW subfolder — move new objectives here as added
      CaptureObjective.gd
      RescueObjective.gd
      RouteEnemyObjective.gd         (may be an alias of existing DefeatAllEnemiesObjective)
      SearchDestroyObjective.gd
      RecruitObjective.gd

scenes/
  campaign/
    WorldMap.tscn                    Art map + WorldNodeMarker children (scene-based graph)
    SquadAssignment.tscn             Pick units → pick node → confirm
  ui/
    world_map/
      WorldNodeMarker.tscn           Clickable node; shows control state + available missions
      NodeMissionPopup.tscn          Mission list + stakes badge
      DayProgressIndicator.tscn

resources/
  world/
    main_continent.tres              The single WorldGraph for the campaign
    nodes/                           One .tres per WorldNode
  missions/
    pools/                           One MissionPool .tres per node
  characters/
    recruitable/                     Characters unlocked via missions

docs/
  design/                            Already created — design docs
  architecture/
    scaling_roadmap.md               This file
```

### Notes on the structure

- **`scripts/campaign/` is new** and intentionally separate from `scripts/battle/`. The campaign layer reads/writes `CampaignState`; the battle layer reads `MissionData` and reports outcomes. Keeping them in separate folders enforces the boundary.
- **`scripts/characters/` is new** for persistent runtime state. The existing `scripts/units/` stays as-is — `CharacterData` (identity) and `Unit` (per-battle instance) keep their roles; `CharacterStatus` is the new runtime sidecar.
- **`scripts/missions/objectives/`** is a subfolder added when more than one or two objectives exist. The existing `DefeatAllEnemiesObjective` can move there at the same time.
- `CampaignManager` (existing autoload) becomes the holder of `CampaignState` and the orchestrator of day-advance / mission-resolve flow. Its current role (holding the roster) is a subset of what it'll do.

## Incremental Build Order

Each step adds plumbing and one working example. After each step the game should still launch and play. Steps that build on previous steps' data structures are flagged.

### 1. Persistent character status
**Adds:** `scripts/characters/CharacterStatus.gd` (Resource). Hook into `BattleMap` end-of-battle to mark downed roster members as Wounded with a recovery counter. Add a stub "advance day" method on `CampaignManager` that decrements counters.

**Demonstrate by:** Losing a unit in mission 1, returning to MissionSelect, confirming the unit is flagged Wounded with N days remaining (visible in some debug UI or a label).

**Why first:** It's the smallest self-contained piece, doesn't depend on world graph or new screens, and unlocks the wound/recovery loop that everything else builds on.

### 2. World graph data model
**Adds:** `WorldGraph.gd`, `WorldNode.gd`, `WorldEdge.gd` Resources. Author one tiny `main_continent.tres` with 3 nodes (HQ + 2 others) and 2 edges. No UI yet.

**Demonstrate by:** A debug command or test that loads the graph and prints node names + edge costs.

### 3. World map screen
**Adds:** `scenes/campaign/WorldMap.tscn` with `WorldNodeMarker` children placed on a placeholder background. Add `scripts/ui/world_map/WorldNodeMarker.gd`. Replace `MissionSelect` as the post-MainMenu screen — clicking a node opens the existing MissionSelect popup filtered to that node's mission (mission 1 is hosted on whichever node we put it on).

**Demonstrate by:** Click MainMenu → Start → see world map → click a node → existing mission flow runs unchanged.

### 4. Mission pools per node
**Adds:** `MissionPool.gd` Resource. `WorldNode` now references a pool. Replace per-node mission picking to enumerate the pool. Author one node with a 2-mission pool (the second can be a clone of the first with different enemy placement) to prove pool resolution works.

**Demonstrate by:** Click a node → see 2 mission entries → pick either → play through.

### 5. Squad assignment + travel days
**Adds:** `SquadAssignment.gd` Resource, `CampaignState.gd` runtime, day counter, `SquadAssignment.tscn` UI for picking which characters go on the mission. Edge travel cost gets consumed when launching.

**Demonstrate by:** Squad starts at HQ → pick a mission at a different node → see "Traveling: 3 days" message before mission launches → day counter visible somewhere → wounded characters' recovery ticks down.

### 6. Mission stakes
**Adds:** `MissionStakes.gd` enum + `stakes` field on `MissionData`. On defeat: HIGH triggers a real game-over screen (separate from DefeatScreen which returns to menu); LOW marks the node as locked-out in `CampaignState`.

**Demonstrate by:** Author one LOW mission and one HIGH mission. Fail each, see correct outcome.

### 7. New mission types
**Adds:** One new `Objective` subclass per cycle. Suggested order: Capture (simplest — reach a tile), Rescue (NPC unit + escort logic), Recruit (in-battle action that adds to roster — partially overlaps step 9), Search & Destroy (named target unit).

**Why staggered:** Each new objective needs its own BattleMap hook (a tile claim check, an NPC unit type, etc.). Doing them one at a time keeps each cycle small.

### 8. Conditional permadeath
**Adds:** Flip the wound check: when a character downed in battle is already Wounded in `CharacterStatus`, mark them Dead and remove from roster permanently.

**Demonstrate by:** Lose a unit, see them Wounded; deploy them again immediately; lose them again; confirm they are now Dead and gone from the roster.

### 9. Recruit + roster expansion
**Adds:** Recruit missions on victory call `CampaignManager.add_to_roster(character)` with the recruitable character resource. Author one Recruit mission as a vertical slice.

**Demonstrate by:** Play a Recruit mission, win, return to world map, confirm new character is selectable in `SquadAssignment`.

### 10. Branching endings
**Adds:** `EndingResolver.gd` plus a `is_ending_candidate` flag and `priority` on `MissionData`. Capital node hosts multiple ending missions; resolver picks one based on `CampaignState`. Reuse `VignetteScreen` for ending intros.

**Demonstrate by:** Author 2 ending missions with different predicates (e.g. "controls > N nodes" vs. "specific character alive"). Set up a small test campaign that satisfies each in turn; confirm the right ending plays.

## Stopping Points

The roadmap is sequenced so that you can stop at any step and the game remains shippable as a smaller-scope game:

- After **step 1**: prototype with wound feedback.
- After **step 5**: a tiny but real campaign loop on 3 nodes with one mission type.
- After **step 7**: a real campaign with mission variety.
- After **step 10**: feature-complete framework; content scaling (more nodes, more missions, full art) is then a separate phase.

## What's NOT in the Roadmap

These remain explicitly deferred until the systems above are working:

- Save/load (currently in-memory only). Add once campaign state is meaningful.
- Multiple simultaneous squads.
- Enemy world-state behavior (counterattacks, retaking nodes).
- Procedural mission generation.
- Resource/supply economy.
- Equipment / leveling systems.
- Multi-continent or expansion content.

Defer all of these until the core loop has been played and the right shape becomes obvious from use, not speculation.
