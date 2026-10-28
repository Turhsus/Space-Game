extends Resource
class_name UnitData

# Authoring data for a non-character unit (ALLY/NEUTRAL/ENEMY). Parallel to
# CharacterData but without portrait / unique ability / is_main_character /
# class — generic units have no persistent identity across battles, and their
# derived stats come straight from base_stats.

@export var display_name: String = ""
@export var base_stats: UnitStats
# Which base stat the unit uses as the damage source in get_attack().
# Int values match UnitStats.Stat (STRENGTH=0, MANA=1, AURA=2, AGILITY=3, VITALITY=4).
@export_enum("Strength", "Mana", "Aura", "Agility", "Vitality") var focus: int = 0
@export var level: int = 1


func get_max_hp() -> int:
	var base: int = base_stats.vitality if base_stats else 0
	return base * level


func get_move() -> int:
	var base: int = base_stats.agility if base_stats else 0
	return ceili(base / 2.0)


func get_defense() -> int:
	return base_stats.aura if base_stats else 0


func get_attack() -> int:
	return base_stats.get_stat(focus) if base_stats else 0


func get_vision() -> int:
	var base: int = base_stats.aura if base_stats else 0
	@warning_ignore("integer_division")
	return base / 2


func get_agility() -> int:
	return base_stats.agility if base_stats else 0
