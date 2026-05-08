extends Node2D
class_name FogLayer

# Draws a dark overlay over every grid cell that is not visible to any player
# unit. Uses _draw() so there are no per-cell child nodes.

const FOG_COLOR: Color = Color(0.0, 0.0, 0.0, 0.85)

var _grid: GridSystem
var _tile_size: int = 32
var _visible_set: Dictionary = {}


func setup(grid: GridSystem) -> void:
	_grid = grid
	if grid.tile_map_layer and grid.tile_map_layer.tile_set:
		_tile_size = grid.tile_map_layer.tile_set.tile_size.x
	queue_redraw()


func refresh(visible_cells: Array[Vector2i]) -> void:
	_visible_set.clear()
	for cell in visible_cells:
		_visible_set[cell] = true
	queue_redraw()


func _draw() -> void:
	if _grid == null:
		return
	var half: float = _tile_size / 2.0
	for y in GridSystem.MAP_HEIGHT:
		for x in GridSystem.MAP_WIDTH:
			var cell := Vector2i(x, y)
			if not _visible_set.has(cell):
				var local_pos: Vector2 = to_local(_grid.cell_to_world(cell))
				draw_rect(
					Rect2(local_pos.x - half, local_pos.y - half, float(_tile_size), float(_tile_size)),
					FOG_COLOR
				)
