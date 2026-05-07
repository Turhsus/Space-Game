extends Control
class_name MissionSelect

# Lists missions and launches the selected one. The chosen MissionData is
# handed to BattleMap via CampaignManager.next_mission before scene change.

const BATTLE_SCENE := "res://scenes/battle/BattleMap.tscn"
const MAIN_MENU_SCENE := "res://scenes/ui/MainMenu.tscn"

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
	get_tree().change_scene_to_file(BATTLE_SCENE)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
