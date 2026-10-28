# Space Tactics

A 2D space-themed turn-based tactical strategy game built in Godot 4 (GDScript), inspired by Fire Emblem and XCOM. Grid-based combat on space maps; player commands a squad across a campaign of missions.

## File Structure

```
scripts/
  core/
    GridSystem.gd          — tile queries, BFS reachability, A* pathfinding; child of BattleMap
    CampaignManager.gd     — persistent squad roster held in memory across battles
  debug/
    DebugMode.gd           — autoload: cheat switches, gated on OS.is_debug_build()
    DebugOverlay.gd        — F1 cheat panel (built in code); world-map and battle flavours
  campaign/
    WorldNode.gd           — Resource: id, display_name, missions (MissionPool), is_hq
    WorldEdge.gd           — Resource: from_id, to_id, travel_days
    WorldGraph.gd          — Resource: array of WorldNode + array of WorldEdge; get_node/get_edge helpers
    MissionPool.gd         — Resource: ordered list of MissionData attached to a WorldNode
    CampaignState.gd       — Resource: long-lived runtime (day counter, squad_location); held by CampaignManager
    SquadAssignment.gd     — Resource: characters + destination_node_id for the next deployment
    WorldMap.gd            — post-MainMenu screen; opens NodeMissionPopup → SquadAssignmentScreen, then launches the mission
    SquadAssignmentScreen.gd — popup that picks roster characters, shows travel days, confirms deploy
    MissionSequence.gd     — Resource: ordered Array[MissionData] for the linear campaign
    MissionSelect.gd       — Start-game hub (stands in for WorldMap, currently disconnected): squad select for the current sequence mission
  battle/
    BattleMap.gd           — root battle scene; deploys units, drives game loop
    TurnController.gd      — initiative-based per-unit turn order (agility + 1d4); refills AP each round; rounds end when every unit has acted
    CombatCalculator.gd    — stateless static methods for hit/damage/crit resolution
    AIBehavior.gd          — base class for enemy AI; subclass and override take_turn()
    GreedyMeleeAI.gd       — concrete AI: moves toward nearest player unit and attacks
    BattleCamera.gd        — camera pan/zoom for the battle map
    TileType.gd            — Resource data for a tile type (move cost, defence bonus, etc.)
    ObjectType.gd          — Resource data for a map object (impassable, detection_cost, interactable)
  missions/
    MissionData.gd         — Resource authoring data for one mission (unit placement, objective)
    Objective.gd           — base class for win conditions; subclass and override is_satisfied()
    DefeatAllEnemiesObjective.gd — concrete objective: win when all enemies are dead
    ReachExitObjective.gd  — concrete objective: exit_cells; units on one may Exit (1 AP, leaves map unharmed); win when every player unit has exited
    EnemyPlacement.gd      — Resource describing where enemies spawn in a mission
  units/
    Unit.gd                — single unit on the map; faction = PLAYER/ENEMY/NEUTRAL/ALLY
    Character.gd           — Unit subclass for named roster members; adds character_data + Status (HEALTHY/WOUNDED/DEAD)
    UnitStats.gd           — Resource: 5 base stats (Strength/Mana/Aura/Agility/Vitality); derived stats are computed from these + class
    CharacterClass.gd      — Resource: a character's class (drives skill tree + derived-stat formulas — both TBD)
    UniqueAbility.gd       — Resource: per-character unique ability (shape only — fields TBD)
    CharacterData.gd       — persistent character identity (name, portrait, base stats, class, unique ability)
    HealthBar.gd           — UI bar displayed above a unit
  ui/
    ActionMenu.gd          — in-battle action popup (AP readout; Move, Attack, Skills, Talk, Exit, End Turn — costs set by BattleMap exports)
    MainMenu.gd            — title screen
    DebugMenu.gd           — debug-only level jump: any mission + any squad + day/location
    VictoryScreen.gd       — end-of-battle victory overlay
    DefeatScreen.gd        — end-of-battle defeat overlay
    world_map/
      WorldNodeMarker.gd   — clickable Button marker; emits node_pressed(node_id)
      NodeMissionPopup.gd  — PanelContainer popup listing a node's MissionPool entries

addons/
  spawn_editor/            — editor plugin (enabled in project.godot)
    SpawnEditorPlugin.gd   — viewport tool: Squad/Enemy mode toolbar; LMB places, RMB erases; enemy pick via UnitData popup (scans resources/units); undoable, saves the .tres
    MissionSpawnEditor.gd  — @tool Node2D: previews a MissionData's terrain (unsaved child) and draws its player_start_cells + enemy_placements

scenes/
  tools/
    SpawnEditor.tscn       — open in editor, assign `mission`, click the map to author spawn cells
  battle/
    BattleMap.tscn         — main battle scene root
    CellHighlight.tscn     — blue movement-range overlay tile
    AttackHighlight.tscn   — red attack-range overlay tile
    WallTile.tscn          — impassable wall tile visual
    ExitHighlight.tscn     — cyan marker drawn on ReachExitObjective exit cells
  units/                   — (empty; author unit prefab scenes here, e.g. Unit.tscn, Character.tscn, Enemy.tscn)
  missions/                — (empty; author terrain scenes here, each with TerrainLayer + ObjectsLayer)
  campaign/
    WorldMap.tscn          — post-MainMenu world map screen; assign a WorldGraph + WorldNodeMarker children to populate
    SquadAssignment.tscn   — popup instanced into WorldMap/MissionSelect; picks squad + shows travel days
    MissionSelect.tscn     — linear-campaign hub; assign a MissionSequence to `sequence`
  ui/
    ActionMenu.tscn        — in-battle action popup
    MainMenu.tscn          — title screen
    DebugMenu.tscn         — debug-only level jump screen (assign a WorldGraph to `graph`)
    VictoryScreen.tscn     — victory overlay
    DefeatScreen.tscn      — defeat overlay
    world_map/
      WorldNodeMarker.tscn — clickable button instanced into WorldMap.tscn
      NodeMissionPopup.tscn — popup overlay showing the picked node's mission list

resources/
  world/                   — (empty; author WorldGraph + WorldNode .tres here)
  missions/                — author MissionData, MissionPool, and vignette .tres here
    main_sequence.tres     — MissionSequence: linear mission order played from Start Game
  units/                   — (empty; author UnitStats archetypes here)
  characters/              — (empty; author CharacterData here)
  tiles/
    plains.tres            — TileType: passable, no bonus
    wall.tres              — TileType: impassable
    water.tres             — TileType: impassable (or high cost)
    terrain_tile_set.tres  — Godot TileSet bundling all tile visuals
  objects/
    blood_splatter.tres    — ObjectType: passable decoration
    dead_body.tres         — ObjectType: passable decoration
    furniture.tres         — ObjectType: impassable obstacle
    objects.tres           — Godot TileSet bundling all object visuals
```

