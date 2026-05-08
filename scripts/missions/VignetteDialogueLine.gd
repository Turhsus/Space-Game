extends Resource
class_name VignetteDialogueLine

# One line of dialogue in a vignette. The speaker's portrait and name are
# pulled from their CharacterData; side controls which half of the screen
# they appear on for this line.

enum Side { LEFT, RIGHT }

@export var speaker: CharacterData
@export_enum("LEFT", "RIGHT") var side: int = Side.LEFT
@export var text: String = ""
