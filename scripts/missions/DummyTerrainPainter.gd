extends TileMapLayer
class_name DummyTerrainPainter

# Fills the layer with a 16x16 plains floor at runtime so we don't have to
# commit a hand-authored tile_map_data blob to dummy_mission.tscn. Strip this
# script and paint real terrain in the editor when authoring an actual mission.

const WIDTH: int = 16
const HEIGHT: int = 16
const SOURCE_ID: int = 0
const ATLAS_COORDS: Vector2i = Vector2i(0, 0)


func _ready() -> void:
	for y in HEIGHT:
		for x in WIDTH:
			set_cell(Vector2i(x, y), SOURCE_ID, ATLAS_COORDS)
