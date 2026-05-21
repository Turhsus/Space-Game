extends TargetStrategy
class_name AdjacentAOETargetStrategy

# AOE: every non-friendly unit in the user's 4-neighborhood. The click cell
# is shown as a footprint preview but doesn't filter the affected set —
# any click inside the footprint confirms the cast.

const _OFFSETS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
]


func get_valid_target_cells(user: Unit, battle_map: BattleMap) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for offset in _OFFSETS:
		var cell: Vector2i = user.current_cell + offset
		if battle_map.grid.is_in_bounds(cell):
			cells.append(cell)
	return cells


func get_affected_units(user: Unit, _target_cell: Vector2i, battle_map: BattleMap) -> Array[Unit]:
	var result: Array[Unit] = []
	for offset in _OFFSETS:
		var cell: Vector2i = user.current_cell + offset
		if not battle_map.grid.is_in_bounds(cell):
			continue
		var occupant: Unit = battle_map.grid.get_unit_at(cell) as Unit
		if occupant != null and occupant.faction != user.faction:
			result.append(occupant)
	return result
