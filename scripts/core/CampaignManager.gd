extends Node

# Persistent roster across battles. Held in memory for the run.
# Roster is populated externally (character creation, save load, etc.).

var roster: Array[CharacterData] = []

# Mission to be loaded by the next BattleMap. Set by MissionSelect before
# changing scene; consumed by BattleMap._ready.
var next_mission: MissionData = null


func _ready() -> void:
	var sigarus: CharacterData = preload("res://resources/characters/sigarus.tres")
	roster.append(sigarus)


func get_deployable() -> Array[CharacterData]:
	return roster.duplicate()


func get_main_character() -> CharacterData:
	for c in roster:
		if c.is_main_character:
			return c
	return null
