extends Resource
class_name SquadAssignment

# An in-flight squad deployment: which roster characters are going where.
# Created by SquadAssignmentScreen and consumed by BattleMap for roster
# deployment. CampaignManager holds the active assignment in next_assignment.

@export var characters: Array[CharacterData] = []
@export var destination_node_id: StringName = &""
