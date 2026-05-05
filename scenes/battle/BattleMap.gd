extends Node2D

@onready var grid: GridSystem = $GridSystem
@onready var units_root: Node2D = $Units
@onready var highlights_root: Node2D = $Highlights

# Drag CellHighlight.tscn into this slot in the Inspector.
@export var highlight_scene: PackedScene

# Drag Enemy.tscn into this slot. One enemy is spawned at a random empty cell on _ready.
@export var enemy_scene: PackedScene

var selected_unit: Unit = null
var reachable_cells: Array[Vector2i] = []


func _ready() -> void:
	# Place pre-authored units (player) at their inspector-configured start_cell.
	for child in units_root.get_children():
		if child is Unit:
			grid.place_unit(child, child.start_cell)

	# Spawn enemy programmatically — random cell, must be after player is registered.
	_spawn_enemy()


func _spawn_enemy() -> void:
	if enemy_scene == null:
		return
	var cell: Vector2i = _random_empty_cell()
	var enemy: Unit = enemy_scene.instantiate() as Unit
	enemy.start_cell = cell
	units_root.add_child(enemy)
	grid.place_unit(enemy, cell)


func _random_empty_cell() -> Vector2i:
	while true:
		var cell: Vector2i = Vector2i(
			randi_range(0, GridSystem.MAP_WIDTH - 1),
			randi_range(0, GridSystem.MAP_HEIGHT - 1)
		)
		if grid.is_walkable(cell):
			return cell
	return Vector2i.ZERO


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

	var unit_at_cell: Unit = grid.get_unit_at(cell) as Unit

	if selected_unit == null:
		# Nothing selected — pick up a unit if one is here.
		if unit_at_cell:
			_select(unit_at_cell)
		return

	# A unit is already selected. Decide what the click means.
	if unit_at_cell == selected_unit:
		_deselect()
	elif unit_at_cell:
		_deselect()
		_select(unit_at_cell)
	elif cell in reachable_cells:
		grid.move_unit(selected_unit, cell)
		selected_unit.current_cell = cell
		_deselect()
	else:
		_deselect()


# ── Selection ─────────────────────────────────────────────────────────────────

func _select(unit: Unit) -> void:
	selected_unit = unit
	reachable_cells = grid.get_reachable_cells(unit.current_cell, unit.stats.move_range)
	_show_highlights(reachable_cells)


func _deselect() -> void:
	selected_unit = null
	reachable_cells = []
	_clear_highlights()


# ── Highlight rendering ───────────────────────────────────────────────────────

func _show_highlights(cells: Array[Vector2i]) -> void:
	if highlight_scene == null:
		return
	for cell in cells:
		var hl: Node2D = highlight_scene.instantiate()
		highlights_root.add_child(hl)
		hl.position = grid.cell_to_world(cell)


func _clear_highlights() -> void:
	for child in highlights_root.get_children():
		child.queue_free()
