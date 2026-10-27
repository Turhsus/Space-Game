extends CanvasLayer
class_name DebugOverlay

# F1 cheat panel. Built entirely in code (no .tscn) so it stays self-contained
# and can't end up instanced in a shipped scene — WorldMap and BattleMap only
# create it when DebugMode.enabled is true.
#
# Two flavours, picked by the host scene:
#   attach_world_map(world_map) — campaign-level cheats
#   attach_battle(battle)       — in-battle flow + progression cheats
#
# The panel starts hidden; F1 toggles it.

const PANEL_WIDTH: int = 380

enum Mode { WORLD_MAP, BATTLE }

var mode: Mode = Mode.WORLD_MAP
# Hosts are untyped on purpose: WorldMap and BattleMap both reference
# DebugOverlay, and naming their types here would make a class load cycle.
var world_map = null  # WorldMap
var battle = null  # BattleMap

var _panel: PanelContainer
var _rows: VBoxContainer
# OptionButton item index -> the object that item refers to.
var _departed_items: Dictionary = {}
var _unit_items: Dictionary = {}
var _departed_picker: OptionButton
var _unit_picker: OptionButton
var _hp_spin: SpinBox
var _day_spin: SpinBox


static func attach_world_map(host) -> DebugOverlay:
	if not DebugMode.enabled:
		return null
	var overlay := DebugOverlay.new()
	overlay.mode = Mode.WORLD_MAP
	overlay.world_map = host
	host.add_child(overlay)
	return overlay


static func attach_battle(host) -> DebugOverlay:
	if not DebugMode.enabled:
		return null
	var overlay := DebugOverlay.new()
	overlay.mode = Mode.BATTLE
	overlay.battle = host
	host.add_child(overlay)
	return overlay


func _ready() -> void:
	layer = 128
	_build()
	_panel.visible = false


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if (event as InputEventKey).keycode != KEY_F1:
		return
	_panel.visible = not _panel.visible
	if _panel.visible:
		refresh()
	get_viewport().set_input_as_handled()


# ── Construction ──────────────────────────────────────────────────────────────

func _build() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.position = Vector2(20, 20)
	_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	# Clicks on the panel must not fall through to the map underneath.
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)

	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 12)
	_panel.add_child(margin)

	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	margin.add_child(_rows)

	_add_title("DEBUG  (F1 to close)")
	if mode == Mode.WORLD_MAP:
		_build_world_map_rows()
	else:
		_build_battle_rows()


func _build_world_map_rows() -> void:
	_add_heading("Travel")
	_add_toggle("Ignore reachability", &"ignore_reachability", _on_world_toggle_changed)
	_add_toggle("Ignore node locks", &"ignore_node_locks", _on_world_toggle_changed)
	_add_button("Unlock all locked nodes", _on_unlock_nodes_pressed)

	_add_heading("Roster")
	_add_button("Heal all wounds", _on_heal_all_pressed)
	_add_button("+1 skill point (everyone)", _on_grant_skill_point_pressed)
	_add_toggle("Unlock all class skills", &"unlock_all_skills")
	_departed_picker = OptionButton.new()
	_rows.add_child(_make_labeled("Dead", _departed_picker))
	_add_button("Revive selected", _on_revive_pressed)

	_add_heading("Clock")
	_day_spin = SpinBox.new()
	_day_spin.min_value = 1
	_day_spin.max_value = 9999
	_day_spin.value = CampaignManager.state.day if CampaignManager.state != null else 1
	_rows.add_child(_make_labeled("Day", _day_spin))
	_add_button("Set day", _on_set_day_pressed)


func _build_battle_rows() -> void:
	_add_heading("Flow")
	_add_toggle("Skip enemy turns", &"skip_enemy_turns")
	_add_toggle("Reveal fog of war", &"reveal_fog", _on_reveal_fog_changed)
	_add_button("Instant WIN", _on_instant_win_pressed)
	_add_button("Instant LOSE", _on_instant_lose_pressed)
	_add_button("Re-activate spent player units", _on_reactivate_pressed)
	_add_button("Undo selected unit's last move", _on_undo_move_pressed)

	_add_heading("Units")
	_unit_picker = OptionButton.new()
	_rows.add_child(_make_labeled("Target", _unit_picker))
	_add_button("Force this unit's turn", _on_force_turn_pressed)
	_hp_spin = SpinBox.new()
	_hp_spin.min_value = 1
	_hp_spin.max_value = 99999
	_hp_spin.value = 1
	_rows.add_child(_make_labeled("Set HP", _hp_spin))
	_add_button("Apply HP", _on_apply_hp_pressed)
	_add_button("Heal target to full", _on_heal_target_pressed)

	_add_heading("Progression")
	_add_toggle("Unlock all class skills", &"unlock_all_skills")
	_add_toggle("No wounds / permadeath", &"suppress_wound_resolution")
	_add_button("+1 skill point (everyone)", _on_grant_skill_point_pressed)


# ── Handlers: world map ───────────────────────────────────────────────────────

func _on_world_toggle_changed(_value: bool) -> void:
	_refresh_host()


