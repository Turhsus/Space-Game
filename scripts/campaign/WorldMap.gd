extends Control
class_name WorldMap

# Post-MainMenu screen. Renders the world graph as a set of clickable markers;
# picking a node opens NodeMissionPopup with that node's MissionPool. Picking
# a mission launches it via CampaignManager.next_mission (routed through
# VignetteScreen if the mission has a pre_battle_vignette).

const BATTLE_SCENE := "res://scenes/battle/BattleMap.tscn"
const MAIN_MENU_SCENE := "res://scenes/ui/MainMenu.tscn"
const VIGNETTE_SCENE := "res://scenes/ui/VignetteScreen.tscn"

@export var graph: WorldGraph = null

@onready var markers_root: Control = $Markers
@onready var mission_popup: NodeMissionPopup = $NodeMissionPopup


func _ready() -> void:
	for marker in markers_root.get_children():
		if marker is WorldNodeMarker:
			_configure_marker(marker)
	mission_popup.mission_picked.connect(_on_mission_picked)
	mission_popup.cancelled.connect(_on_popup_cancelled)


func _configure_marker(marker: WorldNodeMarker) -> void:
	marker.node_pressed.connect(_on_node_pressed)
	if graph == null:
		return
	var world_node: WorldNode = graph.get_node(marker.node_id)
	if world_node == null:
		marker.disabled = true
		return
	marker.text = world_node.display_name
	if world_node.missions == null or world_node.missions.missions.is_empty():
		marker.disabled = true


func _on_node_pressed(node_id: StringName) -> void:
	if graph == null:
		return
	var world_node: WorldNode = graph.get_node(node_id)
	if world_node == null or world_node.missions == null \
			or world_node.missions.missions.is_empty():
		return
	mission_popup.show_for_node(world_node)


func _on_mission_picked(mission: MissionData) -> void:
	mission_popup.hide()
	CampaignManager.next_mission = mission
	if mission.pre_battle_vignette != null:
		CampaignManager.pending_vignette = mission.pre_battle_vignette
		CampaignManager.next_scene_after_vignette = BATTLE_SCENE
		get_tree().change_scene_to_file(VIGNETTE_SCENE)
	else:
		get_tree().change_scene_to_file(BATTLE_SCENE)


func _on_popup_cancelled() -> void:
	mission_popup.hide()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
