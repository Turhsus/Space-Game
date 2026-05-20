extends Control
class_name GameOverScreen

# Campaign-ending defeat overlay. Shown by BattleMap when a HIGH danger-level
# mission is failed (separate from DefeatScreen, which is the non-terminal
# defeat for LOW missions and returns to WorldMap). On dismissal we wipe
# campaign state and route back to the main menu.

@onready var audio: AudioStreamPlayer = $AudioStreamPlayer


func _ready() -> void:
	hide()


func show_game_over() -> void:
	show()
	if audio != null:
		audio.play()


func _on_main_menu_pressed() -> void:
	CampaignManager.reset_campaign()
	get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")
