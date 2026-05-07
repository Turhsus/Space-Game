extends Node2D

@onready var grid: GridSystem = $GridSystem
@onready var units_root: Node2D = $Units
@onready var highlights_root: Node2D = $Highlights
@onready var action_menu: ActionMenu = $UI/ActionMenu
@onready var victory_screen: VictoryScreen = $UI/VictoryScreen
@onready var defeat_screen: DefeatScreen = $UI/DefeatScreen
@onready var death_sound: AudioStreamPlayer = $DeathSound

@export var highlight_scene: PackedScene
@export var attack_highlight_scene: PackedScene
@export var unit_scene: PackedScene
@export var enemy_stats: UnitStats
@export var player_start_cells: Array[Vector2i] = []

enum Phase { IDLE, SELECTED, AWAITING_ACTION, ATTACK_TARGETING }

const MAX_ENEMY_SPAWNS: int = 5

var phase: Phase = Phase.IDLE
var selected_unit: Unit = null
var reachable_cells: Array[Vector2i] = []
var attack_target_cells: Array[Vector2i] = []
var current_turn: Unit.Faction = Unit.Faction.PLAYER
var enemies_spawned: int = 0
var enemies_killed: int = 0
var game_over: bool = false


func _ready() -> void:
	for child in units_root.get_children():
		if child is Unit:
			_register_unit(child)
			grid.place_unit(child, child.start_cell)

	_deploy_roster()
	_spawn_enemy()

	action_menu.attack_chosen.connect(_on_attack_chosen)
	action_menu.wait_chosen.connect(_on_wait_chosen)


func _register_unit(unit: Unit) -> void:
	unit.died.connect(_on_unit_died)


func _deploy_roster() -> void:
	if unit_scene == null:
		return
	var deployable: Array[CharacterData] = CampaignManager.get_deployable()
	for i in deployable.size():
		if i >= player_start_cells.size():
			break
		var character: CharacterData = deployable[i]
		var unit: Unit = unit_scene.instantiate() as Unit
		unit.stats = character.class_stats
		unit.faction = Unit.Faction.PLAYER
		unit.start_cell = player_start_cells[i]
		unit.character = character
		units_root.add_child(unit)
		_register_unit(unit)
		grid.place_unit(unit, unit.start_cell)


func _spawn_enemy() -> void:
	if unit_scene == null or enemy_stats == null:
		return
	if enemies_spawned >= MAX_ENEMY_SPAWNS:
		return
	var cell: Vector2i = _random_empty_cell()
	var enemy: Unit = unit_scene.instantiate() as Unit
	enemy.stats = enemy_stats
	enemy.faction = Unit.Faction.ENEMY
	enemy.start_cell = cell
	units_root.add_child(enemy)
	_register_unit(enemy)
	grid.place_unit(enemy, cell)
	enemies_spawned += 1


func _on_unit_died(unit: Unit) -> void:
	grid.remove_unit(unit)
	if unit.stats and unit.stats.death_sound:
		death_sound.stream = unit.stats.death_sound
		death_sound.play()
	if unit == selected_unit:
		_deselect()
	if unit.faction == Unit.Faction.ENEMY:
		enemies_killed += 1
	unit.queue_free()
	_check_victory()
	_check_defeat()


func _check_victory() -> void:
	if game_over:
		return
	if enemies_killed >= MAX_ENEMY_SPAWNS:
		game_over = true
		victory_screen.show_victory()


func _check_defeat() -> void:
	if game_over:
		return
	# Mission fails if the main character is downed.
	var main: CharacterData = CampaignManager.get_main_character()
	if main and not _has_living_unit_for(main):
		game_over = true
		defeat_screen.show_defeat()
		return
	# A unit that just queue_free'd is still a child until end of frame —
	# is_queued_for_deletion() filters it out so we count only living players.
	for player in _units_of_faction(Unit.Faction.PLAYER):
		if not player.is_queued_for_deletion():
			return
	game_over = true
	defeat_screen.show_defeat()


