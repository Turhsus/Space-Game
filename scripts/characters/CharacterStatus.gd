extends Resource
class_name CharacterStatus

# Persistent runtime state for a roster character across battles.
# Created and held by CampaignManager, keyed by CharacterData.

enum WoundState { HEALTHY, WOUNDED, DEAD }

@export var wound_state: WoundState = WoundState.HEALTHY
@export var days_to_recover: int = 0
