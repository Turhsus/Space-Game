extends Control
class_name ActionMenu

# In-battle popup listing what the selected unit can spend its action points
# on. Emits signals the BattleMap listens to in order to drive the next phase.
# Buttons are greyed out when the unit can't afford them.

signal move_chosen
signal attack_chosen
signal skills_chosen
signal talk_chosen
signal exit_chosen
signal end_turn_chosen

@onready var ap_label: Label = $VBoxContainer/APLabel
@onready var move_button: Button = $VBoxContainer/MoveButton
@onready var attack_button: Button = $VBoxContainer/AttackButton
@onready var skills_button: Button = $VBoxContainer/SkillsButton
@onready var talk_button: Button = $VBoxContainer/TalkButton
@onready var exit_button: Button = $VBoxContainer/ExitButton
@onready var end_turn_button: Button = $VBoxContainer/EndTurnButton

var _move_cost: int = 0
var _attack_cost: int = 0
var _talk_cost: int = 0
var _exit_cost: int = 0


func _ready() -> void:
	move_button.pressed.connect(_on_move_pressed)
	attack_button.pressed.connect(_on_attack_pressed)
	skills_button.pressed.connect(_on_skills_pressed)
	talk_button.pressed.connect(_on_talk_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	end_turn_button.pressed.connect(_on_end_turn_pressed)
	hide()


# Called once by BattleMap so button labels show what each action costs.
func set_costs(move_cost: int, attack_cost: int, talk_cost: int, exit_cost: int) -> void:
	_move_cost = move_cost
	_attack_cost = attack_cost
	_talk_cost = talk_cost
	_exit_cost = exit_cost
	move_button.text = "Move (%d)" % move_cost
	attack_button.text = "Attack (%d)" % attack_cost
	talk_button.text = "Talk (%d)" % talk_cost
	exit_button.text = "Exit (%d)" % exit_cost


# has_attack_target: false greys out Attack when no enemy is in range.
# has_talk_target: false hides Talk (contextual — only shown when adjacent
# to a recruitable NPC).
# can_exit: false hides Exit (contextual — only shown when standing on an
# exit cell of a ReachExitObjective mission).
# has_skills: false hides Skills (no class skills unlocked, or this unit has
# no character_data). Per-skill costs are checked in SkillMenu.
func show_menu(ap: int, max_ap: int, has_attack_target: bool, has_talk_target: bool, has_skills: bool, can_exit: bool) -> void:
	ap_label.text = "AP %d / %d" % [ap, max_ap]
	move_button.disabled = ap < _move_cost
	attack_button.disabled = not has_attack_target or ap < _attack_cost
	skills_button.visible = has_skills
	talk_button.visible = has_talk_target
	talk_button.disabled = ap < _talk_cost
	exit_button.visible = can_exit
	exit_button.disabled = ap < _exit_cost
	show()


func hide_menu() -> void:
	hide()


func _on_move_pressed() -> void:
	move_chosen.emit()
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


func _on_exit_pressed() -> void:
	exit_chosen.emit()
	hide()


func _on_end_turn_pressed() -> void:
	end_turn_chosen.emit()
	hide()
