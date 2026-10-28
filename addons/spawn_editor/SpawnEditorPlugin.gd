@tool
extends EditorPlugin

# Viewport tool for MissionSpawnEditor nodes. With one selected:
#   Squad mode, left-click  — toggle a cell in mission.player_start_cells
#   Enemy mode, left-click  — pick a UnitData from a popup; places (or swaps)
#                             the EnemyPlacement on that cell
#   Right-click             — erase whatever spawn is on the cell
# A cell holds at most one spawn, so placing one kind replaces the other.
# Every edit is undoable and saved straight to the mission's .tres.

const UNITS_DIR := "res://resources/units"

enum Mode { SQUAD, ENEMY }

var _editor: MissionSpawnEditor
var _mode: Mode = Mode.SQUAD
var _toolbar: HBoxContainer
var _enemy_menu: PopupMenu
var _enemy_choices: Array[UnitData] = []
var _pending_cell: Vector2i


func _enter_tree() -> void:
	_toolbar = HBoxContainer.new()
	var group := ButtonGroup.new()
	for entry in [["Squad spawn", Mode.SQUAD], ["Enemy spawn", Mode.ENEMY]]:
		var button := Button.new()
		button.text = entry[0]
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = entry[1] == _mode
		button.pressed.connect(func() -> void: _mode = entry[1])
		_toolbar.add_child(button)
	var hint := Label.new()
	hint.text = "LMB: place   RMB: erase"
	_toolbar.add_child(hint)
	_toolbar.hide()
	add_control_to_container(CONTAINER_CANVAS_EDITOR_MENU, _toolbar)

	_enemy_menu = PopupMenu.new()
	_enemy_menu.id_pressed.connect(_on_enemy_chosen)
	EditorInterface.get_base_control().add_child(_enemy_menu)


func _exit_tree() -> void:
	remove_control_from_container(CONTAINER_CANVAS_EDITOR_MENU, _toolbar)
	_toolbar.queue_free()
	_enemy_menu.queue_free()


func _handles(object: Object) -> bool:
	return object is MissionSpawnEditor


func _edit(object: Object) -> void:
	if is_instance_valid(_editor):
		_editor.hover_cell = null
	_editor = object as MissionSpawnEditor


func _make_visible(visible: bool) -> void:
	_toolbar.visible = visible
	if not visible and is_instance_valid(_editor):
		_editor.hover_cell = null


func _forward_canvas_gui_input(event: InputEvent) -> bool:
	if not is_instance_valid(_editor) or not _editor.can_edit():
		return false
	var cell: Vector2i = _editor.cell_at_mouse()
	var on_map: bool = _editor.has_cell(cell)
	if event is InputEventMouseMotion:
		_editor.hover_cell = cell if on_map else null
		return false
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or not on_map:
		return false
	match click.button_index:
		MOUSE_BUTTON_RIGHT:
			_erase(cell)
		MOUSE_BUTTON_LEFT:
			if _mode == Mode.SQUAD:
				_toggle_squad(cell)
			else:
				_open_enemy_menu(cell)
		_:
			return false
	return true


func _toggle_squad(cell: Vector2i) -> void:
	var starts: Array[Vector2i] = _starts_copy()
	if starts.has(cell):
		starts.erase(cell)
	else:
		starts.append(cell)
	_commit("Toggle squad spawn", starts, _enemies_without(cell))


func _erase(cell: Vector2i) -> void:
	var mission: MissionData = _editor.mission
	var starts: Array[Vector2i] = _starts_copy()
	starts.erase(cell)
	var enemies: Array[EnemyPlacement] = _enemies_without(cell)
	if starts.size() == mission.player_start_cells.size() and enemies.size() == mission.enemy_placements.size():
		return
	_commit("Erase spawn", starts, enemies)


func _open_enemy_menu(cell: Vector2i) -> void:
	_pending_cell = cell
	_enemy_choices = _find_unit_data(UNITS_DIR)
	_enemy_menu.clear()
	for i in _enemy_choices.size():
		var data: UnitData = _enemy_choices[i]
		var label: String = data.display_name if data.display_name != "" else data.resource_path.get_file().get_basename()
		_enemy_menu.add_item(label, i)
		if data.base_stats != null and data.base_stats.texture != null:
			var index: int = _enemy_menu.get_item_index(i)
			_enemy_menu.set_item_icon(index, data.base_stats.texture)
			_enemy_menu.set_item_icon_max_width(index, 32)
	if _enemy_choices.is_empty():
		_enemy_menu.add_item("No UnitData found in %s" % UNITS_DIR)
		_enemy_menu.set_item_disabled(0, true)
	var base: Control = EditorInterface.get_base_control()
	_enemy_menu.position = Vector2i(base.get_screen_transform() * base.get_local_mouse_position())
	_enemy_menu.reset_size()
	_enemy_menu.popup()


func _on_enemy_chosen(id: int) -> void:
	if not is_instance_valid(_editor) or not _editor.can_edit():
		return
	var placement := EnemyPlacement.new()
	placement.unit_data = _enemy_choices[id]
	placement.cell = _pending_cell
	var starts: Array[Vector2i] = _starts_copy()
	starts.erase(_pending_cell)
	var enemies: Array[EnemyPlacement] = _enemies_without(_pending_cell)
	enemies.append(placement)
	_commit("Set enemy spawn", starts, enemies)


func _starts_copy() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	out.assign(_editor.mission.player_start_cells)
	return out


func _enemies_without(cell: Vector2i) -> Array[EnemyPlacement]:
	var out: Array[EnemyPlacement] = []
	for placement in _editor.mission.enemy_placements:
		if placement == null or placement.cell != cell:
			out.append(placement)
	return out


func _commit(action: String, starts: Array[Vector2i], enemies: Array[EnemyPlacement]) -> void:
	var mission: MissionData = _editor.mission
	var undo_redo := get_undo_redo()
	undo_redo.create_action(action)
	undo_redo.add_do_property(mission, "player_start_cells", starts)
	undo_redo.add_do_property(mission, "enemy_placements", enemies)
	undo_redo.add_undo_property(mission, "player_start_cells", mission.player_start_cells.duplicate())
	undo_redo.add_undo_property(mission, "enemy_placements", mission.enemy_placements.duplicate())
	undo_redo.add_do_method(self, "_save_mission", mission)
	undo_redo.add_undo_method(self, "_save_mission", mission)
	undo_redo.commit_action()


func _save_mission(mission: MissionData) -> void:
	mission.emit_changed()
	if mission.resource_path.begins_with("res://") and not mission.resource_path.contains("::"):
		ResourceSaver.save(mission)


func _find_unit_data(dir_path: String) -> Array[UnitData]:
	var found: Array[UnitData] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return found
	for sub in dir.get_directories():
		found.append_array(_find_unit_data(dir_path.path_join(sub)))
	for file in dir.get_files():
		if file.get_extension() in ["tres", "res"]:
			var res := load(dir_path.path_join(file))
			if res is UnitData:
				found.append(res)
	return found
