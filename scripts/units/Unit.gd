extends Node2D
class_name Unit

# A single unit instance on the battle map.
# Placement is delegated to GridSystem — Unit doesn't move itself.

signal died(unit: Unit)

enum Faction { PLAYER, ENEMY, NEUTRAL, ALLY }

@export var stats: UnitStats
@export var unit_data: UnitData
@export var faction: Faction = Faction.PLAYER
@export var start_cell: Vector2i = Vector2i.ZERO

@onready var sprite: Sprite2D = $Sprite2D

var current_cell: Vector2i
var current_hp: int
var has_acted: bool = false
var _health_bar: HealthBar


func _ready() -> void:
	if stats == null:
		push_warning("Unit '%s' has no stats assigned." % name)
		return
	if stats.texture:
		sprite.texture = stats.texture
	current_hp = get_max_hp()
	current_cell = start_cell

	_health_bar = HealthBar.new()
	add_child(_health_bar)
	_health_bar.set_health(current_hp, get_max_hp())


func get_max_hp() -> int:
	return unit_data.get_max_hp() if unit_data else 0


func get_move() -> int:
	return unit_data.get_move() if unit_data else 0


func get_defense() -> int:
	return unit_data.get_defense() if unit_data else 0


func get_attack() -> int:
	return unit_data.get_attack() if unit_data else 0


func get_vision() -> int:
	return unit_data.get_vision() if unit_data else 0


func get_agility() -> int:
	return unit_data.get_agility() if unit_data else 0


func take_damage(amount: int) -> void:
	current_hp -= amount
	print("%s took %d damage (hp: %d)" % [name, amount, current_hp])
	if _health_bar:
		_health_bar.set_health(current_hp, get_max_hp())
	if current_hp <= 0:
		died.emit(self)


func set_highlighted(highlighted: bool) -> void:
	if _health_bar:
		_health_bar.set_highlighted(highlighted)


func set_acted(value: bool) -> void:
	has_acted = value
	# Desaturate/dim the sprite so it's obvious which units are spent.
	modulate = Color(0.5, 0.5, 0.5, 1.0) if value else Color.WHITE
