extends Resource
class_name MissionSequence

# Linear campaign: missions are played in array order. MissionSelect reads
# CampaignManager.sequence_index to pick the current entry. Authored as a .tres
# under resources/missions/.

@export var missions: Array[MissionData] = []
