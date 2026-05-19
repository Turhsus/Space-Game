extends Control
class_name MissionSelect

# Lists missions and launches the selected one. The chosen MissionData is
# handed to BattleMap via CampaignManager.next_mission before scene change.

const BATTLE_SCENE := "res://scenes/battle/BattleMap.tscn"
const MAIN_MENU_SCENE := "res://scenes/ui/MainMenu.tscn"
const VIGNETTE_SCENE := "res://scenes/ui/VignetteScreen.tscn"

@export var missions: Array[MissionData] = []

@onready var mission_list: VBoxContainer = $MissionList
@onready var roster_status: Label = $RosterStatus


func _ready() -> void:
	for mission in missions:
		if mission == null:
			continue
		var btn: Button = Button.new()
		btn.text = mission.display_name if mission.display_name != "" else "Unnamed Mission"
		btn.pressed.connect(_on_mission_pressed.bind(mission))
		mission_list.add_child(btn)
	_refresh_roster_status()


func _on_mission_pressed(mission: MissionData) -> void:
	CampaignManager.next_mission = mission
	if mission.pre_battle_vignette != null:
		CampaignManager.pending_vignette = mission.pre_battle_vignette
		CampaignManager.next_scene_after_vignette = BATTLE_SCENE
		get_tree().change_scene_to_file(VIGNETTE_SCENE)
	else:
		get_tree().change_scene_to_file(BATTLE_SCENE)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_advance_day_pressed() -> void:
	CampaignManager.advance_day()
	_refresh_roster_status()


func _refresh_roster_status() -> void:
	var text := "Roster:"
	for character in CampaignManager.roster:
		var status: CharacterStatus = CampaignManager.get_status(character)
		var state_text := "?"
		if status != null:
			match status.wound_state:
				CharacterStatus.WoundState.HEALTHY:
					state_text = "Healthy"
				CharacterStatus.WoundState.WOUNDED:
					var day_word := "day" if status.days_to_recover == 1 else "days"
					state_text = "Wounded (%d %s)" % [status.days_to_recover, day_word]
				CharacterStatus.WoundState.DEAD:
					state_text = "Dead"
		text += "\n  %s — %s" % [character.display_name, state_text]
	roster_status.text = text
