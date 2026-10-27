extends Resource
class_name UnitStats

# Identifies one of the five base stats. Used by CharacterClass/UnitClass
# `focus` to pick which base stat drives a class's damage calculation.
enum Stat { STRENGTH, MANA, AURA, AGILITY, VITALITY }

@export_group("Base Stats")
@export var strength: int = 0
@export var mana: int = 0
@export var aura: int = 0
@export var agility: int = 0
@export var vitality: int = 0


func get_stat(stat: Stat) -> int:
	match stat:
		Stat.STRENGTH: return strength
		Stat.MANA: return mana
		Stat.AURA: return aura
		Stat.AGILITY: return agility
		Stat.VITALITY: return vitality
	return 0

@export_group("Combat")
# Action points refilled at the start of every round. Moving, attacking,
# talking, and skills all spend from this pool; unspent AP is lost.
@export var max_action_points: int = 3

@export_group("Visuals")
@export var texture: Texture2D

@export_group("Audio")
@export var death_sound: AudioStream
@export var arrival_sound: AudioStream

@export_group("AI")
@export var ai_behavior: AIBehavior
