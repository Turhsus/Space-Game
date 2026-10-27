extends Node2D
class_name Unit

# A single unit instance on the battle map.
# Placement is delegated to GridSystem — Unit doesn't move itself.

signal died(unit: Unit)

enum Faction { PLAYER, ENEMY, NEUTRAL, ALLY }

@export var stats: UnitStats
@export var unit_data: UnitData
@export var faction: Faction = Faction.PLAYER
@export var start_cell: Vector2i = Vector2i.ZERO

@onready var sprite: Sprite2D = $Sprite2D

var current_cell: Vector2i
var current_hp: int
var has_acted: bool = false
# Action points left this round. Refilled by TurnController at round start.
var current_ap: int = 0
# Persistent state attached by ApplyStatusEffect (or directly by code). Each
# entry is an ActiveStatus(template, remaining_turns); the template carries
# the behavior hooks, the wrapper holds per-application duration.
var active_statuses: Array[ActiveStatus] = []
var _health_bar: HealthBar
# Blue glowing rectangle shown while it's this unit's initiative slot. Created
# lazily the first time set_active_turn(true) is called.
var _turn_indicator: TurnIndicator


func _ready() -> void:
	if stats == null:
		push_warning("Unit '%s' has no stats assigned." % name)
		return
	if stats.texture:
		sprite.texture = stats.texture
	current_hp = get_max_hp()
	current_cell = start_cell

	_health_bar = HealthBar.new()
	add_child(_health_bar)
	_health_bar.set_health(current_hp, get_max_hp())


func get_max_hp() -> int:
	return unit_data.get_max_hp() if unit_data else 0


func get_move() -> int:
	return unit_data.get_move() if unit_data else 0


func get_defense() -> int:
	var base: int = unit_data.get_defense() if unit_data else 0
	return _apply_defense_modifiers(base)


# Runs every active status's modify_defense over the supplied base. Lives on
# Unit (not as a free function) so Character can override get_defense to use
# character_data while still going through the same modifier pipeline.
func _apply_defense_modifiers(base: int) -> int:
	var result: int = base
	for active in active_statuses:
		if active != null and active.template != null:
			result = active.template.modify_defense(self, result)
	return result


func get_attack() -> int:
	return unit_data.get_attack() if unit_data else 0


func get_vision() -> int:
	return unit_data.get_vision() if unit_data else 0


func get_agility() -> int:
	return unit_data.get_agility() if unit_data else 0


func get_max_ap() -> int:
	return stats.max_action_points if stats else 0


func can_afford(cost: int) -> bool:
	return current_ap >= cost


func refill_ap() -> void:
	_set_ap(get_max_ap())


func spend_ap(cost: int) -> void:
	_set_ap(current_ap - cost)


func refund_ap(cost: int) -> void:
	_set_ap(current_ap + cost)


func _set_ap(value: int) -> void:
	current_ap = clampi(value, 0, get_max_ap())
	if _health_bar:
		_health_bar.set_action_points(current_ap, get_max_ap())


func take_damage(amount: int) -> void:
	current_hp -= amount
	print("%s took %d damage (hp: %d)" % [name, amount, current_hp])
	if _health_bar:
		_health_bar.set_health(current_hp, get_max_hp())
	if current_hp <= 0:
		died.emit(self)


# Debug-only HP write. Unlike take_damage this never emits died, so setting a
# unit to 1 HP can't kill it mid-frame; it clamps to [1, max] instead.
func debug_set_hp(value: int) -> void:
	if not DebugMode.enabled:
		return
	current_hp = clampi(value, 1, maxi(1, get_max_hp()))
	if _health_bar:
		_health_bar.set_health(current_hp, get_max_hp())


func set_highlighted(highlighted: bool) -> void:
	if _health_bar:
		_health_bar.set_highlighted(highlighted)


# Shows/hides the blue glowing turn indicator. Driven by TurnController as the
# active initiative slot moves between units.
func set_active_turn(active: bool) -> void:
	if _turn_indicator == null:
		if not active:
			return
		_turn_indicator = TurnIndicator.new()
		_turn_indicator.z_index = 100  # above the unit sprite so it's always visible
		add_child(_turn_indicator)
	_turn_indicator.visible = active
	_turn_indicator.set_process(active)


func set_acted(value: bool) -> void:
	has_acted = value
	# Desaturate/dim the sprite so it's obvious which units are spent.
	modulate = Color(0.5, 0.5, 0.5, 1.0) if value else Color.WHITE


# Attach a status to this unit for `duration_turns` of this unit's turns.
# Multiple instances of the same template stack as separate entries (each
# ticks independently). Skills funnel through ApplyStatusEffect; gameplay
# code can call this directly for non-skill sources.
func apply_status(template: StatusEffect, duration_turns: int) -> void:
	if template == null or duration_turns <= 0:
		return
	var active := ActiveStatus.new(template, duration_turns)
	active_statuses.append(active)
	template.on_apply(self)


# Combat event hook: CombatCalculator calls this after a basic attack lands
# and the defender survives. Lets statuses like Riposte react.
func on_attacked(attacker: Unit) -> void:
	# Snapshot the array — a status's reaction (e.g., killing the attacker)
	# could remove statuses mid-iteration. Reactions to the counter-attack
	# itself are handled when CombatCalculator's recursive apply_attack runs.
	var snapshot: Array[ActiveStatus] = active_statuses.duplicate()
	for active in snapshot:
		if active != null and active.template != null:
			active.template.on_owner_attacked(self, attacker)


# Called by TurnController when this unit's initiative slot comes up. Ticks
# every active status down by one; expired statuses fire on_remove and drop
# off. Iterate backwards so removals are safe.
func on_turn_start() -> void:
	var i: int = active_statuses.size() - 1
	while i >= 0:
		var active: ActiveStatus = active_statuses[i]
		if active == null or active.template == null:
			active_statuses.remove_at(i)
		else:
			active.remaining_turns -= 1
			active.template.on_turn_start(self)
			if active.remaining_turns <= 0:
				active.template.on_remove(self)
				active_statuses.remove_at(i)
		i -= 1
