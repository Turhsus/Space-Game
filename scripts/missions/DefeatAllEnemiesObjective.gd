extends Objective
class_name DefeatAllEnemiesObjective


func is_satisfied(battle: BattleMap) -> bool:
	return battle.count_living_enemies() == 0
