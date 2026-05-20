extends PanelContainer
class_name DeploymentSidebar

# Sidebar shown during BattleMap's DEPLOYMENT phase. Lists every assigned squad
# character so the player can pick one and place them onto a deployment-zone
# tile. Start ends the phase; BattleMap then kicks off the battle.

signal character_picked(unit: Unit)
signal start_pressed

const CharacterScript = preload("res://scripts/units/Character.gd")
const SELECTED_COLOR := Color(1.0, 0.9, 0.3)

@onready var _list: VBoxContainer = $Margin/VBox/ListScroll/List
@onready var _start_button: Button = $Margin/VBox/StartButton

var _buttons_by_unit: Dictionary = {}
var _selected_unit: Unit = null


func _ready() -> void:
	_start_button.pressed.connect(func() -> void: start_pressed.emit())
	hide()


func setup(units: Array[Unit]) -> void:
	for child in _list.get_children():
		child.queue_free()
	_buttons_by_unit.clear()
	_selected_unit = null
	for unit in units:
		var button := Button.new()
		button.add_theme_font_size_override("font_size", 18)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_on_row_pressed.bind(unit))
		_list.add_child(button)
		_buttons_by_unit[unit] = button
	show()


# placements: Unit -> Vector2i. Units missing from the dict are reserve.
# Start stays disabled until at least one unit is on the map.
func refresh(placements: Dictionary) -> void:
	var any_placed: bool = false
	for unit in _buttons_by_unit.keys():
		var button: Button = _buttons_by_unit[unit]
		var placed: bool = placements.has(unit)
		button.text = "%s — %s" % [_display_name_for(unit), "Placed" if placed else "Reserve"]
		button.modulate = SELECTED_COLOR if unit == _selected_unit else Color.WHITE
		if placed:
			any_placed = true
	_start_button.disabled = not any_placed


func set_selected(unit: Unit) -> void:
	_selected_unit = unit
	for u in _buttons_by_unit.keys():
		var button: Button = _buttons_by_unit[u]
		button.modulate = SELECTED_COLOR if u == unit else Color.WHITE


func _on_row_pressed(unit: Unit) -> void:
	character_picked.emit(unit)


func _display_name_for(unit: Unit) -> String:
	if unit is CharacterScript and (unit as CharacterScript).character_data != null:
		return (unit as CharacterScript).character_data.display_name
	return unit.name
