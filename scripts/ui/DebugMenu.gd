extends Control
class_name DebugMenu

# Developer level-jump screen, reachable from MainMenu in debug builds only.
#
# Picks any mission found under resources/missions/, any subset of the known
# cast (including permanently dead characters, who are revived on launch),
# and the day/location the campaign should think it is at — then drops straight
# into BattleMap, bypassing WorldMap's travel and lock gating entirely.
#
# The widgets are built in code so this screen needs no .tscn authoring beyond
# a root node with a WorldGraph assigned.

const MISSIONS_DIR := "res://resources/missions"
const BATTLE_SCENE := "res://scenes/battle/BattleMap.tscn"
const WORLD_MAP_SCENE := "res://scenes/campaign/WorldMap.tscn"
const MAIN_MENU_SCENE := "res://scenes/ui/MainMenu.tscn"

# Used to populate the location picker and to seed CampaignState. Assign the
# same WorldGraph that WorldMap.tscn uses.
@export var graph: WorldGraph = null

var _mission_picker: OptionButton
var _location_picker: OptionButton
var _day_spin: SpinBox
var _warning_label: Label
var _squad_list: VBoxContainer
# OptionButton item index -> value.
var _missions: Dictionary = {}
var _locations: Dictionary = {}
# Parallel arrays: one checkbox per entry in _cast.
var _cast_checks: Array[CheckBox] = []
var _cast: Array[CharacterData] = []


func _ready() -> void:
	# Belt and braces: the MainMenu button that gets here is hidden in release
	# builds, so reaching this scene there means something went wrong.
	if not DebugMode.enabled:
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)
		return
	_build()
	_populate_missions()
	_populate_locations()
	_populate_cast()


# ── Construction ──────────────────────────────────────────────────────────────

func _build() -> void:
	var background := ColorRect.new()
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.color = Color(0.06, 0.06, 0.09)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 48)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var title := Label.new()
	title.text = "Debug — Jump to Mission"
	title.add_theme_font_size_override("font_size", 40)
	root.add_child(title)

	_warning_label = Label.new()
	_warning_label.add_theme_font_size_override("font_size", 16)
	_warning_label.modulate = Color(1.0, 0.7, 0.4)
	_warning_label.visible = false
	root.add_child(_warning_label)

	_mission_picker = OptionButton.new()
	root.add_child(_labeled("Mission", _mission_picker))

	_location_picker = OptionButton.new()
	root.add_child(_labeled("Squad at", _location_picker))

	_day_spin = SpinBox.new()
	_day_spin.min_value = 1
	_day_spin.max_value = 9999
	_day_spin.value = 1
	root.add_child(_labeled("Day", _day_spin))

	root.add_child(HSeparator.new())
	var squad_label := Label.new()
	squad_label.text = "Squad (dead characters are revived on launch)"
	squad_label.add_theme_font_size_override("font_size", 18)
	root.add_child(squad_label)

	var squad_scroll := ScrollContainer.new()
	squad_scroll.custom_minimum_size = Vector2(0, 200)
	root.add_child(squad_scroll)
	_squad_list = VBoxContainer.new()
	_squad_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	squad_scroll.add_child(_squad_list)

	root.add_child(HSeparator.new())
	var cheats_label := Label.new()
	cheats_label.text = "Cheats (also toggleable in-game with F1)"
	cheats_label.add_theme_font_size_override("font_size", 18)
	root.add_child(cheats_label)
	root.add_child(_toggle("Skip enemy turns", &"skip_enemy_turns"))
	root.add_child(_toggle("Reveal fog of war", &"reveal_fog"))
	root.add_child(_toggle("Unlock all class skills", &"unlock_all_skills"))
	root.add_child(_toggle("No wounds / permadeath", &"suppress_wound_resolution"))
	root.add_child(_toggle("Ignore travel reachability", &"ignore_reachability"))
	root.add_child(_toggle("Ignore node locks", &"ignore_node_locks"))

	root.add_child(HSeparator.new())
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	root.add_child(buttons)
	buttons.add_child(_action_button("Launch Battle", _on_launch_pressed))
	buttons.add_child(_action_button("Open World Map", _on_world_map_pressed))
	buttons.add_child(_action_button("Back", _on_back_pressed))


# ── Population ────────────────────────────────────────────────────────────────

func _populate_missions() -> void:
	_mission_picker.clear()
	_missions.clear()
	var i: int = 0
	for path in _find_mission_paths(MISSIONS_DIR):
		var resource: Resource = load(path)
		if not (resource is MissionData):
			continue
		var mission: MissionData = resource as MissionData
		var label: String = mission.display_name
		if label.is_empty():
			label = path.get_file()
		_mission_picker.add_item("%s   (%s)" % [label, path.get_file()])
		_missions[i] = mission
		i += 1
	if i == 0:
		_mission_picker.add_item("— no MissionData found —")
		_mission_picker.disabled = true
		_warn("No MissionData resources under %s." % MISSIONS_DIR)


