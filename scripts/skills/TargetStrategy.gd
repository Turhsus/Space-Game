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


# Cells to paint with the attack overlay while targeting. Defaults to the valid
# target cells, but range-based strategies override this to show the whole reach
# (every in-range cell, target or not). Confirming a click is still gated on
# get_valid_target_cells, so the wider overlay is purely visual.
func get_highlight_cells(user: Unit, battle_map: BattleMap) -> Array[Vector2i]:
	return get_valid_target_cells(user, battle_map)


func get_affected_units(_user: Unit, _target_cell: Vector2i, _battle_map: BattleMap) -> Array[Unit]:
	return []


# Range multiplier granted by the user's unique ability (1.0 if none). Range-
# based strategies multiply their authored range by this so per-character
# buffs like Vahant's Extended Reach apply uniformly.
func _user_range_multiplier(user: Unit) -> float:
	if user is Character:
		var data: CharacterData = (user as Character).character_data
		if data != null and data.unique_ability != null:
			return data.unique_ability.get_skill_range_multiplier()
	return 1.0
