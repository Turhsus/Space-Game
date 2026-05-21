extends Resource
class_name TargetStrategy

# Abstract base for the "where does this skill go?" axis of a Skill.
# A strategy answers two questions:
#   - Where can the player click to confirm the skill? (UI highlighting)
#   - Given the confirming click, which units actually get hit?
#
# Skills without a target picker (e.g., self-buffs) return requires_target_click=false
# and skip straight to get_affected_units(user, Vector2i.ZERO, battle_map).

func requires_target_click() -> bool:
	return true


func get_valid_target_cells(_user: Unit, _battle_map: BattleMap) -> Array[Vector2i]:
	return []


func get_affected_units(_user: Unit, _target_cell: Vector2i, _battle_map: BattleMap) -> Array[Unit]:
	return []
