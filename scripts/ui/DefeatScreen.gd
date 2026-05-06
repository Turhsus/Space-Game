extends Control
class_name DefeatScreen

# Full-screen overlay shown when every player unit has died.
# Plays a defeat audio cue when it appears.

@onready var audio: AudioStreamPlayer = $AudioStreamPlayer


func _ready() -> void:
	hide()


func show_defeat() -> void:
	show()
	audio.play()
