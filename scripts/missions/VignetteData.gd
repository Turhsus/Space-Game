extends Resource
class_name VignetteData

# An ordered sequence of dialogue lines that plays as a cutscene.
#
# Two authoring paths — use one or the other, not both:
#   1. json_source: point at a .json file in resources/vignettes/. Each entry
#      is { "speaker": "<filename>", "side": "LEFT"|"RIGHT", "text": "..." }
#      where <filename> is the .tres name without extension under
#      res://resources/characters/ (e.g. "sigarus").
#   2. lines: populate the array manually in the Godot inspector.
#
# json_source takes priority only when lines is empty.

@export_file("*.json") var json_source: String = ""
@export var lines: Array[VignetteDialogueLine] = []


func get_resolved_lines() -> Array[VignetteDialogueLine]:
	if not lines.is_empty():
		return lines
	if json_source.is_empty():
		return []
	return _parse_json()


func _parse_json() -> Array[VignetteDialogueLine]:
	var file := FileAccess.open(json_source, FileAccess.READ)
	if file == null:
		push_warning("VignetteData: cannot open '%s'" % json_source)
		return []

	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Array:
		push_warning("VignetteData: '%s' root must be a JSON array" % json_source)
		return []

	var result: Array[VignetteDialogueLine] = []
	for entry in parsed:
		if not entry is Dictionary:
			continue
		var line := VignetteDialogueLine.new()

		var speaker_key: String = entry.get("speaker", "")
		if not speaker_key.is_empty():
			var path := "res://resources/characters/%s.tres" % speaker_key
			var char_data = load(path)
			if char_data is CharacterData:
				line.speaker = char_data
			else:
				push_warning("VignetteData: no CharacterData at '%s'" % path)

		var side_str: String = (entry.get("side", "LEFT") as String).to_upper()
		line.side = VignetteDialogueLine.Side.RIGHT if side_str == "RIGHT" else VignetteDialogueLine.Side.LEFT
		line.text = entry.get("text", "")
		result.append(line)

	return result
