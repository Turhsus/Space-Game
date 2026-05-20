extends Control
class_name WorldMap

# Post-MainMenu screen. Renders the world graph as a set of clickable markers;
# picking a node launches that node's mission via CampaignManager.next_mission
# (routed through VignetteScreen if the mission has a pre_battle_vignette).

const BATTLE_SCENE := "res://scenes/battle/BattleMap.tscn"
const MAIN_MENU_SCENE := "res://scenes/ui/MainMenu.tscn"
const VIGNETTE_SCENE := "res://scenes/ui/VignetteScreen.tscn"

@export var graph: WorldGraph = null

@onready var markers_root: Control = $Markers


func _ready() -> void:
	for marker in markers_root.get_children():
		if marker is WorldNodeMarker:
			_configure_marker(marker)


func _configure_marker(marker: WorldNodeMarker) -> void:
	marker.node_pressed.connect(_on_node_pressed)
	if graph == null:
		return
	var world_node: WorldNode = graph.get_node(marker.node_id)
	if world_node == null:
		marker.disabled = true
		return
	marker.text = world_node.display_name
	if world_node.mission == null:
		marker.disabled = true


func _on_node_pressed(node_id: StringName) -> void:
	if graph == null:
		return
	var world_node: WorldNode = graph.get_node(node_id)
	if world_node == null or world_node.mission == null:
		return
	var mission: MissionData = world_node.mission
	CampaignManager.next_mission = mission
	if mission.pre_battle_vignette != null:
		CampaignManager.pending_vignette = mission.pre_battle_vignette
		CampaignManager.next_scene_after_vignette = BATTLE_SCENE
		get_tree().change_scene_to_file(VIGNETTE_SCENE)
	else:
		get_tree().change_scene_to_file(BATTLE_SCENE)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
