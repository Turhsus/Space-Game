extends Resource
class_name CampaignState

# Long-lived runtime state for a campaign run. Held by CampaignManager and
# mutated through it (advance_day, set_squad_location). Future steps will add
# controlled_nodes and completed_missions here.

@export var day: int = 1
@export var squad_location: StringName = &""
