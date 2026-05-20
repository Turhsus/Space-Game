extends Objective
class_name RecruitObjective

const CharacterScript = preload("res://scripts/units/Character.gd")

# Cells units must stand on to extract. Authored per-mission in the inspector.
@export var extraction_cells: Array[Vector2i] = []

var _warned_empty: bool = false


# Satisfied when no recruitable NPC is still on the map (every NEUTRAL Character
# is either recruited — now PLAYER — or dead) AND every living PLAYER Character
# is standing on an extraction cell. If the NPC dies before being talked to, the
# mission silently shifts to "extract the surviving squad."
func is_satisfied(battle: BattleMap) -> bool:
	if extraction_cells.is_empty():
		if not _warned_empty:
			push_warning("RecruitObjective has no extraction_cells; mission cannot be satisfied.")
			_warned_empty = true
		return false

	for npc in battle.units_of_faction(Unit.Faction.NEUTRAL):
		if npc.is_queued_for_deletion():
			continue
		if npc is CharacterScript and npc.character_data != null:
			return false

	var any_player: bool = false
	for player in battle.units_of_faction(Unit.Faction.PLAYER):
		if player.is_queued_for_deletion():
			continue
		any_player = true
		if not extraction_cells.has(player.current_cell):
			return false
	return any_player