## Conventions

- `GridSystem` is the single source of truth for tile↔unit mapping; never move a Unit without telling GridSystem.
- Objects live on `ObjectsLayer` (a second TileMapLayer sibling of `TerrainLayer`). Each tile in that layer must have an `ObjectType` resource in its `object_type` custom data slot. GridSystem tracks objects in `_objects_by_cell`; use `set_object`/`get_object_at`/`remove_object`.
- Terrain scenes must have a `Node2D` root named `TerrainRoot` with `TerrainLayer` and `ObjectsLayer` as children. `BattleMap._load_terrain()` looks up both by name.
- Tile coordinates use `Vector2i`; world coordinates use `Vector2`.
- `CombatCalculator` is stateless — all methods are `static`.
- Resources (`.tres`) are authored in the Godot inspector; never hardcode stats or map data in scripts.
- AI subclasses live in `scripts/battle/`; Objective subclasses live in `scripts/missions/`.
- Scene signals flow upward; no global singletons.
- Debug cheats are read through `DebugMode.is_*()` helpers, never by testing a
  toggle directly — the helpers fold in the `OS.is_debug_build()` gate. Debug-only
  entry points on gameplay classes are named `debug_*` and bail out when
  `DebugMode.enabled` is false. `DebugOverlay` deliberately keeps its host
  references untyped to avoid a class load cycle with BattleMap/WorldMap.

## Design docs

The full game design and the scaling plan from prototype → campaign live in `docs/`. Read these when working on anything beyond a single-battle change.

- [docs/design/overview.md](docs/design/overview.md) — pitch, themes (Andor + One Piece guerrilla rebellion), design pillars, setting TBD
- [docs/design/world_and_progression.md](docs/design/world_and_progression.md) — ~15-node world graph, campaign loop, control mechanic, travel/time
- [docs/design/characters_and_combat.md](docs/design/characters_and_combat.md) — persistent roster, wound states, conditional permadeath (supersedes earlier "no permadeath" design)
- [docs/design/missions.md](docs/design/missions.md) — mission types (Route, Search & Destroy, Capture, Rescue, Recruit), per-node mission pools, terrain reuse, stakes (HIGH/LOW)
- [docs/design/endings.md](docs/design/endings.md) — branching ending framework driven by `CampaignState` predicates
- [docs/architecture/scaling_roadmap.md](docs/architecture/scaling_roadmap.md) — target file structure for the campaign layer + sequenced incremental build order (10 steps, each playable)
