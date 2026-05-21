extends TargetStrategy
class_name InclusiveRangeEnemyTargetStrategy

# Single-target: any enemy within Manhattan distance <= max_range from the
# user. max_range is inclusive (max_range=2 hits cells 1 and 2 tiles away).
# Distance matches the 4-neighborhood used elsewhere (no diagonals — a
# diagonal tile is distance 2, not 1).

@export var max_range: int = 1


func get_valid_target_cells(user: Unit, battle_map: BattleMap) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for dx in range(-max_range, max_range + 1):
		for dy in range(-max_range, max_range + 1):
			if dx == 0 and dy == 0:
				continue
			if abs(dx) + abs(dy) > max_range:
				continue
			var cell: Vector2i = user.current_cell + Vector2i(dx, dy)
			if not battle_map.grid.is_in_bounds(cell):
				continue
			var occupant: Unit = battle_map.grid.get_unit_at(cell) as Unit
			if occupant != null and occupant.faction != user.faction:
				cells.append(cell)
	return cells


func get_affected_units(user: Unit, target_cell: Vector2i, battle_map: BattleMap) -> Array[Unit]:
	var result: Array[Unit] = []
	var target: Unit = battle_map.grid.get_unit_at(target_cell) as Unit
	if target != null and target.faction != user.faction:
		result.append(target)
	return result
