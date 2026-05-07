extends Node2D
class_name HealthBar

# A small bar drawn below a unit. Hidden when at full HP unless explicitly
# highlighted (e.g. the unit is currently selected).

const WIDTH: float = 44.0
const HEIGHT: float = 5.0
const Y_OFFSET: float = 22.0

var _current: int = 1
var _max: int = 1
var _highlighted: bool = false


func set_health(current: int, maximum: int) -> void:
	_current = current
	_max = max(maximum, 1)
	_refresh()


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
