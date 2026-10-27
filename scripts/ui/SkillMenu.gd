extends Control
class_name SkillMenu

# In-battle popup shown after the Skills option is chosen in the ActionMenu.
# Builds one Button per unlocked skill plus a Back button. Sibling of
# ActionMenu in BattleMap's UI tree; BattleMap positions and shows it.

signal skill_chosen(skill: Skill)
signal cancelled

@onready var vbox: VBoxContainer = $VBoxContainer
@onready var back_button: Button = $VBoxContainer/BackButton


func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	hide()


# Skills costing more than `ap` are listed but greyed out.
func show_menu(skills: Array[Skill], ap: int) -> void:
	# Wipe previously-built skill buttons; the persistent BackButton stays.
	for child in vbox.get_children():
		if child == back_button:
			continue
		child.queue_free()
	# Insert each skill button above the BackButton so Back stays at the bottom.
	var back_index: int = back_button.get_index()
	for skill in skills:
		if skill == null:
			continue
		var button := Button.new()
		button.text = "%s (%d)" % [skill.display_name, skill.ap_cost]
		button.tooltip_text = skill.description
		button.disabled = skill.ap_cost > ap
		button.pressed.connect(_on_skill_pressed.bind(skill))
		vbox.add_child(button)
		vbox.move_child(button, back_index)
		back_index += 1
	show()


func hide_menu() -> void:
	hide()


func _on_skill_pressed(skill: Skill) -> void:
	skill_chosen.emit(skill)
	hide()


func _on_back_pressed() -> void:
	cancelled.emit()
	hide()
