extends Resource
class_name MissionData

# Authoring data for a single mission. Saved as .tres files under
# resources/missions/. BattleMap reads this to deploy units, place enemies,
# and decide the win condition.

@export var display_name: String = ""
@export var description: String = ""
@export var player_start_cells: Array[Vector2i] = []
@export var enemy_placements: Array[EnemyPlacement] = []
@export var objective: Objective
