extends Resource
class_name CharacterClass

@export var display_name: String = ""
# Which base stat the class uses as the damage source in get_attack().
# Int values match UnitStats.Stat (STRENGTH=0, MANA=1, AURA=2, AGILITY=3, VITALITY=4).
@export_enum("Strength", "Mana", "Aura", "Agility", "Vitality") var focus: int = 0
@export var hp_boost: int = 0
@export var mv_boost: int = 0
@export var def_boost: int = 0
@export var atk_boost: int = 0
@export var vs_boost: int = 0
# Ordered linear skill tree. Index 0 is unlocked by default; later skills are
# unlocked by spending skill points (CampaignManager.spend_skill_point).
@export var skill_tree: Array[Skill] = []
