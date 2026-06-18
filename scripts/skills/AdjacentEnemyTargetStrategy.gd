extends TargetStrategy
class_name AdjacentEnemyTargetStrategy

# Single-target: any non-friendly unit in the user's 4-neighborhood.

const _OFFSETS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
]


func get_valid_target_cells(user: Unit, battle_map: BattleMap) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell in get_highlight_cells(user, battle_map):
		var occupant: Unit = battle_map.grid.get_unit_at(cell) as Unit
		if occupant != null and occupant.faction != user.faction:
			cells.append(cell)
	return cells


# Whole reach: every in-bounds neighbour, regardless of occupant.
func get_highlight_cells(user: Unit, battle_map: BattleMap) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for offset in _OFFSETS:
		var cell: Vector2i = user.current_cell + offset
		if battle_map.grid.is_in_bounds(cell):
			cells.append(cell)
	return cells


func get_affected_units(user: Unit, target_cell: Vector2i, battle_map: BattleMap) -> Array[Unit]:
	var result: Array[Unit] = []
	var target: Unit = battle_map.grid.get_unit_at(target_cell) as Unit
	if target != null and target.faction != user.faction:
		result.append(target)
	return result
