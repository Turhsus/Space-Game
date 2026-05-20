extends Resource
class_name CampaignState

# Long-lived runtime state for a campaign run. Held by CampaignManager and
# mutated through it (advance_day, set_squad_location). Future steps will add
# controlled_nodes and completed_missions here.

@export var day: int = 1
@export var squad_location: StringName = &""

# Nodes locked out after a LOW-danger mission failure. WorldMap disables
# their markers; the squad can still leave a locked node but cannot enter
# new missions there.
@export var locked_node_ids: Array[StringName] = []


func is_node_locked(node_id: StringName) -> bool:
	return node_id in locked_node_ids
