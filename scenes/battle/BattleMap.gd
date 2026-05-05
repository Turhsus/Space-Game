extends Node2D

@onready var grid: GridSystem = $GridSystem
@onready var units_root: Node2D = $Units
@onready var highlights_root: Node2D = $Highlights
@onready var action_menu: ActionMenu = $UI/ActionMenu
@onready var death_sound: AudioStreamPlayer = $DeathSound

@export var highlight_scene: PackedScene
@export var attack_highlight_scene: PackedScene
@export var enemy_scene: PackedScene

enum Phase { IDLE, SELECTED, AWAITING_ACTION, ATTACK_TARGETING }

var phase: Phase = Phase.IDLE
var selected_unit: Unit = null
var reachable_cells: Array[Vector2i] = []
var attack_target_cells: Array[Vector2i] = []


func _ready() -> void:
	for child in units_root.get_children():
		if child is Unit:
			_register_unit(child)
			grid.place_unit(child, child.start_cell)

	_spawn_enemy()

	action_menu.attack_chosen.connect(_on_attack_chosen)
	action_menu.wait_chosen.connect(_on_wait_chosen)


func _register_unit(unit: Unit) -> void:
	unit.died.connect(_on_unit_died)


func _spawn_enemy() -> void:
	if enemy_scene == null:
		return
	var cell: Vector2i = _random_empty_cell()
	var enemy: Unit = enemy_scene.instantiate() as Unit
	enemy.start_cell = cell
	units_root.add_child(enemy)
	_register_unit(enemy)
	grid.place_unit(enemy, cell)


func _on_unit_died(unit: Unit) -> void:
	grid.remove_unit(unit)
	if unit.stats and unit.stats.death_sound:
		death_sound.stream = unit.stats.death_sound
		death_sound.play()
	if unit == selected_unit:
		_deselect()
	unit.queue_free()


# ── Input ─────────────────────────────────────────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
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
	if unit_at_cell:
		_select(unit_at_cell)


func _handle_selected_click(cell: Vector2i) -> void:
	var unit_at_cell: Unit = grid.get_unit_at(cell) as Unit
	if unit_at_cell == selected_unit:
		# Click own cell — stay in place, proceed to action phase.
		_clear_highlights()
		_enter_action_phase()
	elif unit_at_cell:
		_deselect()
		_select(unit_at_cell)
	elif cell in reachable_cells:
		grid.move_unit(selected_unit, cell)
		selected_unit.current_cell = cell
		_clear_highlights()
		_enter_action_phase()
	else:
		_deselect()


func _handle_attack_target_click(cell: Vector2i) -> void:
	if cell in attack_target_cells:
		var target: Unit = grid.get_unit_at(cell) as Unit
		if target and target.faction != selected_unit.faction:
			CombatCalculator.apply_attack(selected_unit, target)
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
	_deselect()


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
