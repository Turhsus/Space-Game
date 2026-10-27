extends Objective
class_name ReachExitObjective

# Cells a player unit can stand on to take the Exit action, which removes it
# from the battle (safe from further injury). Authored per-mission in the
# inspector; BattleMap marks them on the map.
@export var exit_cells: Array[Vector2i] = []

var _warned_empty: bool = false


# Satisfied once no player unit is left on the map and at least one of them
# got out through an exit — a squad that was wiped out never satisfies this.
func is_satisfied(battle: BattleMap) -> bool:
	if exit_cells.is_empty():
		if not _warned_empty:
			push_warning("ReachExitObjective has no exit_cells; mission cannot be satisfied.")
			_warned_empty = true
		return false

	if battle.exited_unit_count() == 0:
		return false
	for player in battle.units_of_faction(Unit.Faction.PLAYER):
		if not player.is_queued_for_deletion():
			return false
	return true
