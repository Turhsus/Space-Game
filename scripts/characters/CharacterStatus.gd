extends Resource
class_name CharacterStatus

# Persistent runtime state for a roster character across battles.
# Created and held by CampaignManager, keyed by CharacterData.

enum WoundState { HEALTHY, WOUNDED, DEAD }

@export var wound_state: WoundState = WoundState.HEALTHY
@export var days_to_recover: int = 0
# Runtime current level. Initialized from CharacterData.level on recruit.
@export var level: int = 1
# Unspent skill points; gained on level-up, spent in CharacterRosterScreen.
@export var skill_points: int = 0
# Number of class-tree skills unlocked. Always >= 1 (first skill is free).
@export var unlocked_skill_count: int = 1
