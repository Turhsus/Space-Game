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


func _on_restart_pressed() -> void:
	var vignette: VignetteData = CampaignManager.next_mission.defeat_vignette if CampaignManager.next_mission else null
	if vignette != null:
		CampaignManager.pending_vignette = vignette
		CampaignManager.next_scene_after_vignette = "res://scenes/campaign/MissionSelect.tscn"
		get_tree().change_scene_to_file("res://scenes/ui/VignetteScreen.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/campaign/MissionSelect.tscn")
