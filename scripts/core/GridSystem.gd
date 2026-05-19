extends Node
class_name GridSystem

# Manages tile-based queries for the battle map.
# Lives as a child of BattleMap, alongside the TileMapLayer.

const MAP_WIDTH: int = 16
const MAP_HEIGHT: int = 16

# Drag the TileMapLayer node into this slot in the Inspector.
@export var tile_map_layer: TileMapLayer

# Returned by get_tile_type() for any cell that hasn't been explicitly assigned.
@export var default_tile_type: TileType

# Tracks which unit is standing on each cell. Key: Vector2i, Value: Unit node.
var _units_by_cell: Dictionary = {}

# Per-cell tile-type overrides. Cells not in this map fall back to default_tile_type.
# Key: Vector2i, Value: TileType.
var _tile_types_by_cell: Dictionary = {}

# Per-cell objects painted on the ObjectsLayer. At most one per cell.
# Key: Vector2i, Value: ObjectType.
var _objects_by_cell: Dictionary = {}

# A* pathfinder for unit movement paths.
var _astar: AStarGrid2D


func _ready() -> void:
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, MAP_WIDTH, MAP_HEIGHT)
	# cell_size = 1 so per-point weight scales translate directly into MP cost.
	_astar.cell_size = Vector2(1, 1)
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
	var type: TileType = get_tile_type(cell)
	if type == null or type.impassable:
		return false
	var obj: ObjectType = get_object_at(cell)
	if obj != null and obj.impassable:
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


# ── Tile types ────────────────────────────────────────────────────────────────

func get_tile_type(cell: Vector2i) -> TileType:
	if _tile_types_by_cell.has(cell):
		return _tile_types_by_cell[cell]
	# No painted tile — treat as impassable void.
	if tile_map_layer == null or tile_map_layer.get_cell_source_id(cell) == -1:
		return null
	return default_tile_type


func set_tile_type(cell: Vector2i, type: TileType) -> void:
	if type == null:
		_tile_types_by_cell.erase(cell)
	else:
		_tile_types_by_cell[cell] = type


# ── Object tracking ───────────────────────────────────────────────────────────

func set_object(cell: Vector2i, type: ObjectType) -> void:
	if type == null:
		_objects_by_cell.erase(cell)
	else:
		_objects_by_cell[cell] = type


func get_object_at(cell: Vector2i) -> ObjectType:
	return _objects_by_cell.get(cell)


func remove_object(cell: Vector2i) -> void:
	_objects_by_cell.erase(cell)


# ── Reachability (BFS) ────────────────────────────────────────────────────────

func get_reachable_cells(start: Vector2i, max_range: int) -> Array[Vector2i]:
	# Dijkstra over the 4-neighbour grid. Entering a cell costs that cell's
	# tile_type.move_cost (e.g. plains=1, water=2). Returns every cell reachable
	# within `max_range` movement points, excluding the start cell itself.
	var visited: Dictionary = { start: 0 }
	var frontier: Array = [[0, start]]

	while not frontier.is_empty():
		# Linear-scan min: fine for 16x16 with small move budgets.
		var min_idx: int = 0
		for i in frontier.size():
			if frontier[i][0] < frontier[min_idx][0]:
				min_idx = i
		var entry: Array = frontier[min_idx]
		frontier.remove_at(min_idx)
		var cost: int = entry[0]
		var current: Vector2i = entry[1]

		if cost > visited[current]:
			continue

		for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var neighbor: Vector2i = current + offset
			if not is_in_bounds(neighbor):
				continue
			if _units_by_cell.has(neighbor):
				continue
			var neighbor_type: TileType = get_tile_type(neighbor)
			if neighbor_type == null or neighbor_type.impassable:
				continue
			var neighbor_obj: ObjectType = get_object_at(neighbor)
			if neighbor_obj != null and neighbor_obj.impassable:
				continue
			var enter_cost: int = neighbor_type.move_cost if neighbor_type else 1
			var new_cost: int = cost + enter_cost
			if new_cost > max_range:
				continue
			if visited.has(neighbor) and visited[neighbor] <= new_cost:
				continue
			visited[neighbor] = new_cost
			frontier.append([new_cost, neighbor])

	var reachable: Array[Vector2i] = []
	for cell in visited.keys():
		if cell != start:
			reachable.append(cell)
	return reachable


