extends PanelContainer
class_name CharacterRosterScreen

# Modal popup opened from WorldMap. Lists the active roster on the left; the
# right pane shows the selected character's level, skill points, and class
# skill tree with an Unlock button on the next eligible slot.

signal closed

@onready var _roster_list: VBoxContainer = $Margin/VBoxRoot/HBox/RosterPanel/ScrollContainer/RosterList
@onready var _empty_label: Label = $Margin/VBoxRoot/HBox/RosterPanel/EmptyLabel
@onready var _detail_name: Label = $Margin/VBoxRoot/HBox/DetailPanel/VBox/CharacterName
@onready var _detail_class: Label = $Margin/VBoxRoot/HBox/DetailPanel/VBox/ClassLabel
@onready var _detail_level: Label = $Margin/VBoxRoot/HBox/DetailPanel/VBox/LevelLabel
@onready var _detail_points: Label = $Margin/VBoxRoot/HBox/DetailPanel/VBox/PointsLabel
@onready var _skill_list: VBoxContainer = $Margin/VBoxRoot/HBox/DetailPanel/VBox/SkillList
@onready var _no_selection_label: Label = $Margin/VBoxRoot/HBox/DetailPanel/NoSelectionLabel
@onready var _close_button: Button = $Margin/VBoxRoot/CloseButton

var _selected: CharacterData = null


func _ready() -> void:
	_close_button.pressed.connect(func() -> void: closed.emit())
	_refresh_roster()
	_refresh_detail()


func _refresh_roster() -> void:
	for child in _roster_list.get_children():
		child.queue_free()
	var roster: Array[CharacterData] = CampaignManager.roster
	_empty_label.visible = roster.is_empty()
	for character in roster:
		var button := Button.new()
		var status: CharacterStatus = CampaignManager.get_status(character)
		var level: int = status.level if status != null else character.level
		button.text = "%s  (Lv %d)" % [character.display_name, level]
		button.add_theme_font_size_override("font_size", 18)
		button.pressed.connect(_on_character_picked.bind(character))
		_roster_list.add_child(button)


func _on_character_picked(character: CharacterData) -> void:
	_selected = character
	_refresh_detail()


func _refresh_detail() -> void:
	var has_selection: bool = _selected != null
	_no_selection_label.visible = not has_selection
	_detail_name.visible = has_selection
	_detail_class.visible = has_selection
	_detail_level.visible = has_selection
	_detail_points.visible = has_selection
	_skill_list.visible = has_selection
	if not has_selection:
		return
	var status: CharacterStatus = CampaignManager.get_status(_selected)
	var level: int = status.level if status != null else _selected.level
	var points: int = status.skill_points if status != null else 0
	var unlocked: int = status.unlocked_skill_count if status != null else 1
	_detail_name.text = _selected.display_name
	var class_name_str: String = "—"
	if _selected.character_class != null:
		class_name_str = _selected.character_class.display_name
	_detail_class.text = "Class: %s" % class_name_str
	_detail_level.text = "Level: %d" % level
	_detail_points.text = "Skill Points: %d" % points
	_rebuild_skill_list(unlocked, points)


func _rebuild_skill_list(unlocked_count: int, available_points: int) -> void:
	for child in _skill_list.get_children():
		child.queue_free()
	if _selected.character_class == null:
		return
	var tree: Array[Skill] = _selected.character_class.skill_tree
	for i in tree.size():
		var skill: Skill = tree[i]
		if skill == null:
			continue
		_skill_list.add_child(_build_skill_row(skill, i, unlocked_count, available_points))


func _build_skill_row(skill: Skill, index: int, unlocked_count: int, available_points: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var label := Label.new()
	var is_unlocked: bool = index < unlocked_count
	var icon: String = "[UNLOCKED]" if is_unlocked else "[LOCKED]"
	label.text = "%s  %s — %s" % [icon, skill.display_name, skill.description]
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	row.add_child(label)

	# Unlock button only appears on the single "next" row when the character
	# has a point to spend. Earlier rows are already unlocked; later rows are
	# gated behind the next one.
	if not is_unlocked and index == unlocked_count and available_points > 0:
		var button := Button.new()
		button.text = "Unlock (1 SP)"
		button.pressed.connect(_on_unlock_pressed)
		row.add_child(button)
	return row


func _on_unlock_pressed() -> void:
	if _selected == null:
		return
	if CampaignManager.spend_skill_point(_selected):
		_refresh_detail()
		_refresh_roster()
