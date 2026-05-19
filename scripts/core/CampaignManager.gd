extends Node

# Persistent roster across battles. Held in memory for the run.
# Roster is populated externally (character creation, save load, etc.).

const DEFAULT_WOUND_RECOVERY_DAYS: int = 3

var roster: Array[CharacterData] = []
# CharacterData -> CharacterStatus. Kept in sync with roster.
var statuses: Dictionary = {}

# Mission to be loaded by the next BattleMap. Set by MissionSelect before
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