# ── Fog of war / visibility ───────────────────────────────────────────────────

func get_visible_cells(player_units: Array[Unit]) -> Array[Vector2i]:
	# Returns all cells visible to any player unit. Each unit casts rays outward
	# within its detection_range; walls (detection_cost >= 100) block all rays
	# passing through them.
	var visible: Dictionary = {}
	for unit in player_units:
		if not is_instance_valid(unit) or unit.is_queued_for_deletion():
			continue
		if unit.stats == null:
			continue
		var origin: Vector2i = unit.current_cell
		var base_range: int = unit.stats.detection_range
		var stand_type: TileType = get_tile_type(origin)
		var effective_range: int = base_range
		if stand_type and stand_type.detection_cost > 1:
			effective_range = maxi(base_range - (stand_type.detection_cost - 1), 0)
		visible[origin] = true
		var range_sq: int = effective_range * effective_range
		for dy in range(-effective_range, effective_range + 1):
			for dx in range(-effective_range, effective_range + 1):
				if dx * dx + dy * dy > range_sq:
					continue
				var target: Vector2i = origin + Vector2i(dx, dy)
				if not is_in_bounds(target):
					continue
				if _has_clear_los(origin, target):
					visible[target] = true
	var result: Array[Vector2i] = []
	for cell in visible.keys():
		result.append(cell)
	return result


func _has_clear_los(origin: Vector2i, target: Vector2i) -> bool:
	# Walks Bresenham's line from origin to target; returns false if any
	# intermediate cell has detection_cost >= 100 (hard vision block).
	var path: Array[Vector2i] = _bresenham_line(origin, target)
	for i in range(1, path.size() - 1):
		var type: TileType = get_tile_type(path[i])
		if type == null or type.detection_cost >= 100:
			return false
		var obj: ObjectType = get_object_at(path[i])
		if obj != null and obj.detection_cost >= 100:
			return false
	return true


func _bresenham_line(from_cell: Vector2i, to_cell: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var x0: int = from_cell.x
	var y0: int = from_cell.y
	var x1: int = to_cell.x
	var y1: int = to_cell.y
	var dx: int = absi(x1 - x0)
	var dy: int = absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx - dy
	while true:
		cells.append(Vector2i(x0, y0))
		if x0 == x1 and y0 == y1:
			break
		var e2: int = 2 * err
		if e2 > -dy:
			err -= dy
			x0 += sx
		if e2 < dx:
			err += dx
			y0 += sy
	return cells


# ── Pathfinding (A*) ──────────────────────────────────────────────────────────

func find_path(from_cell: Vector2i, to_cell: Vector2i) -> Array[Vector2i]:
	# Refresh per-cell blocking and weight. Units block (except the path's start);
	# impassable tile types always block. Weight scale = move_cost so paths prefer
	# cheaper terrain (e.g. route around water rather than through it).
	for y in MAP_HEIGHT:
		for x in MAP_WIDTH:
			var c: Vector2i = Vector2i(x, y)
			var unit_blocks: bool = _units_by_cell.has(c) and c != from_cell
			var type: TileType = get_tile_type(c)
			var tile_blocks: bool = type == null or type.impassable
			var obj: ObjectType = get_object_at(c)
			var obj_blocks: bool = obj != null and obj.impassable
			_astar.set_point_solid(c, unit_blocks or tile_blocks or obj_blocks)
			_astar.set_point_weight_scale(c, float(type.move_cost) if type else 1.0)
	return _astar.get_id_path(from_cell, to_cell)
