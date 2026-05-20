extends Resource
class_name WorldNode

# A single location on the world map. Authored as .tres files under
# resources/world/nodes/ and bundled into a WorldGraph. Markers in
# WorldMap.tscn look these up by id to know what to display and what to launch.

@export var id: StringName = &""
@export var display_name: String = ""

# Mission played when this node is selected. Null nodes are non-interactive
# stubs for now; step 4 of the roadmap replaces this with a MissionPool.
@export var mission: MissionData = null

@export var is_hq: bool = false
