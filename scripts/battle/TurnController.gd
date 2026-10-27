extends Node
class_name TurnController

# Initiative-based turn order.
# At mission start, each unit rolls initiative = agility + randi_range(1, 4).
# That order persists for the entire mission (a unit's roll is fixed once made).
# Units act in initiative order (high to low). Ties broken by raw agility, then
# by faction (PLAYER before others). Players still tied can be played in any
# order chosen by the player.
#
# A player unit's slot lasts until it spends all its action points or the
# player presses End Turn. AP refills for every unit at the start of a round.
#
# A "round" is one pass through every unit. When the queue empties the round
# ends; mission behavior hooks fire (e.g. spawn-per-round) then the next round
# begins with the same initiative order. Mid-battle spawns roll once and slot
# into both the persistent order and the current round's remaining queue.

var battle: BattleMap

# Unit -> int (rolled once, kept for the mission unless the unit dies).
var _initiative: Dictionary = {}
# Persistent initiative-sorted list of living units.
var _order: Array[Unit] = []
# Units remaining to act this round (a copy of _order at round start, minus
# units that have acted or died).
var _queue: Array[Unit] = []
var _round: int = 0
# Guards _advance against re-entrance from synchronous end_unit_turn calls.
var _advancing: bool = false
# Tracks which unit currently holds the front of the queue, so on_turn_start
# fires exactly once per unit per turn (when it first becomes the front).
var _current_unit: Unit = null


func start_battle() -> void:
	_initiative.clear()
	_order.clear()
	for unit in battle.all_units():
		_roll_and_insert(unit)
	_begin_round()


# ── Public API used by BattleMap ──────────────────────────────────────────────

func can_act(unit: Unit) -> bool:
	return active_units().has(unit)


# Units the player (or AI) may act with right now. For an enemy at the front,
# just that enemy. For a player at the front, the whole tied player group
# (same initiative AND same speed) — the player picks order within the group.
func active_units() -> Array[Unit]:
	var result: Array[Unit] = []
	if _queue.is_empty():
		return result
	var first: Unit = _queue[0]
	if first.faction != Unit.Faction.PLAYER:
		result.append(first)
		return result
	var init0: int = int(_initiative.get(first, 0))
	var agility0: int = _agility_of(first)
	for unit in _queue:
		if unit.faction != Unit.Faction.PLAYER:
			break
		if int(_initiative.get(unit, 0)) != init0:
			break
		if _agility_of(unit) != agility0:
			break
		result.append(unit)
	return result


func end_unit_turn(unit: Unit) -> void:
	# Called by BattleMap when a player unit runs out of AP or ends its turn.
	# Enemy turns are driven internally by _advance. A unit that died during
	# its own action (e.g. to a counter-attack) is already off the queue, but
	# we still advance so the round doesn't stall on it.
	if battle.game_over:
		return
	if _queue.has(unit):
		unit.set_acted(true)
		_queue.erase(unit)
	_advance()


func on_unit_spawned(unit: Unit) -> void:
	# Mid-battle spawn: roll once, insert into both persistent order and the
	# current round's remaining queue. Never preempt the unit currently up.
	_roll_and_insert(unit)
	unit.refill_ap()
	var pos: int = _sorted_position(_queue, unit)
	if pos == 0 and not _queue.is_empty():
		pos = 1
	_queue.insert(pos, unit)
	print("[Turn] Mid-battle spawn: %s init=%d (round %d)" % [
		unit.name, int(_initiative.get(unit, 0)), _round
	])
	_print_turn_order()


func clear_active_indicators() -> void:
	for unit in _order:
		if is_instance_valid(unit):
			unit.set_active_turn(false)


# Drops a unit that has left the battle for good (died or exited the map).
func on_unit_removed(unit: Unit) -> void:
	_queue.erase(unit)
	_order.erase(unit)
	_initiative.erase(unit)


# ── Internals ─────────────────────────────────────────────────────────────────

func _roll_and_insert(unit: Unit) -> void:
	var agility: int = _agility_of(unit)
	var init: int = agility + randi_range(1, 4)
	_initiative[unit] = init
	var pos: int = _sorted_position(_order, unit)
	_order.insert(pos, unit)


func _sorted_position(arr: Array[Unit], unit: Unit) -> int:
	var i: int = 0
	while i < arr.size():
		if _goes_before(unit, arr[i]):
			return i
		i += 1
	return arr.size()


