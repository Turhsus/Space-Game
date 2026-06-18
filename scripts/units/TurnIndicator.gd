extends Node2D
class_name TurnIndicator

# A blue, glowing rectangle drawn around the unit whose turn (initiative slot)
# it currently is. Created and toggled by Unit.set_active_turn(); it pulses
# softly while visible. Drawn behind the unit sprite so it frames the unit.

const CELL_SIZE: float = 64.0
const COLOR: Color = Color(0.30, 0.70, 1.0)

# Drives the pulse; advanced in _process only while the indicator is visible.
var _pulse: float = 0.0


func _process(delta: float) -> void:
	_pulse += delta
	queue_redraw()


func _draw() -> void:
	var half: float = CELL_SIZE / 2.0
	# Frame just outside the tile so the border isn't covered by the sprite.
	var rect := Rect2(-half, -half, CELL_SIZE, CELL_SIZE).grow(2.0)
	# Pulse the intensity between ~0.5 and 1.0.
	var intensity: float = 0.75 + 0.25 * sin(_pulse * 4.0)
	# Fake a glow with a few expanding outlines whose alpha falls off.
	for i in range(4, 0, -1):
		var glow := rect.grow(i * 3.0)
		var a: float = (0.12 * intensity) / float(i)
		draw_rect(glow, Color(COLOR.r, COLOR.g, COLOR.b, a), false, 3.0)
	# Crisp core outline.
	draw_rect(rect, Color(COLOR.r, COLOR.g, COLOR.b, intensity), false, 3.0)
