extends Resource
class_name MissionData

# Authoring data for a single mission. Saved as .tres files under
# resources/missions/. BattleMap reads this to deploy units, place enemies,
# and decide the win condition.

const DangerLevelScript = preload("res://scripts/missions/DangerLevel.gd")

@export var mission_id: int = 0
@export var display_name: String = ""
@export var description: String = ""
@export var player_start_cells: Array[Vector2i] = []
@export var enemy_placements: Array[EnemyPlacement] = []
# Recruitable NPCs spawned on the map. Empty for non-recruit missions.
@export var npc_placements: Array[NpcPlacement] = []
# Characters added to the roster when this mission is won. Unlike
# npc_placements, these never appear on the map.
@export var victory_unlocks: Array[CharacterData] = []
@export var objective: Objective

# Failure severity. LOW: a defeat locks the host node from further missions
# but the campaign continues. HIGH: a defeat ends the campaign (game over).
@export var danger_level: DangerLevelScript.Level = DangerLevelScript.Level.LOW

# Per-mission terrain. The scene's root is a TileMapLayer using the shared
# resources/tiles/terrain_tile_set.tres. Each atlas tile's "tile_type" custom
# data points at a TileType resource (plains/wall/water/...), which is read at
# runtime to drive movement, blocking, and combat modifiers. Paint the map in
# the Godot editor — no coordinates in code.
@export var terrain_scene: PackedScene

# Optional vignette cutscenes. Leave null to skip straight to/from battle.
@export var pre_battle_vignette: VignetteData
@export var victory_vignette: VignetteData
@export var defeat_vignette: VignetteData

# Optional per-mission hook. Subclass MissionBehavior to add turn-event logic
# without growing this resource with mission-specific fields.
@export var behavior: MissionBehavior

@export var fog_of_war: bool
