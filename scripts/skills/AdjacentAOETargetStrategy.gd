extends TargetStrategy
class_name AdjacentAOETargetStrategy

# AOE: every non-friendly unit within Manhattan distance <= max_range of the
# user (max_range=1 is the 4-neighborhood). The footprint is shown as a click
# preview but doesn't filter the affected set — any click inside it confirms
# the cast. max_range scales with the user's range multiplier (e.g., Vahant's
# Extended Reach), so the buff widens the burst as well as single-target reach.

@export var max_range: int = 1


func get_valid_target_cells(user: Unit, battle_map: BattleMap) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for offset in _footprint(user):
		var cell: Vector2i = user.current_cell + offset
		if battle_map.grid.is_in_bounds(cell):
			cells.append(cell)
	return cells


func get_affected_units(user: Unit, _target_cell: Vector2i, battle_map: BattleMap) -> Array[Unit]:
	var result: Array[Unit] = []
	for offset in _footprint(user):
		var cell: Vector2i = user.current_cell + offset
		if not battle_map.grid.is_in_bounds(cell):
			continue
		var occupant: Unit = battle_map.grid.get_unit_at(cell) as Unit
		if occupant != null and occupant.faction != user.faction:
			result.append(occupant)
	return result


# Diamond of cells around the user (excluding the user's own cell) out to the
# range-multiplier-adjusted radius.
func _footprint(user: Unit) -> Array[Vector2i]:
	var effective_range: int = ceili(max_range * _user_range_multiplier(user))
	var offsets: Array[Vector2i] = []
	for dx in range(-effective_range, effective_range + 1):
		for dy in range(-effective_range, effective_range + 1):
			if dx == 0 and dy == 0:
				continue
			if abs(dx) + abs(dy) > effective_range:
				continue
			offsets.append(Vector2i(dx, dy))
	return offsets
