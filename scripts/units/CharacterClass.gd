extends Resource
class_name CharacterClass

@export var display_name: String = ""
@export var hp_boost: int = 0
@export var mv_boost: int = 0
@export var def_boost: int = 0
@export var atk_boost: int = 0
@export var vs_boost: int = 0
# Ordered linear skill tree. Index 0 is unlocked by default; later skills are
# unlocked by spending skill points (CampaignManager.spend_skill_point).
@export var skill_tree: Array[Skill] = []
