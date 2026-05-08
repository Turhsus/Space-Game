extends Resource
class_name VignetteData

# An ordered sequence of dialogue lines that plays as a cutscene.
# Author these as .tres files in resources/vignettes/.

@export var lines: Array[VignetteDialogueLine] = []
