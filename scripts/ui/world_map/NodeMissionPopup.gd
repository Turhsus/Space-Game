extends PanelContainer
class_name NodeMissionPopup

# Modal-ish popup shown when a world node is clicked. Lists the node's
# MissionPool entries as buttons; emits mission_picked when the player
# chooses one, or cancelled when they back out. WorldMap owns the routing
# decision (vignette vs. straight to battle).

signal mission_picked(mission: MissionData)
signal cancelled

@onready var _title: Label = $Margin/VBox/Title
@onready var _mission_list: VBoxContainer = $Margin/VBox/MissionList
@onready var _empty_label: Label = $Margin/VBox/EmptyLabel
@onready var _cancel_button: Button = $Margin/VBox/CancelButton


func _ready() -> void:
	_cancel_button.pressed.connect(func() -> void: cancelled.emit())
	hide()


func show_for_node(node: WorldNode) -> void:
	_title.text = node.display_name
	for child in _mission_list.get_children():
		child.queue_free()

	var entries: Array[MissionData] = []
	if node.missions != null:
		entries = node.missions.missions

	_empty_label.visible = entries.is_empty()
	for mission in entries:
		if mission == null:
			continue
		var button := Button.new()
		button.text = mission.display_name
		button.add_theme_font_size_override("font_size", 20)
		button.pressed.connect(func() -> void: mission_picked.emit(mission))
		_mission_list.add_child(button)
	show()
