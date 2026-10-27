extends Control
class_name VignetteScreen

# Plays a VignetteData sequence: portrait art on each side, dialogue at the
# bottom. Left-click or ui_accept advances lines; end of sequence navigates
# to CampaignManager.next_scene_after_vignette.

const DIM_MODULATE := Color(0.35, 0.35, 0.35)
const FULL_MODULATE := Color(1.0, 1.0, 1.0)

@onready var portrait_left: TextureRect = $PortraitLeft
@onready var portrait_right: TextureRect = $PortraitRight
@onready var speaker_name: Label = $DialoguePanel/SpeakerName
@onready var dialogue_text: Label = $DialoguePanel/DialogueText

var lines: Array[VignetteDialogueLine] = []
var current_index: int = 0


func _ready() -> void:
	var vignette: VignetteData = CampaignManager.pending_vignette
	var resolved := vignette.get_resolved_lines() if vignette != null else []
	if resolved.is_empty():
		_finish()
		return
	lines = resolved
	_show_line(0)


func _show_line(index: int) -> void:
	var line: VignetteDialogueLine = lines[index]

	speaker_name.text = line.speaker.display_name if line.speaker else "???"
	dialogue_text.text = line.text

	var portrait_tex: Texture2D = line.speaker.portrait if line.speaker else null

	if line.side == VignetteDialogueLine.Side.LEFT:
		portrait_left.texture = portrait_tex
		portrait_left.modulate = FULL_MODULATE
		portrait_right.modulate = DIM_MODULATE
	else:
		portrait_right.texture = portrait_tex
		portrait_right.modulate = FULL_MODULATE
		portrait_left.modulate = DIM_MODULATE


func _input(event: InputEvent) -> void:
	var advance := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance = true
	elif event.is_action_pressed("ui_accept"):
		advance = true

	if not advance:
		return
	get_viewport().set_input_as_handled()
	current_index += 1
	if current_index >= lines.size():
		_finish()
	else:
		_show_line(current_index)


func _finish() -> void:
	CampaignManager.pending_vignette = null
	var next: String = CampaignManager.next_scene_after_vignette
	CampaignManager.next_scene_after_vignette = ""
	if next.is_empty():
		next = "res://scenes/campaign/MissionSelect.tscn"
	get_tree().change_scene_to_file(next)
