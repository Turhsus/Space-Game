extends Control
class_name ActionMenu

# Pop-up menu shown after a unit takes its move. Emits signals
# the BattleMap listens to in order to drive the next phase.

signal attack_chosen
signal wait_chosen
signal undo_chosen

@onready var attack_button: Button = $VBoxContainer/AttackButton
@onready var wait_button: Button = $VBoxContainer/WaitButton
@onready var undo_button: Button = $VBoxContainer/UndoButton


func _ready() -> void:
	attack_button.pressed.connect(_on_attack_pressed)
	wait_button.pressed.connect(_on_wait_pressed)
	undo_button.pressed.connect(_on_undo_pressed)
	hide()


# can_attack: false greys out the Attack button when no enemy is in range.
func show_menu(can_attack: bool) -> void:
	attack_button.disabled = not can_attack
	show()


func hide_menu() -> void:
	hide()


func _on_attack_pressed() -> void:
	attack_chosen.emit()
	hide()


func _on_wait_pressed() -> void:
	wait_chosen.emit()
	hide()


func _on_undo_pressed() -> void:
	undo_chosen.emit()
	hide()
