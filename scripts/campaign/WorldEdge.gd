extends Resource
class_name WorldEdge

# Undirected connection between two WorldNodes. travel_days is authored now
# but only consumed once step 5 of the roadmap wires squad assignment.

@export var from_id: StringName = &""
@export var to_id: StringName = &""
@export var travel_days: int = 1
