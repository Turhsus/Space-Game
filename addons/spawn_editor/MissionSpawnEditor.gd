@tool
extends Node2D
class_name MissionSpawnEditor

# Editor-only authoring surface for a mission's spawn cells. Open
# scenes/tools/SpawnEditor.tscn, assign a MissionData, and click on the map
# (input is handled by SpawnEditorPlugin). The mission's terrain is shown as an
# unowned preview child so it is never saved into this scene; spawns are
# written to the MissionData, keeping terrain scenes reusable across missions.

const PLAYER_COLOR := Color(0.2, 0.55, 1.0, 0.45)
const ENEMY_COLOR := Color(1.0, 0.25, 0.2, 0.45)
const HOVER_COLOR := Color(1.0, 1.0, 1.0, 0.8)

@export var mission: MissionData:
	set(value):
		if mission != null and mission.changed.is_connected(queue_redraw):
			mission.changed.disconnect(queue_redraw)
		mission = value
		if mission != null:
			mission.changed.connect(queue_redraw)
		_rebuild_preview()

# Cell under the mouse, or null. Set by the plugin.
var hover_cell: Variant = null:
	set(value):
		if hover_cell != value:
			hover_cell = value
			queue_redraw()

var _terrain_root: Node
var _terrain_layer: TileMapLayer


func _ready() -> void:
	_rebuild_preview()


func can_edit() -> bool:
	return mission != null and _terrain_layer != null and _terrain_layer.tile_set != null


func cell_at_mouse() -> Vector2i:
	return _terrain_layer.local_to_map(_terrain_layer.get_local_mouse_position())


func has_cell(cell: Vector2i) -> bool:
	return _terrain_layer.get_cell_source_id(cell) != -1


func _rebuild_preview() -> void:
	if not is_inside_tree():
		return
	if _terrain_root != null:
		remove_child(_terrain_root)
		_terrain_root.queue_free()
	_terrain_root = null
	_terrain_layer = null
	if mission != null and mission.terrain_scene != null:
		_terrain_root = mission.terrain_scene.instantiate()
		# Draw the terrain under this node's spawn markers.
		(_terrain_root as CanvasItem).show_behind_parent = true
		add_child(_terrain_root)
		# Same lookup as BattleMap._load_terrain, including the legacy format.
		if _terrain_root is TileMapLayer:
			_terrain_layer = _terrain_root as TileMapLayer
		else:
			_terrain_layer = _terrain_root.get_node_or_null("TerrainLayer") as TileMapLayer
	queue_redraw()


func _draw() -> void:
	if not can_edit():
		return
	for cell in mission.player_start_cells:
		_draw_cell(cell, PLAYER_COLOR)
	for placement in mission.enemy_placements:
		if placement == null:
			continue
		var rect: Rect2 = _draw_cell(placement.cell, ENEMY_COLOR)
		var data: UnitData = placement.unit_data
		var tex: Texture2D = data.base_stats.texture if data != null and data.base_stats != null else null
		if tex != null:
			draw_texture_rect(tex, rect.grow(-2.0), false)
		else:
			draw_string(ThemeDB.fallback_font, rect.position + Vector2(4.0, rect.size.y * 0.65), "?")
	if hover_cell != null:
		draw_rect(_cell_rect(hover_cell), HOVER_COLOR, false, 2.0)


func _draw_cell(cell: Vector2i, color: Color) -> Rect2:
	var rect: Rect2 = _cell_rect(cell)
	draw_rect(rect, color)
	draw_rect(rect, Color(color, 1.0), false, 2.0)
	return rect


func _cell_rect(cell: Vector2i) -> Rect2:
	var size := Vector2(_terrain_layer.tile_set.tile_size)
	var center: Vector2 = to_local(_terrain_layer.to_global(_terrain_layer.map_to_local(cell)))
	return Rect2(center - size / 2.0, size)
