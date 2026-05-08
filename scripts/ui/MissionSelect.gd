extends Control
class_name MissionSelect

# Lists missions and launches the selected one. The chosen MissionData is
# handed to BattleMap via CampaignManager.next_mission before scene change.

const BATTLE_SCENE := "res://scenes/battle/BattleMap.tscn"
const MAIN_MENU_SCENE := "res://scenes/ui/MainMenu.tscn"
const VIGNETTE_SCENE := "res://scenes/ui/VignetteScreen.tscn"

@export var missions: Array[MissionData] = []

@onready var mission_list: VBoxContainer = $MissionList


func _ready() -> void:
	for mission in missions:
		if mission == null:
			continue
		var btn: Button = Button.new()
		btn.text = mission.display_name if mission.display_name != "" else "Unnamed Mission"
		btn.pressed.connect(_on_mission_pressed.bind(mission))
		mission_list.add_child(btn)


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
