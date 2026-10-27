extends Control
class_name MainMenu

const DEBUG_MENU_SCENE := "res://scenes/ui/DebugMenu.tscn"

@onready var debug_button: Button = $DebugButton


func _ready() -> void:
	# The button only exists for developers: in a release export
	# DebugMode.enabled is false and it stays hidden.
	debug_button.visible = DebugMode.enabled


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/campaign/MissionSelect.tscn")


func _on_debug_pressed() -> void:
	if not DebugMode.enabled:
		return
	get_tree().change_scene_to_file(DEBUG_MENU_SCENE)


func _on_quit_pressed() -> void:
	get_tree().quit()
