extends Node

# Persistent roster across battles. Held in memory for the run.
# Roster is populated externally (character creation, save load, etc.).

const DEFAULT_WOUND_RECOVERY_DAYS: int = 3

var roster: Array[CharacterData] = []
# CharacterData -> CharacterStatus. Kept in sync with roster.
var statuses: Dictionary = {}

# Long-lived campaign runtime (day counter, where the squad is). Lazily
# initialized by WorldMap via ensure_state_initialized() so we don't couple
# this autoload to a specific WorldGraph asset.
var state: CampaignState = null

# Active deployment for the next battle. Set by SquadAssignmentScreen via
# launch_mission(); consumed by BattleMap._deploy_roster.
var next_assignment: SquadAssignment = null

# Mission to be loaded by the next BattleMap. Set by WorldMap before
# changing scene; consumed by BattleMap._ready.
var next_mission: MissionData = null

# Vignette routing. Set the vignette to play and the scene to go to when it
# finishes, then change scene to VignetteScreen. VignetteScreen clears both.
var pending_vignette: VignetteData = null
var next_scene_after_vignette: String = ""


func _ready() -> void:
	var sigarus: CharacterData = preload("res://resources/characters/sigarus.tres")
	roster.append(sigarus)
	statuses[sigarus] = CharacterStatus.new()


func get_deployable() -> Array[CharacterData]:
	return roster.duplicate()


func get_main_character() -> CharacterData:
	for c in roster:
		if c.is_main_character:
			return c
	return null


func get_status(character: CharacterData) -> CharacterStatus:
	return statuses.get(character)


func mark_wounded(character: CharacterData, recovery_days: int = DEFAULT_WOUND_RECOVERY_DAYS) -> void:
	var status: CharacterStatus = get_status(character)
	if status == null:
		return
	if status.wound_state == CharacterStatus.WoundState.DEAD:
		return
	status.wound_state = CharacterStatus.WoundState.WOUNDED
	status.days_to_recover = recovery_days


func advance_day() -> void:
	if state != null:
		state.day += 1
	for character in roster:
		var status: CharacterStatus = statuses.get(character)
		if status == null:
			continue
		if status.wound_state != CharacterStatus.WoundState.WOUNDED:
			continue
		status.days_to_recover -= 1
		if status.days_to_recover <= 0:
			status.days_to_recover = 0
			status.wound_state = CharacterStatus.WoundState.HEALTHY


# Called by WorldMap on _ready. The first call seeds the squad at the HQ
# node defined in the graph; subsequent calls are no-ops.
func ensure_state_initialized(graph: WorldGraph) -> void:
	if state != null:
		return
	state = CampaignState.new()
	for node in graph.nodes:
		if node != null and node.is_hq:
			state.squad_location = node.id
			return


# Stage a mission to launch. Consumes the travel days (each day advances
# wound recovery) and moves the squad to the destination.
func launch_mission(mission: MissionData, assignment: SquadAssignment, travel_days: int) -> void:
	next_mission = mission
	next_assignment = assignment
	for _i in travel_days:
		advance_day()
	if state != null and assignment != null and assignment.destination_node_id != &"":
		state.squad_location = assignment.destination_node_id
