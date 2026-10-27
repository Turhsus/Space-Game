extends Control
class_name MissionSelect

# Linear-campaign hub, reached from MainMenu's Start and after every battle.
# Opens SquadAssignmentScreen for the current entry of `sequence` (indexed by
# CampaignManager.sequence_index); once every mission is won it shows a
# completion message instead. Stands in for WorldMap while the world map is
# disconnected.

const BATTLE_SCENE := "res://scenes/battle/BattleMap.tscn"
const MAIN_MENU_SCENE := "res://scenes/ui/MainMenu.tscn"
const VIGNETTE_SCENE := "res://scenes/ui/VignetteScreen.tscn"

@export var sequence: MissionSequence = null
@export var roster_screen_scene: PackedScene

@onready var squad_assignment: SquadAssignmentScreen = $SquadAssignment
@onready var status_label: Label = $StatusLabel
@onready var roster_button: Button = $RosterButton

var _roster_screen: CharacterRosterScreen = null


func _ready() -> void:
	squad_assignment.launched.connect(_on_squad_launched)
	squad_assignment.cancelled.connect(_on_back_pressed)
	roster_button.pressed.connect(_on_roster_pressed)
	_show_current_mission()


func _current_mission() -> MissionData:
	if sequence == null:
		return null
	var index: int = CampaignManager.sequence_index
	if index < 0 or index >= sequence.missions.size():
		return null
	return sequence.missions[index]


func _show_current_mission() -> void:
	var mission: MissionData = _current_mission()
	if mission == null:
		squad_assignment.hide()
		status_label.text = "Campaign complete."
		return
	status_label.text = "Mission %d of %d" % [CampaignManager.sequence_index + 1, sequence.missions.size()]
	squad_assignment.show_for(mission, &"", 0)


func _on_squad_launched(mission: MissionData) -> void:
	if mission.pre_battle_vignette != null:
		CampaignManager.pending_vignette = mission.pre_battle_vignette
		CampaignManager.next_scene_after_vignette = BATTLE_SCENE
		get_tree().change_scene_to_file(VIGNETTE_SCENE)
	else:
		get_tree().change_scene_to_file(BATTLE_SCENE)


func _on_roster_pressed() -> void:
	if _roster_screen != null and is_instance_valid(_roster_screen):
		return
	if roster_screen_scene == null:
		push_warning("MissionSelect.roster_screen_scene is not assigned.")
		return
	_roster_screen = roster_screen_scene.instantiate() as CharacterRosterScreen
	add_child(_roster_screen)
	_roster_screen.closed.connect(_on_roster_closed)


func _on_roster_closed() -> void:
	if _roster_screen != null and is_instance_valid(_roster_screen):
		_roster_screen.queue_free()
	_roster_screen = null
	# Skill unlocks don't touch the squad list, but rebuild anyway so the
	# popup always reflects current roster state.
	_show_current_mission()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
