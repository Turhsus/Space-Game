extends Resource
class_name TileType

# Authoring data for a battle-map tile type. Saved as .tres files under
# resources/tiles/. Edit values in the Godot inspector — no code changes
# needed for new tile types.

@export var display_name: String = "Tile"

@export_group("Movement")
# Movement-point cost for a unit to enter this cell. 1 = normal terrain.
# Higher values represent rough terrain. (Not yet wired into pathfinding —
# GridSystem still uses uniform-cost reachability.)
@export var move_cost: int = 1

# Units cannot stand on or move through impassable cells. Used by walls,
# pits, and other terrain that fully blocks movement.
@export var impassable: bool = false

@export_group("Vision")
# Vision budget consumed when a ray passes through this tile, or when a unit
# stands on it (cost - 1 is subtracted from detection_range while standing).
# 1 = clear terrain (no penalty). 100 = fully blocks LOS (use for walls).
@export var detection_cost: int = 1

@export_group("Combat")
# Flat defense bonus granted to a unit standing on this tile when attacked.
@export var defense_bonus: int = 0
