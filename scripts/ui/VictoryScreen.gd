extends Control
class_name VictoryScreen

# Full-screen overlay shown when the player wins.
# Plays a victory audio cue when it appears.

@onready var audio: AudioStreamPlayer = $AudioStreamPlayer


func _ready() -> void:
	hide()


func show_victory() -> void:
	show()
	audio.play()


func _on_restart_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/MissionSelect.tscn")