# Recursive scan. Exported debug builds may store resources as .res and add a
# .remap suffix, so both are accepted and the suffix is stripped before load.
func _find_mission_paths(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return found
	dir.list_dir_begin()
	var entry: String = dir.get_next()
	while entry != "":
		if entry.begins_with("."):
			entry = dir.get_next()
			continue
		var full_path: String = dir_path.path_join(entry)
		if dir.current_is_dir():
			found.append_array(_find_mission_paths(full_path))
		else:
			if full_path.ends_with(".remap"):
				full_path = full_path.trim_suffix(".remap")
			if full_path.ends_with(".tres") or full_path.ends_with(".res"):
				if not found.has(full_path):
					found.append(full_path)
		entry = dir.get_next()
	found.sort()
	return found


func _populate_locations() -> void:
	_location_picker.clear()
	_locations.clear()
	if graph == null:
		_location_picker.add_item("— no WorldGraph assigned —")
		_location_picker.disabled = true
		_warn("DebugMenu.graph is not assigned; squad location will be left as-is.")
		return
	var i: int = 0
	for node in graph.nodes:
		if node == null:
			continue
		var suffix: String = "  (HQ)" if node.is_hq else ""
		_location_picker.add_item("%s%s" % [node.display_name, suffix])
		_locations[i] = node.id
		if node.is_hq:
			_location_picker.select(i)
		i += 1
	if i == 0:
		_location_picker.add_item("— graph has no nodes —")
		_location_picker.disabled = true


# The full known cast: active roster first, then anyone who has permanently
# died (checking one of those revives them on launch).
func _populate_cast() -> void:
	for child in _squad_list.get_children():
		child.queue_free()
	_cast_checks.clear()
	_cast.clear()
	for character in CampaignManager.roster:
		_add_cast_row(_squad_list, character, _status_suffix(character))
	for character in CampaignManager.departed.keys():
		_add_cast_row(_squad_list, character, " — DEAD")


func _add_cast_row(list: VBoxContainer, character: CharacterData, suffix: String) -> void:
	var check := CheckBox.new()
	check.text = "%s%s" % [character.display_name, suffix]
	check.button_pressed = true
	check.add_theme_font_size_override("font_size", 18)
	list.add_child(check)
	_cast_checks.append(check)
	_cast.append(character)


func _status_suffix(character: CharacterData) -> String:
	var status: CharacterStatus = CampaignManager.get_status(character)
	if status == null:
		return ""
	if status.wound_state == CharacterStatus.WoundState.WOUNDED:
		return " — Wounded (%d days)" % status.days_to_recover
	return ""


# ── Actions ───────────────────────────────────────────────────────────────────

func _on_launch_pressed() -> void:
	var mission: MissionData = _missions.get(_mission_picker.selected)
	if mission == null:
		_warn("Pick a mission first.")
		return
	var picked: Array[CharacterData] = _picked_characters()
	if picked.is_empty():
		_warn("Pick at least one character.")
		return
	_apply_campaign_state()
	var assignment := SquadAssignment.new()
	assignment.characters = picked
	assignment.destination_node_id = _picked_location()
	CampaignManager.next_mission = mission
	CampaignManager.next_assignment = assignment
	get_tree().change_scene_to_file(BATTLE_SCENE)


func _on_world_map_pressed() -> void:
	_apply_campaign_state()
	get_tree().change_scene_to_file(WORLD_MAP_SCENE)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


# Revives any dead pick (its CharacterStatus was erased on death) so the
# returned characters are all deployable roster members.
func _picked_characters() -> Array[CharacterData]:
	var picked: Array[CharacterData] = []
	for i in _cast_checks.size():
		if not _cast_checks[i].button_pressed:
			continue
		var character: CharacterData = _cast[i]
		if CampaignManager.departed.has(character):
			DebugMode.revive(character)
		picked.append(character)
	return picked


# Seeds CampaignState (creating it if this is a fresh run) with the chosen day
# and location, so the battle's end-of-mission bookkeeping has somewhere to
# write back to.
func _apply_campaign_state() -> void:
	if graph != null:
		CampaignManager.ensure_state_initialized(graph)
	if CampaignManager.state == null:
		CampaignManager.state = CampaignState.new()
	CampaignManager.state.day = int(_day_spin.value)
	var location: StringName = _picked_location()
	if location != &"":
		CampaignManager.state.squad_location = location


func _picked_location() -> StringName:
	return _locations.get(_location_picker.selected, &"")


func _warn(message: String) -> void:
	_warning_label.text = message
	_warning_label.visible = true
	push_warning("DebugMenu: %s" % message)


# ── Widget helpers ────────────────────────────────────────────────────────────

func _labeled(text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(140, 0)
	label.add_theme_font_size_override("font_size", 18)
	row.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	return row


func _toggle(text: String, property: StringName) -> CheckBox:
	var check := CheckBox.new()
	check.text = text
	check.button_pressed = bool(DebugMode.get(property))
	check.toggled.connect(_on_toggle_pressed.bind(property))
	return check


func _on_toggle_pressed(pressed: bool, property: StringName) -> void:
	DebugMode.set_toggle(property, pressed)


func _action_button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 22)
	button.custom_minimum_size = Vector2(220, 50)
	button.pressed.connect(on_pressed)
	return button
