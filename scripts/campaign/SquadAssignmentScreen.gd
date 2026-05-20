extends PanelContainer
class_name SquadAssignmentScreen

# Popup shown on WorldMap after a mission is picked. Lets the player choose
# which roster characters deploy, shows the travel-days cost, and on confirm
# hands off to CampaignManager.launch_mission. The actual scene transition
# (vignette / battle) is performed by the caller after launched is emitted.

signal launched(mission: MissionData)
signal cancelled

const BATTLE_SCENE := "res://scenes/battle/BattleMap.tscn"
const VIGNETTE_SCENE := "res://scenes/ui/VignetteScreen.tscn"

@onready var _title: Label = $Margin/VBox/Title
@onready var _travel_label: Label = $Margin/VBox/TravelLabel
@onready var _roster_list: VBoxContainer = $Margin/VBox/RosterList
@onready var _confirm_button: Button = $Margin/VBox/Buttons/ConfirmButton
@onready var _cancel_button: Button = $Margin/VBox/Buttons/CancelButton

var _mission: MissionData
var _destination_node_id: StringName
var _travel_days: int
var _character_checks: Array[CheckBox] = []
var _character_data: Array[CharacterData] = []


func _ready() -> void:
	_confirm_button.pressed.connect(_on_confirm_pressed)
	_cancel_button.pressed.connect(func() -> void: cancelled.emit())
	hide()


func show_for(mission: MissionData, destination_node_id: StringName, travel_days: int) -> void:
	_mission = mission
	_destination_node_id = destination_node_id
	_travel_days = travel_days
	_title.text = mission.display_name
	if travel_days > 0:
		_travel_label.text = "Traveling: %d day%s" % [travel_days, "" if travel_days == 1 else "s"]
	else:
		_travel_label.text = "Already on site."
	_rebuild_roster_list()
	_update_confirm_enabled()
	show()


func _rebuild_roster_list() -> void:
	for child in _roster_list.get_children():
		child.queue_free()
	_character_checks.clear()
	_character_data.clear()

	for data in CampaignManager.get_deployable():
		var check := CheckBox.new()
		check.text = _label_for(data)
		check.button_pressed = true
		check.add_theme_font_size_override("font_size", 18)
		check.toggled.connect(func(_pressed: bool) -> void: _update_confirm_enabled())
		_roster_list.add_child(check)
		_character_checks.append(check)
		_character_data.append(data)


func _label_for(data: CharacterData) -> String:
	var status: CharacterStatus = CampaignManager.get_status(data)
	if status != null and status.wound_state == CharacterStatus.WoundState.WOUNDED:
		return "%s — Wounded (%d days)" % [data.display_name, status.days_to_recover]
	return data.display_name


func _selected_characters() -> Array[CharacterData]:
	var picked: Array[CharacterData] = []
	for i in _character_checks.size():
		if _character_checks[i].button_pressed:
			picked.append(_character_data[i])
	return picked


func _update_confirm_enabled() -> void:
	_confirm_button.disabled = _selected_characters().is_empty()


func _on_confirm_pressed() -> void:
	var picked: Array[CharacterData] = _selected_characters()
	if picked.is_empty():
		return
	var assignment := SquadAssignment.new()
	assignment.characters = picked
	assignment.destination_node_id = _destination_node_id
	CampaignManager.launch_mission(_mission, assignment, _travel_days)
	hide()
	launched.emit(_mission)
