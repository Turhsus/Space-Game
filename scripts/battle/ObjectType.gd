extends Resource
class_name ObjectType

# Authoring data for a map object (furniture, bodies, decorations, etc.).
# Saved as .tres files under resources/objects/. Edit values in the Godot
# inspector. Paint onto the ObjectsLayer TileMapLayer in a terrain scene.

@export var display_name: String = "Object"

@export_group("Movement")
# Whether units cannot move through or stand on this object.
@export var impassable: bool = false

@export_group("Vision")
# Vision budget consumed when a ray passes through this cell.
# 1 = transparent. 100 = fully blocks LOS (use for tall solid objects).
@export var detection_cost: int = 0

@export_group("Interaction")
# Whether a unit can interact with this object. Interaction logic is wired
# up externally; this flag marks the object as a candidate.
@export var interactable: bool = false