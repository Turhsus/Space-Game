extends Control
class_name ActionMenu

# Pop-up menu shown after a unit takes its move. Emits signals
# the BattleMap listens to in order to drive the next phase.

signal attack_chosen
signal skills_chosen
signal talk_chosen
signal wait_chosen
signal undo_chosen

@onready var attack_button: Button = $VBoxContainer/AttackButton
@onready var skills_button: Button = $VBoxContainer/SkillsButton
@onready var talk_button: Button = $VBoxContainer/TalkButton
@onready var wait_button: Button = $VBoxContainer/WaitButton
@onready var undo_button: Button = $VBoxContainer/UndoButton


func _ready() -> void:
	attack_button.pressed.connect(_on_attack_pressed)
	skills_button.pressed.connect(_on_skills_pressed)
	talk_button.pressed.connect(_on_talk_pressed)
	wait_button.pressed.connect(_on_wait_pressed)
	undo_button.pressed.connect(_on_undo_pressed)
	hide()


# can_attack: false greys out the Attack button when no enemy is in range.
# can_talk: false hides the Talk button (contextual — only shown when adjacent
# to a recruitable NPC).
# can_use_skills: false hides the Skills button (no class skills unlocked, or
# this unit has no character_data).
func show_menu(can_attack: bool, can_talk: bool = false, can_use_skills: bool = false) -> void:
	attack_button.disabled = not can_attack
	skills_button.visible = can_use_skills
	talk_button.visible = can_talk
	show()


func hide_menu() -> void:
	hide()


func _on_attack_pressed() -> void:
	attack_chosen.emit()
	hide()


func _on_skills_pressed() -> void:
	skills_chosen.emit()
	hide()


func _on_talk_pressed() -> void:
	talk_chosen.emit()
	hide()


func _on_wait_pressed() -> void:
	wait_chosen.emit()
	hide()


func _on_undo_pressed() -> void:
	undo_chosen.emit()
	hide()