func _has_living_unit_for(character: CharacterData) -> bool:
	for unit in _units_of_faction(Unit.Faction.PLAYER):
		if unit.character == character and not unit.is_queued_for_deletion():
			return true
	return false


# ── Input ─────────────────────────────────────────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if game_over:
		return
	if not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_deselect()
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return

	var cell: Vector2i = grid.world_to_cell(get_global_mouse_position())
	if not grid.is_in_bounds(cell):
		_deselect()
		return

	match phase:
		Phase.IDLE:
			_handle_idle_click(cell)
		Phase.SELECTED:
			_handle_selected_click(cell)
		Phase.AWAITING_ACTION:
			pass  # Menu drives transitions via its signals.
		Phase.ATTACK_TARGETING:
			_handle_attack_target_click(cell)


func _handle_idle_click(cell: Vector2i) -> void:
	var unit_at_cell: Unit = grid.get_unit_at(cell) as Unit
	if unit_at_cell and _can_select(unit_at_cell):
		_select(unit_at_cell)


func _handle_selected_click(cell: Vector2i) -> void:
	var unit_at_cell: Unit = grid.get_unit_at(cell) as Unit
	if unit_at_cell == selected_unit:
		# Click own cell — stay in place, proceed to action phase.
		_clear_highlights()
		_enter_action_phase()
	elif unit_at_cell and _can_select(unit_at_cell):
		_deselect()
		_select(unit_at_cell)
	elif cell in reachable_cells:
		grid.move_unit(selected_unit, cell)
		selected_unit.current_cell = cell
		_clear_highlights()
		_enter_action_phase()
	else:
		_deselect()


func _can_select(unit: Unit) -> bool:
	return unit.faction == current_turn and not unit.has_acted


func _handle_attack_target_click(cell: Vector2i) -> void:
	if cell in attack_target_cells:
		var target: Unit = grid.get_unit_at(cell) as Unit
		if target and target.faction != selected_unit.faction:
			CombatCalculator.apply_attack(selected_unit, target)
			_end_unit_turn(selected_unit)
			return
	_deselect()


# ── Phases ────────────────────────────────────────────────────────────────────

func _select(unit: Unit) -> void:
	selected_unit = unit
	phase = Phase.SELECTED
	reachable_cells = grid.get_reachable_cells(unit.current_cell, unit.stats.move_range)
	_show_highlights(reachable_cells, highlight_scene)


func _deselect() -> void:
	selected_unit = null
	phase = Phase.IDLE
	reachable_cells = []
	attack_target_cells = []
	_clear_highlights()
	action_menu.hide_menu()


func _enter_action_phase() -> void:
	phase = Phase.AWAITING_ACTION
	attack_target_cells = _adjacent_enemy_cells(selected_unit)
	_position_menu_near_unit(selected_unit)
	action_menu.show_menu(not attack_target_cells.is_empty())


func _position_menu_near_unit(unit: Unit) -> void:
	# Anchor the menu's top-left at the unit's top-right corner.
	# Convert the world-space anchor point to screen-space (accounts for camera pan/zoom).
	var unit_top_right_world: Vector2 = unit.position + Vector2(32, -64)
	var screen_pos: Vector2 = get_viewport().canvas_transform * unit_top_right_world
	action_menu.global_position = screen_pos


func _on_attack_chosen() -> void:
	phase = Phase.ATTACK_TARGETING
	_show_highlights(attack_target_cells, attack_highlight_scene)


func _on_wait_chosen() -> void:
	_end_unit_turn(selected_unit)


# ── Turn flow ────────────────────────────────────────────────────────────────

func _end_unit_turn(unit: Unit) -> void:
	# Called after a unit completes its action (attack or wait).
	unit.set_acted(true)
	_deselect()
	if game_over:
		return
	if current_turn == Unit.Faction.PLAYER and _all_units_acted(Unit.Faction.PLAYER):
		_end_player_turn()


func _end_player_turn() -> void:
	current_turn = Unit.Faction.ENEMY
	_run_enemy_turn()


