extends Resource
class_name CharacterData

@export var display_name: String = ""
@export var portrait: Texture2D
@export var base_stats: UnitStats
@export var character_class: CharacterClass
@export var unique_ability: UniqueAbility
@export var level: int = 1
@export var is_main_character: bool = false


func get_max_hp() -> int:
	var base: int = base_stats.vitality if base_stats else 0
	var boost: int = character_class.hp_boost if character_class else 0
	return (base + boost) * level


func get_move() -> int:
	var base: int = base_stats.agility if base_stats else 0
	var boost: int = character_class.mv_boost if character_class else 0
	return ceili((base + boost) / 2.0)


func get_defense() -> int:
	var base: int = base_stats.aura if base_stats else 0
	var boost: int = character_class.def_boost if character_class else 0
	return base + boost


func get_attack() -> int:
	# Fallback focus = 0 (Strength) when no class is assigned.
	var focus: int = character_class.focus if character_class else 0
	var base: int = base_stats.get_stat(focus) if base_stats else 0
	var boost: int = character_class.atk_boost if character_class else 0
	return base + boost


func get_vision() -> int:
	var base: int = base_stats.aura if base_stats else 0
	var boost: int = character_class.vs_boost if character_class else 0
	@warning_ignore("integer_division")
	return (base + boost) / 2


func get_agility() -> int:
	return base_stats.agility if base_stats else 0
