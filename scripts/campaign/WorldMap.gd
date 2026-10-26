extends Control
class_name WorldMap

# Post-MainMenu screen. Renders the world graph as a set of clickable markers;
# picking a node opens NodeMissionPopup with that node's MissionPool, and
# picking a mission opens SquadAssignmentScreen. On deploy, CampaignManager
# consumes travel days, moves the squad, and we route to the battle (via
# VignetteScreen if the mission has a pre_battle_vignette).

const BATTLE_SCENE := "res://scenes/battle/BattleMap.tscn"
const MAIN_MENU_SCENE := "res://scenes/ui/MainMenu.tscn"
const VIGNETTE_SCENE := "res://scenes/ui/VignetteScreen.tscn"

@export var graph: WorldGraph = null

@onready var markers_root: Control = $Markers
@onready var mission_popup: NodeMissionPopup = $NodeMissionPopup
@onready var squad_assignment: SquadAssignmentScreen = $SquadAssignment
@onready var status_label: Label = $StatusLabel
@onready var roster_button: Button = $RosterButton

@export var roster_screen_scene: PackedScene

var _pending_destination_node_id: StringName = &""
var _roster_screen: CharacterRosterScreen = null


func _ready() -> void:
	if graph != null:
		CampaignManager.ensure_state_initialized(graph)
	for marker in markers_root.get_children():
		if marker is WorldNodeMarker:
			_configure_marker(marker)
	mission_popup.mission_picked.connect(_on_mission_picked)
	mission_popup.cancelled.connect(_on_popup_cancelled)
	squad_assignment.launched.connect(_on_squad_launched)
	squad_assignment.cancelled.connect(_on_squad_cancelled)
	roster_button.pressed.connect(_on_roster_pressed)
	_refresh_status_label()
	DebugOverlay.attach_world_map(self)


func _on_roster_pressed() -> void:
	if _roster_screen != null and is_instance_valid(_roster_screen):
		return
	if roster_screen_scene == null:
		push_warning("WorldMap.roster_screen_scene is not assigned.")
		return
	_roster_screen = roster_screen_scene.instantiate() as CharacterRosterScreen
	add_child(_roster_screen)
	_roster_screen.closed.connect(_on_roster_closed)


func _on_roster_closed() -> void:
	if _roster_screen != null and is_instance_valid(_roster_screen):
		_roster_screen.queue_free()
	_roster_screen = null


func _configure_marker(marker: WorldNodeMarker) -> void:
	marker.node_pressed.connect(_on_node_pressed)
	_refresh_marker(marker)


# Label + enabled state for one marker. Split out from _configure_marker so it
# can be re-run (by debug_refresh) without reconnecting the pressed signal.
func _refresh_marker(marker: WorldNodeMarker) -> void:
	marker.disabled = false
	if graph == null:
		return
	var world_node: WorldNode = graph.get_node(marker.node_id)
	if world_node == null:
		marker.disabled = true
		return
	marker.text = world_node.display_name
	if world_node.missions == null or world_node.missions.missions.is_empty():
		marker.disabled = true
		return
	if _is_locked(world_node.id):
		marker.disabled = true
		marker.text = "%s (LOCKED)" % world_node.display_name
		return
	if not _is_reachable(world_node.id):
		marker.disabled = true


func _on_node_pressed(node_id: StringName) -> void:
	if graph == null:
		return
	var world_node: WorldNode = graph.get_node(node_id)
	if world_node == null or world_node.missions == null \
			or world_node.missions.missions.is_empty():
		return
	if _is_locked(node_id):
		return
	if not _is_reachable(node_id):
		return
	_pending_destination_node_id = node_id
	mission_popup.show_for_node(world_node)


# A destination is reachable if it's the squad's current node (mission at home)
# or directly connected to it by an edge. Multi-hop travel is not modeled — the
# player must move one edge at a time so intermediate nodes can't be skipped.
func _is_reachable(destination_id: StringName) -> bool:
	if DebugMode.is_ignoring_reachability():
		return true
	if CampaignManager.state == null:
		return true
	var origin_id: StringName = CampaignManager.state.squad_location
	if origin_id == &"" or origin_id == destination_id:
		return true
	return graph != null and graph.get_edge(origin_id, destination_id) != null


# A node is locked if a LOW-danger mission there was failed. The debug toggle
# makes every node read as unlocked without clearing the recorded locks.
func _is_locked(node_id: StringName) -> bool:
	if DebugMode.is_ignoring_node_locks():
		return false
	return CampaignManager.state != null and CampaignManager.state.is_node_locked(node_id)


func _on_mission_picked(mission: MissionData) -> void:
	mission_popup.hide()
	var travel_days: int = _travel_days_to(_pending_destination_node_id)
	squad_assignment.show_for(mission, _pending_destination_node_id, travel_days)


func _on_popup_cancelled() -> void:
	mission_popup.hide()


func _on_squad_launched(mission: MissionData) -> void:
	if mission.pre_battle_vignette != null:
		CampaignManager.pending_vignette = mission.pre_battle_vignette
		CampaignManager.next_scene_after_vignette = BATTLE_SCENE
		get_tree().change_scene_to_file(VIGNETTE_SCENE)
	else:
		get_tree().change_scene_to_file(BATTLE_SCENE)


func _on_squad_cancelled() -> void:
	# Player backed out of the deploy screen — no state was mutated. Just
	# refresh the day label in case wounded counters changed elsewhere.
	_refresh_status_label()


func _travel_days_to(destination_id: StringName) -> int:
	if graph == null or CampaignManager.state == null:
		return 0
	var origin_id: StringName = CampaignManager.state.squad_location
	if origin_id == destination_id:
		return 0
	var edge: WorldEdge = graph.get_edge(origin_id, destination_id)
	if edge == null:
		return 0
	return edge.travel_days


func _refresh_status_label() -> void:
	if status_label == null:
		return
	var day: int = 1
	var location_name: String = "—"
	if CampaignManager.state != null:
		day = CampaignManager.state.day
		if graph != null:
			var here: WorldNode = graph.get_node(CampaignManager.state.squad_location)
			if here != null:
				location_name = here.display_name
	status_label.text = "Day %d  •  Squad at %s" % [day, location_name]


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


# Called by DebugOverlay after a cheat that changes campaign state (healing,
# reviving, unlocking nodes, setting the day) so the map reflects it at once.
func debug_refresh() -> void:
	for marker in markers_root.get_children():
		if marker is WorldNodeMarker:
			_refresh_marker(marker)
	_refresh_status_label()
