extends Resource
class_name NpcPlacement

# A recruitable NPC placed on the map at mission start. Spawned as a NEUTRAL
# Character with character_data set; flips to PLAYER when a squad member talks
# to them via the Talk action.

@export var character_data: CharacterData
@export var cell: Vector2i = Vector2i.ZERO
