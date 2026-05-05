extends Node2D
class_name Unit

# A single unit instance on the battle map.
# Placement is delegated to GridSystem — Unit doesn't move itself.

signal died(unit: Unit)

enum Faction { PLAYER, ENEMY }

@export var stats: UnitStats
@export var faction: Faction = Faction.PLAYER
@export var start_cell: Vector2i = Vector2i.ZERO

var current_cell: Vector2i
var current_hp: int


func _ready() -> void:
	if stats == null:
		push_warning("Unit '%s' has no stats assigned." % name)
		return
	current_hp = stats.max_hp
	current_cell = start_cell


func take_damage(amount: int) -> void:
	current_hp -= amount
	print("%s took %d damage (hp: %d)" % [name, amount, current_hp])
	if current_hp <= 0:
		died.emit(self)
