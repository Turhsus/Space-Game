extends Resource
class_name UnitStats

# Authoring data for a unit type. Saved as .tres files under resources/units/.
# Edit values in the Godot inspector — no code changes needed for new units.

@export var unit_name: String = "Unit"
@export var max_hp: int = 10
@export var move_range: int = 4
@export var speed: int = 5
@export var attack: int = 2
@export var defense: int = 0

@export_group("Vision")
@export var detection_range: int = 5

@export_group("Visuals")
@export var texture: Texture2D

@export_group("Audio")
@export var death_sound: AudioStream
@export var arrival_sound: AudioStream

@export_group("AI")
@export var ai_behavior: AIBehavior
