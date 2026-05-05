extends Node
class_name GridSystem

# Manages tile-based queries for the battle map.
# Lives as a child of BattleMap, alongside the TileMapLayer.

const MAP_WIDTH: int = 16
const MAP_HEIGHT: int = 16

# Drag the TileMapLayer node into this slot in the Inspector.
@export var tile_map_layer: TileMapLayer

# Tracks which unit is standing on each cell. Key: Vector2i, Value: Unit node.
var _units_by_cell: Dictionary = {}

# A* pathfinder for unit movement paths.
var _astar: AStarGrid2D


func _ready() -> void:
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, MAP_WIDTH, MAP_HEIGHT)
	_astar.cell_size = Vector2(64, 64)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_astar.update()


# ── Coordinate conversion ─────────────────────────────────────────────────────

func world_to_cell(world_pos: Vector2) -> Vector2i:
	var local_pos: Vector2 = tile_map_layer.to_local(world_pos)
	return tile_map_layer.local_to_map(local_pos)


func cell_to_world(cell: Vector2i) -> Vector2:
	var local_pos: Vector2 = tile_map_layer.map_to_local(cell)
	return tile_map_layer.to_global(local_pos)


# ── Bounds & validity ─────────────────────────────────────────────────────────

func is_in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < MAP_WIDTH and cell.y >= 0 and cell.y < MAP_HEIGHT


func is_walkable(cell: Vector2i) -> bool:
	if not is_in_bounds(cell):
		return false
	if _units_by_cell.has(cell):
		return false
	return true


# ── Unit tracking ─────────────────────────────────────────────────────────────

func place_unit(unit: Node2D, cell: Vector2i) -> void:
	_units_by_cell[cell] = unit
	unit.position = cell_to_world(cell)


func get_unit_at(cell: Vector2i) -> Node2D:
	return _units_by_cell.get(cell)


func move_unit(unit: Node2D, to_cell: Vector2i) -> void:
	# Find the unit's current cell and clear it.
	for cell in _units_by_cell.keys():
		if _units_by_cell[cell] == unit:
			_units_by_cell.erase(cell)
			break
	_units_by_cell[to_cell] = unit
	unit.position = cell_to_world(to_cell)


func remove_unit(unit: Node2D) -> void:
	# Clears the unit from cell tracking. Caller is responsible for queue_free().
	for cell in _units_by_cell.keys():
		if _units_by_cell[cell] == unit:
			_units_by_cell.erase(cell)
			return


# ── Reachability (BFS) ────────────────────────────────────────────────────────

func get_reachable_cells(start: Vector2i, max_range: int) -> Array[Vector2i]:
	# Breadth-first search outward from `start`, expanding to 4 neighbors per step.
	# Stops when movement budget is exhausted.
	var reachable: Array[Vector2i] = []
	var visited: Dictionary = { start: 0 }
	var queue: Array[Vector2i] = [start]

	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		var cost: int = visited[current]

		if cost > 0:
			reachable.append(current)

		if cost >= max_range:
			continue

		for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var neighbor: Vector2i = current + offset
			if visited.has(neighbor):
				continue
			if not is_in_bounds(neighbor):
				continue
			if _units_by_cell.has(neighbor):
				continue
			visited[neighbor] = cost + 1
			queue.append(neighbor)

	return reachable


# ── Pathfinding (A*) ──────────────────────────────────────────────────────────

func find_path(from_cell: Vector2i, to_cell: Vector2i) -> Array[Vector2i]:
	# Refresh blocked cells (units block paths, except the unit at the start).
	for y in MAP_HEIGHT:
		for x in MAP_WIDTH:
			var c: Vector2i = Vector2i(x, y)
			var blocked: bool = _units_by_cell.has(c) and c != from_cell
			_astar.set_point_solid(c, blocked)
	return _astar.get_id_path(from_cell, to_cell)
