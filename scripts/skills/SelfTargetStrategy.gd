extends TargetStrategy
class_name SelfTargetStrategy

# No target picker; the skill resolves immediately against the user.

func requires_target_click() -> bool:
	return false


func get_affected_units(user: Unit, _target_cell: Vector2i, _battle_map: BattleMap) -> Array[Unit]:
	var result: Array[Unit] = []
	if user != null:
		result.append(user)
	return result
