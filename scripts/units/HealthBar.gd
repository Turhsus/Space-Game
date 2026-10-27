extends Node2D
class_name HealthBar

# A small bar drawn below a unit. Hidden when at full HP unless explicitly
# highlighted (e.g. the unit is currently selected).

const WIDTH: float = 44.0
const HEIGHT: float = 5.0
const Y_OFFSET: float = 22.0
const AP_PIP_SIZE: float = 5.0
const AP_PIP_GAP: float = 2.0

var _current: int = 1
var _max: int = 1
var _highlighted: bool = false
var _ap: int = 0
var _max_ap: int = 0


func set_health(current: int, maximum: int) -> void:
	_current = current
	_max = max(maximum, 1)
	_refresh()


# AP pips are drawn under the bar only while highlighted (unit selected).
func set_action_points(current: int, maximum: int) -> void:
	_ap = current
	_max_ap = maximum
	queue_redraw()


func set_highlighted(highlighted: bool) -> void:
	_highlighted = highlighted
	_refresh()


func _refresh() -> void:
	visible = _highlighted or _current < _max
	queue_redraw()


func _draw() -> void:
	var bg := Rect2(-WIDTH * 0.5, Y_OFFSET, WIDTH, HEIGHT)
	draw_rect(bg, Color(0, 0, 0, 0.75), true)

	var pct: float = clampf(float(_current) / float(_max), 0.0, 1.0)
	var fill_color: Color
	if pct > 0.5:
		fill_color = Color(0.25, 0.85, 0.35)
	elif pct > 0.25:
		fill_color = Color(0.95, 0.8, 0.2)
	else:
		fill_color = Color(0.9, 0.25, 0.25)
	var fill := Rect2(-WIDTH * 0.5, Y_OFFSET, WIDTH * pct, HEIGHT)
	draw_rect(fill, fill_color, true)

	draw_rect(bg, Color(0, 0, 0, 0.9), false, 1.0)

	if not _highlighted or _max_ap <= 0:
		return
	var row_width: float = _max_ap * AP_PIP_SIZE + (_max_ap - 1) * AP_PIP_GAP
	var x: float = -row_width * 0.5
	var y: float = Y_OFFSET + HEIGHT + AP_PIP_GAP
	for i in _max_ap:
		var pip := Rect2(x, y, AP_PIP_SIZE, AP_PIP_SIZE)
		var pip_color: Color = Color(0.3, 0.75, 1.0) if i < _ap else Color(0.15, 0.15, 0.2, 0.85)
		draw_rect(pip, pip_color, true)
		draw_rect(pip, Color(0, 0, 0, 0.9), false, 1.0)
		x += AP_PIP_SIZE + AP_PIP_GAP