func _run_enemy_turn() -> void:
	for enemy in _units_of_faction(Unit.Faction.ENEMY):
		# Enemies queue_free'd by a player kill last turn may still appear here
		# until the deferred deletion runs at the next frame boundary.
		if not is_instance_valid(enemy):
			continue
		if game_over:
			return
		_take_enemy_turn(enemy)
		await get_tree().create_timer(0.3).timeout
	if game_over:
		return
	_spawn_enemy()
	_start_player_turn()


func _take_enemy_turn(enemy: Unit) -> void:
	# Greedy AI: walk toward the nearest player (within move range) and attack if adjacent.
	var target: Unit = _closest_player(enemy)
	if target == null:
		enemy.set_acted(true)
		return

	if _are_adjacent(enemy.current_cell, target.current_cell):
		CombatCalculator.apply_attack(enemy, target)
		enemy.set_acted(true)
		return

	var reachable: Array[Vector2i] = grid.get_reachable_cells(enemy.current_cell, enemy.stats.move_range)
	var best_cell: Vector2i = enemy.current_cell
	var best_dist: int = _manhattan(enemy.current_cell, target.current_cell)
	for cell in reachable:
		var d: int = _manhattan(cell, target.current_cell)
		if d < best_dist:
			best_dist = d
			best_cell = cell

	if best_cell != enemy.current_cell:
		grid.move_unit(enemy, best_cell)
		enemy.current_cell = best_cell

	if _are_adjacent(enemy.current_cell, target.current_cell):
		CombatCalculator.apply_attack(enemy, target)

	enemy.set_acted(true)


func _closest_player(enemy: Unit) -> Unit:
	var best: Unit = null
	var best_dist: int = 1_000_000
	for player in _units_of_faction(Unit.Faction.PLAYER):
		var d: int = _manhattan(enemy.current_cell, player.current_cell)
		if d < best_dist:
			best_dist = d
			best = player
	return best


func _manhattan(a: Vector2i, b: Vector2i) -> int:
	return abs(a.x - b.x) + abs(a.y - b.y)


func _are_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return _manhattan(a, b) == 1


func _start_player_turn() -> void:
	current_turn = Unit.Faction.PLAYER
	for unit in _units_of_faction(Unit.Faction.PLAYER):
		unit.set_acted(false)
	for unit in _units_of_faction(Unit.Faction.ENEMY):
		unit.set_acted(false)


func _units_of_faction(faction: Unit.Faction) -> Array[Unit]:
	var result: Array[Unit] = []
	for child in units_root.get_children():
		if child is Unit and (child as Unit).faction == faction:
			result.append(child)
	return result


func _all_units_acted(faction: Unit.Faction) -> bool:
	for unit in _units_of_faction(faction):
		if not unit.has_acted:
			return false
	return true


# ── Helpers ───────────────────────────────────────────────────────────────────

func _adjacent_enemy_cells(unit: Unit) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var offsets: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)
	]
	for offset in offsets:
		var neighbor: Vector2i = unit.current_cell + offset
		if not grid.is_in_bounds(neighbor):
			continue
		var occupant: Unit = grid.get_unit_at(neighbor) as Unit
		if occupant and occupant.faction != unit.faction:
			cells.append(neighbor)
	return cells


func _show_highlights(cells: Array[Vector2i], scene: PackedScene) -> void:
	_clear_highlights()
	if scene == null:
		return
	for cell in cells:
		var hl: Node2D = scene.instantiate()
		highlights_root.add_child(hl)
		hl.position = grid.cell_to_world(cell)


func _clear_highlights() -> void:
	for child in highlights_root.get_children():
		child.queue_free()


func _random_empty_cell() -> Vector2i:
	while true:
		var cell: Vector2i = Vector2i(
			randi_range(0, GridSystem.MAP_WIDTH - 1),
			randi_range(0, GridSystem.MAP_HEIGHT - 1)
		)
		if grid.is_walkable(cell):
			return cell
	return Vector2i.ZERO
