extends AIBehavior
class_name GreedyMeleeAI

# Walks toward the nearest player within move range and attacks if adjacent.


func take_turn(enemy: Unit, battle: BattleMap) -> void:
	var target: Unit = _closest_player(enemy, battle)
	if target == null:
		enemy.set_acted(true)
		return

	if _are_adjacent(enemy.current_cell, target.current_cell):
		CombatCalculator.apply_attack(enemy, target)
		enemy.set_acted(true)
		return

	var reachable: Array[Vector2i] = battle.grid.get_reachable_cells(enemy.current_cell, enemy.stats.move_range)
	var best_cell: Vector2i = enemy.current_cell
	var best_dist: int = _manhattan(enemy.current_cell, target.current_cell)
	for cell in reachable:
		var d: int = _manhattan(cell, target.current_cell)
		if d < best_dist:
			best_dist = d
			best_cell = cell

	if best_cell != enemy.current_cell:
		battle.grid.move_unit(enemy, best_cell)
		enemy.current_cell = best_cell

	if _are_adjacent(enemy.current_cell, target.current_cell):
		CombatCalculator.apply_attack(enemy, target)

	enemy.set_acted(true)


func _closest_player(enemy: Unit, battle: BattleMap) -> Unit:
	var best: Unit = null
	var best_dist: int = 1_000_000
	for player in battle.units_of_faction(Unit.Faction.PLAYER):
		var d: int = _manhattan(enemy.current_cell, player.current_cell)
		if d < best_dist:
			best_dist = d
			best = player
	return best


func _manhattan(a: Vector2i, b: Vector2i) -> int:
	return abs(a.x - b.x) + abs(a.y - b.y)


func _are_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return _manhattan(a, b) == 1
