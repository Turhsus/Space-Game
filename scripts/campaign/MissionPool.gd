extends Resource
class_name MissionPool

# A node's set of available missions. Each WorldNode references one of these,
# and WorldMap enumerates the entries to populate NodeMissionPopup. Authored
# as .tres files under resources/missions/pools/.

@export var missions: Array[MissionData] = []
