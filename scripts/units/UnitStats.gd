extends Resource
class_name UnitStats

@export_group("Base Stats")
@export var strength: int = 0
@export var mana: int = 0
@export var aura: int = 0
@export var agility: int = 0
@export var vitality: int = 0

@export_group("Visuals")
@export var texture: Texture2D

@export_group("Audio")
@export var death_sound: AudioStream
@export var arrival_sound: AudioStream

@export_group("AI")
@export var ai_behavior: AIBehavior
