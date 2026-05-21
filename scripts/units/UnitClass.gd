extends Resource
class_name UnitClass

# Class for non-character units (ALLY/NEUTRAL/ENEMY). Drives derived-stat
# boosts and (TBD) a skill tree that grants attacks. Intentionally simpler
# than CharacterClass — no unique-ability slot.

@export var display_name: String = ""
@export var hp_boost: int = 0
@export var mv_boost: int = 0
@export var def_boost: int = 0
@export var atk_boost: int = 0
@export var vs_boost: int = 0