# True if a should act before b.
func _goes_before(a: Unit, b: Unit) -> bool:
	var ai: int = int(_initiative.get(a, 0))
	var bi: int = int(_initiative.get(b, 0))
	if ai != bi:
		return ai > bi
	var aagility: int = _agility_of(a)
	var bagility: int = _agility_of(b)
	if aagility != bagility:
		return aagility > bagility
	# Same initiative and agility: PLAYER goes first.
	var ap: int = 0 if a.faction == Unit.Faction.PLAYER else 1
	var bp: int = 0 if b.faction == Unit.Faction.PLAYER else 1
	return ap < bp


func _agility_of(unit: Unit) -> int:
	return unit.get_agility() if unit else 0


func _begin_round() -> void:
	# Bail out if there are no units to drive. Otherwise _advance falls through
	# the empty queue, calls _end_round, which calls _begin_round again — an
	# infinite recursion that hits the GDScript stack limit.
	if _order.is_empty():
		push_warning("TurnController: no units in battle; nothing to advance.")
		return
	_round += 1
	_queue = _order.duplicate()
	for unit in _queue:
		unit.set_acted(false)
		unit.refill_ap()
	_current_unit = null
	battle.refresh_fog()
	_print_turn_order()
	_advance()


func _advance() -> void:
	if _advancing:
		return
	_advancing = true
	while not battle.game_over and not _queue.is_empty():
		var next: Unit = _queue[0]
		_notify_turn_start(next)
		if next.faction == Unit.Faction.PLAYER:
			_advancing = false
			return
		await get_tree().create_timer(0.3).timeout
		if battle.game_over:
			_advancing = false
			return
		if _queue.is_empty():
			break
		next = _queue[0]
		_notify_turn_start(next)
		if next.faction == Unit.Faction.PLAYER:
			_advancing = false
			return
		if not is_instance_valid(next):
			_queue.pop_front()
			continue
		_take_enemy_turn(next)
		if is_instance_valid(next) and _queue.has(next):
			next.set_acted(true)
			_queue.erase(next)
	_advancing = false
	if not battle.game_over and _queue.is_empty():
		_end_round()


# Fires the unit's on_turn_start hook exactly once when it first becomes the
# front of the queue. Buff ticking lives there.
func _notify_turn_start(unit: Unit) -> void:
	if unit == _current_unit:
		return
	_current_unit = unit
	if is_instance_valid(unit):
		unit.on_turn_start()
	_refresh_active_indicators()


# Shows the blue glowing turn indicator on whichever units may act right now
# (the front of the queue, or the whole tied player group), and clears it
# everywhere else. Called whenever the front of the queue changes.
func _refresh_active_indicators() -> void:
	var active: Array[Unit] = [] if battle.game_over else active_units()
	for unit in _order:
		if is_instance_valid(unit):
			unit.set_active_turn(unit in active)


func _take_enemy_turn(enemy: Unit) -> void:
	if DebugMode.is_skipping_enemy_turns():
		return
	var ai: AIBehavior = enemy.stats.ai_behavior if enemy.stats else null
	if ai:
		ai.take_turn(enemy, battle)


func _end_round() -> void:
	if battle.mission and battle.mission.behavior:
		battle.mission.behavior.on_round_end(battle, _round)
	if battle.game_over:
		return
	_begin_round()


# ── Debug hooks ───────────────────────────────────────────────────────────────

# Moves a living unit to the front of this round's queue and clears its acted
# flag, so it can be played out of order. If the queue is mid-advance (an enemy
# turn is awaiting its timer) the loop picks the unit up on its next pass.
func debug_force_turn(unit: Unit) -> void:
	if not DebugMode.enabled or unit == null or not _order.has(unit):
		return
	_queue.erase(unit)
	_queue.insert(0, unit)
	unit.set_acted(false)
	unit.refill_ap()
	# Force _notify_turn_start to fire for the new front even if this unit was
	# the last one notified.
	_current_unit = null
	_advance()


# Puts every spent player unit back into this round's queue, in initiative
# order, so the squad can act again without ending the round.
func debug_reactivate_players() -> void:
	if not DebugMode.enabled:
		return
	for unit in _order:
		if not is_instance_valid(unit):
			continue
		if unit.faction != Unit.Faction.PLAYER or _queue.has(unit):
			continue
		unit.set_acted(false)
		unit.refill_ap()
		_queue.insert(_sorted_position(_queue, unit), unit)
	_current_unit = null
	_refresh_active_indicators()
	_advance()


func _print_turn_order() -> void:
	print("=== Round %d turn order (remaining) ===" % _round)
	for i in _queue.size():
		var u: Unit = _queue[i]
		var faction_str: String = Unit.Faction.keys()[u.faction]
		print("  %d. %s [%s] init=%d agility=%d" % [
			i + 1, u.name, faction_str, int(_initiative.get(u, 0)), _agility_of(u)
		])
