extends Node

# Persistent roster across battles. Held in memory for the run.
# Roster is populated externally (character creation, save load, etc.).

const DEFAULT_WOUND_RECOVERY_DAYS: int = 3

# Characters that exist in the roster before the player has played a battle.
# Everyone else joins via MissionData.victory_unlocks or in-battle recruiting.
const STARTING_ROSTER_PATHS: Array[String] = [
	"res://resources/characters/sigarus.tres",
]

# Reason a character left the active roster. Extend as additional departure
# paths land (e.g. DEPARTED for voluntary leavers, TRAITOR for defections).
enum DepartureReason { DEAD }

var roster: Array[CharacterData] = []
# CharacterData -> CharacterStatus. Kept in sync with roster.
var statuses: Dictionary = {}
# CharacterData -> DepartureReason. Records every character that has left the
# roster; the union of `roster` and `departed.keys()` is the full known cast.
var departed: Dictionary = {}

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

# Position in MissionSelect's linear MissionSequence. Advanced by BattleMap on
# victory; a defeat leaves it in place so the mission is retried.
var sequence_index: int = 0

# Vignette routing. Set the vignette to play and the scene to go to when it
# finishes, then change scene to VignetteScreen. VignetteScreen clears both.
var pending_vignette: VignetteData = null
var next_scene_after_vignette: String = ""


func _ready() -> void:
	_load_starting_roster()


func _load_starting_roster() -> void:
	for path in STARTING_ROSTER_PATHS:
		var data: CharacterData = load(path)
		if data != null:
			recruit_character(data)


func get_deployable() -> Array[CharacterData]:
	return roster.duplicate()


func get_main_character() -> CharacterData:
	for c in roster:
		if c.is_main_character:
			return c
	return null


func get_status(character: CharacterData) -> CharacterStatus:
	return statuses.get(character)


# Adds a recruited character to the persistent roster as HEALTHY. Called by
# BattleMap at end-of-battle for recruits who survived a victorious mission.
func recruit_character(data: CharacterData) -> void:
	if data == null or roster.has(data):
		return
	roster.append(data)
	var status := CharacterStatus.new()
	status.level = data.level
	statuses[data] = status


# Granted on victorious mission for every deployed character. One skill point
# per level; spent in CharacterRosterScreen to unlock the next class skill.
func award_level(character: CharacterData) -> void:
	var status: CharacterStatus = get_status(character)
	if status == null:
		return
	status.level += 1
	status.skill_points += 1


# Returns true if a point was actually spent (a locked skill remained in the
# tree and the character had a point to burn). Caller refreshes UI on true.
func spend_skill_point(character: CharacterData) -> bool:
	var status: CharacterStatus = get_status(character)
	if status == null or status.skill_points <= 0:
		return false
	if character.character_class == null:
		return false
	if status.unlocked_skill_count >= character.character_class.skill_tree.size():
		return false
	status.skill_points -= 1
	status.unlocked_skill_count += 1
	return true


# The character's unlocked subset of their class skill tree. Empty if no class
# is assigned. Used by BattleMap (action menu eligibility) and the roster UI.
func get_unlocked_skills(character: CharacterData) -> Array[Skill]:
	var result: Array[Skill] = []
	if character == null or character.character_class == null:
		return result
	var status: CharacterStatus = get_status(character)
	var count: int = 1
	if status != null:
		count = status.unlocked_skill_count
	var tree: Array[Skill] = character.character_class.skill_tree
	if DebugMode.is_unlocking_all_skills():
		count = tree.size()
	var limit: int = mini(count, tree.size())
	for i in limit:
		if tree[i] != null:
			result.append(tree[i])
	return result


# Apply the wound state machine for a roster character downed at battle end.
# Healthy → Wounded (with recovery counter). Wounded → Dead (removed from
# roster permanently; deploying a wounded unit is the gamble that turns into
# permadeath).
func resolve_downed(character: CharacterData, recovery_days: int = DEFAULT_WOUND_RECOVERY_DAYS) -> void:
	var status: CharacterStatus = get_status(character)
	if status == null:
		return
	match status.wound_state:
		CharacterStatus.WoundState.HEALTHY:
			status.wound_state = CharacterStatus.WoundState.WOUNDED
			status.days_to_recover = recovery_days
		CharacterStatus.WoundState.WOUNDED:
			status.wound_state = CharacterStatus.WoundState.DEAD
			status.days_to_recover = 0
			departed[character] = DepartureReason.DEAD
			roster.erase(character)
			statuses.erase(character)
		CharacterStatus.WoundState.DEAD:
			return


func lock_node(node_id: StringName) -> void:
	if state == null or node_id == &"":
		return
	if not state.is_node_locked(node_id):
		state.locked_node_ids.append(node_id)


# Wipes campaign progress. Called by GameOverScreen so a fresh Start from the
# main menu starts with a clean slate.
func reset_campaign() -> void:
	roster.clear()
	statuses.clear()
	departed.clear()
	state = null
	next_assignment = null
	next_mission = null
	sequence_index = 0
	pending_vignette = null
	next_scene_after_vignette = ""
	_load_starting_roster()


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
