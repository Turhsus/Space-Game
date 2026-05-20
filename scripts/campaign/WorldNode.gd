extends Resource
class_name WorldNode

# A single location on the world map. Authored as .tres files under
# resources/world/nodes/ and bundled into a WorldGraph. Markers in
# WorldMap.tscn look these up by id to know what to display and what to launch.

@export var id: StringName = &""
@export var display_name: String = ""

# Set of missions available at this node. WorldMap shows the pool's entries
# in NodeMissionPopup; the player picks one to launch. Nodes with a null or
# empty pool are non-interactive stubs.
@export var missions: MissionPool = null

@export var is_hq: bool = false
