extends Resource
class_name UnitData

# Authoring data for a non-character unit (ALLY/NEUTRAL/ENEMY). Parallel to
# CharacterData but without portrait / unique ability / is_main_character —
# generic units have no persistent identity across battles.

@export var display_name: String = ""
@export var base_stats: UnitStats
@export var unit_class: UnitClass
@export var level: int = 1


func get_max_hp() -> int:
	var base: int = base_stats.vitality if base_stats else 0
	var boost: int = unit_class.hp_boost if unit_class else 0
	return (base + boost) * level


func get_move() -> int:
	var base: int = base_stats.agility if base_stats else 0
	var boost: int = unit_class.mv_boost if unit_class else 0
	return ceili((base + boost) / 2.0)


func get_defense() -> int:
	var base: int = base_stats.aura if base_stats else 0
	var boost: int = unit_class.def_boost if unit_class else 0
	return base + boost


func get_attack() -> int:
	# Fallback focus = 0 (Strength) when no class is assigned.
	var focus: int = unit_class.focus if unit_class else 0
	var base: int = base_stats.get_stat(focus) if base_stats else 0
	var boost: int = unit_class.atk_boost if unit_class else 0
	return base + boost


func get_vision() -> int:
	var base: int = base_stats.aura if base_stats else 0
	var boost: int = unit_class.vs_boost if unit_class else 0
	@warning_ignore("integer_division")
	return (base + boost) / 2


func get_agility() -> int:
	return base_stats.agility if base_stats else 0
