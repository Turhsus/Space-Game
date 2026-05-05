extends Node2D

@onready var grid: GridSystem = $GridSystem

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var cell: Vector2i = grid.world_to_cell(get_global_mouse_position())
		print("Clicked cell: ", cell, " | in bounds: ", grid.is_in_bounds(cell))
