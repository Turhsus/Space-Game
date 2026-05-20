extends Resource
class_name CharacterData

# A specific named character in the player's roster.
# Wraps a UnitStats (the class template) with per-character identity.

@export var display_name: String = "Soldier"
@export var portrait: Texture2D
@export var class_stats: UnitStats
@export var character_class: CharacterClass
@export var unique_ability: UniqueAbility
@export var is_main_character: bool = false
