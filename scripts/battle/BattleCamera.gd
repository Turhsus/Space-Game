extends Camera2D
class_name BattleCamera

# Pan + zoom controls clamped to the battle map bounds.
# Pan reads the camera_up/down/left/right input actions.
# Zoom is driven by mouse wheel.

@export var pan_speed: float = 600.0  # pixels per second at zoom 1.0

@export var zoom_step: float = 0.1
@export var min_zoom: float = 0.5
@export var max_zoom: float = 2.5

# World-space rectangle the camera's view should stay inside.
# Default matches a 16x16 grid at 64px tiles. Override in the inspector if your map size changes.
@export var bounds: Rect2 = Rect2(0, 0, 1024, 1024)


func _process(delta: float) -> void:
	var dir: Vector2 = Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
	if dir == Vector2.ZERO:
		return
	# Divide by zoom so panning feels consistent regardless of zoom level
	# (zoomed in → smaller visible area → slower world-space pan).
	position += dir * pan_speed * delta / zoom.x
	_clamp_to_bounds()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_apply_zoom(zoom_step)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_apply_zoom(-zoom_step)


# ── Helpers ───────────────────────────────────────────────────────────────────

func _apply_zoom(amount: float) -> void:
	var new_zoom: float = clampf(zoom.x + amount, min_zoom, max_zoom)
	zoom = Vector2(new_zoom, new_zoom)
	_clamp_to_bounds()


func _clamp_to_bounds() -> void:
	# Half the visible area in world units (depends on zoom).
	var view_half: Vector2 = (get_viewport_rect().size / zoom) * 0.5
	position.x = _clamp_axis(position.x, bounds.position.x, bounds.end.x, view_half.x)
	position.y = _clamp_axis(position.y, bounds.position.y, bounds.end.y, view_half.y)


func _clamp_axis(value: float, lo: float, hi: float, half: float) -> float:
	# If the viewport is larger than the bounds along this axis, just center the camera.
	if hi - lo <= half * 2.0:
		return (lo + hi) * 0.5
	return clampf(value, lo + half, hi - half)
