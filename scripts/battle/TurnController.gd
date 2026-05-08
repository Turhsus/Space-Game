extends Node
class_name TurnController

# Owns the player → enemy → player turn cycle for a battle.
# BattleMap instantiates this as a child and calls end_unit_turn() when a
# unit completes its action. Enemy AI is dispatched per-unit from
# UnitStats.ai_behavior.

var battle: BattleMap
var current_turn: Unit.Faction = Unit.Faction.PLAYER
var _enemy_wave: int = 0


func end_unit_turn(unit: Unit) -> void:
	unit.set_acted(true)
	if battle.game_over:
		return
	if current_turn == Unit.Faction.PLAYER and _all_units_acted(Unit.Faction.PLAYER):
		_end_player_turn()


func _end_player_turn() -> void:
	current_turn = Unit.Faction.ENEMY
	_run_enemy_turn()


func _run_enemy_turn() -> void:
	for enemy in battle.units_of_faction(Unit.Faction.ENEMY):
		# Enemies queue_free'd by a player kill last turn may still appear here
		# until the deferred deletion runs at the next frame boundary.
		if not is_instance_valid(enemy):
			continue
		if battle.game_over:
			return
		_take_enemy_turn(enemy)
		await get_tree().create_timer(0.3).timeout
	if battle.game_over:
		return
	_enemy_wave += 1
	if battle.mission and battle.mission.behavior:
		battle.mission.behavior.on_enemy_turn_end(battle, _enemy_wave)
	_start_player_turn()


func _take_enemy_turn(enemy: Unit) -> void:
	var ai: AIBehavior = enemy.stats.ai_behavior if enemy.stats else null
	if ai:
		ai.take_turn(enemy, battle)
	else:
		enemy.set_acted(true)


func _start_player_turn() -> void:
	current_turn = Unit.Faction.PLAYER
	for unit in battle.units_of_faction(Unit.Faction.PLAYER):
		unit.set_acted(false)
	for unit in battle.units_of_faction(Unit.Faction.ENEMY):
		unit.set_acted(false)
	battle.refresh_fog()


func _all_units_acted(faction: Unit.Faction) -> bool:
	for unit in battle.units_of_faction(faction):
		if not unit.has_acted:
			return false
	return true