func _on_unlock_nodes_pressed() -> void:
	DebugMode.unlock_all_nodes()
	_refresh_host()


func _on_heal_all_pressed() -> void:
	DebugMode.heal_all_wounds()
	_refresh_host()


func _on_grant_skill_point_pressed() -> void:
	DebugMode.grant_skill_points(1)


func _on_revive_pressed() -> void:
	var character: CharacterData = _departed_items.get(_departed_picker.selected)
	if character == null:
		return
	DebugMode.revive(character)
	refresh()
	_refresh_host()


func _on_set_day_pressed() -> void:
	DebugMode.set_day(int(_day_spin.value))
	_refresh_host()


# ── Handlers: battle ──────────────────────────────────────────────────────────

func _on_reveal_fog_changed(_value: bool) -> void:
	if battle != null:
		battle.refresh_fog()


func _on_instant_win_pressed() -> void:
	if battle != null:
		battle.debug_end_battle(true)


func _on_instant_lose_pressed() -> void:
	if battle != null:
		battle.debug_end_battle(false)


func _on_reactivate_pressed() -> void:
	if battle != null and battle.turn_controller != null:
		battle.turn_controller.debug_reactivate_players()
	refresh()


func _on_undo_move_pressed() -> void:
	if battle != null:
		battle.debug_undo_move()


func _on_force_turn_pressed() -> void:
	var unit: Unit = _selected_unit()
	if unit != null and battle != null and battle.turn_controller != null:
		battle.turn_controller.debug_force_turn(unit)
	refresh()


func _on_apply_hp_pressed() -> void:
	var unit: Unit = _selected_unit()
	if unit != null:
		unit.debug_set_hp(int(_hp_spin.value))
	refresh()


func _on_heal_target_pressed() -> void:
	var unit: Unit = _selected_unit()
	if unit != null:
		unit.debug_set_hp(unit.get_max_hp())
	refresh()


# Read untyped first: a unit that died since the last refresh is still in
# _unit_items as a freed instance, and assigning that to a typed Unit errors.
func _selected_unit() -> Unit:
	if _unit_picker == null:
		return null
	var unit = _unit_items.get(_unit_picker.selected)
	if unit == null or not is_instance_valid(unit):
		return null
	return unit


# ── Refresh ───────────────────────────────────────────────────────────────────

# Re-reads game state into the panel's widgets. Called when the panel opens and
# after any cheat that changes what the pickers should list.
func refresh() -> void:
	if _departed_picker != null:
		_rebuild_departed_picker()
	if _unit_picker != null:
		_rebuild_unit_picker()
	if _day_spin != null and CampaignManager.state != null:
		_day_spin.value = CampaignManager.state.day


func _rebuild_departed_picker() -> void:
	_departed_picker.clear()
	_departed_items.clear()
	var i: int = 0
	for character in CampaignManager.departed.keys():
		_departed_picker.add_item("%s (dead)" % character.display_name)
		_departed_items[i] = character
		i += 1
	_departed_picker.disabled = i == 0
	if i == 0:
		_departed_picker.add_item("— nobody has died —")


func _rebuild_unit_picker() -> void:
	# Keep the current pick selected across a rebuild where possible, so
	# applying HP twice in a row doesn't silently retarget.
	var previous = _unit_items.get(_unit_picker.selected)
	_unit_picker.clear()
	_unit_items.clear()
	if battle == null:
		return
	var i: int = 0
	for unit in battle.all_units():
		if not is_instance_valid(unit) or unit.is_queued_for_deletion():
			continue
		var faction_str: String = Unit.Faction.keys()[unit.faction]
		_unit_picker.add_item("%s [%s] %d/%d" % [
			unit.name, faction_str, unit.current_hp, unit.get_max_hp()
		])
		_unit_items[i] = unit
		if unit == previous:
			_unit_picker.select(i)
		i += 1
	if i == 0:
		_unit_picker.add_item("— no units —")


# Tells the host scene to redraw anything that depends on campaign state.
func _refresh_host() -> void:
	if world_map != null:
		world_map.debug_refresh()


# ── Widget helpers ────────────────────────────────────────────────────────────

func _add_title(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 20)
	_rows.add_child(label)


func _add_heading(text: String) -> void:
	_rows.add_child(HSeparator.new())
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.modulate = Color(0.7, 0.8, 1.0)
	_rows.add_child(label)


# Checkbox bound to a DebugMode property. `on_changed` (optional) runs after
# the toggle is applied, for call sites that need to redraw something.
func _add_toggle(text: String, property: StringName, on_changed: Callable = Callable()) -> CheckBox:
	var check := CheckBox.new()
	check.text = text
	check.button_pressed = bool(DebugMode.get(property))
	check.toggled.connect(_on_toggle_pressed.bind(property, on_changed))
	_rows.add_child(check)
	return check


func _on_toggle_pressed(pressed: bool, property: StringName, on_changed: Callable) -> void:
	DebugMode.set_toggle(property, pressed)
	if on_changed.is_valid():
		on_changed.call(pressed)


func _add_button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(on_pressed)
	_rows.add_child(button)
	return button


func _make_labeled(text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(90, 0)
	row.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	return row
