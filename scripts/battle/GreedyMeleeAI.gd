extends AIBehavior
class_name GreedyMeleeAI

# Walks toward the nearest reachable player and attacks if adjacent.


func take_turn(enemy: Unit, battle: BattleMap) -> void:
	var target: Unit = _closest_player(enemy, battle)
	if target == null:
		enemy.set_acted(true)
		return

	if _are_adjacent(enemy.current_cell, target.current_cell):
		CombatCalculator.apply_attack(enemy, target)
		enemy.set_acted(true)
		return

	var best_cell: Vector2i = _best_move_cell(enemy, target, battle)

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
		var path: Array[Vector2i] = _path_to_adjacent(enemy.current_cell, player.current_cell, battle)
		var d: int = path.size() if not path.is_empty() else 1_000_000
		if d < best_dist:
			best_dist = d
			best = player
	return best


func _best_move_cell(enemy: Unit, target: Unit, battle: BattleMap) -> Vector2i:
	var path: Array[Vector2i] = _path_to_adjacent(enemy.current_cell, target.current_cell, battle)
	if path.is_empty():
		return enemy.current_cell

	var remaining: int = enemy.stats.move_range
	var dest: Vector2i = enemy.current_cell
	for i in range(1, path.size()):
		var cell: Vector2i = path[i]
		var tile_type: TileType = battle.grid.get_tile_type(cell)
		var cost: int = tile_type.move_cost if tile_type else 1
		if remaining < cost:
			break
		remaining -= cost
		dest = cell
	return dest


# Returns the shortest A* path from from_cell to any passable cell adjacent to to_cell.
# Returns empty if to_cell is completely surrounded by walls/units.
func _path_to_adjacent(from_cell: Vector2i, to_cell: Vector2i, battle: BattleMap) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var adj: Vector2i = to_cell + offset
		if not battle.grid.is_in_bounds(adj):
			continue
		var path: Array[Vector2i] = battle.grid.find_path(from_cell, adj)
		if path.is_empty():
			continue
		if best.is_empty() or path.size() < best.size():
			best = path
	return best


func _are_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return abs(a.x - b.x) + abs(a.y - b.y) == 1
