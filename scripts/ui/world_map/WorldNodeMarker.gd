extends Button
class_name WorldNodeMarker

# A clickable marker on the world map. Emits its node id so WorldMap can look up
# the WorldNode and route to the right mission.

signal node_pressed(node_id: StringName)

@export var node_id: StringName = &""


func _ready() -> void:
	pressed.connect(_on_pressed)


func _on_pressed() -> void:
	node_pressed.emit(node_id)
