extends Unit
class_name Character

# A named roster member on the battle map.
# Unit handles grid placement, HP, and faction; Character adds the persistent
# identity (CharacterData) and the campaign-level Status used to track
# lifespan across battles.

enum Status { HEALTHY, WOUNDED, DEAD }

var character_data: CharacterData = null
var status: Status = Status.HEALTHY


func get_max_hp() -> int:
	if character_data == null:
		return 0
	return character_data.get_max_hp()


func get_move() -> int:
	if character_data == null:
		return 0
	return character_data.get_move()


func get_defense() -> int:
	if character_data == null:
		return active_defense_bonus
	return character_data.get_defense() + active_defense_bonus


func get_attack() -> int:
	if character_data == null:
		return 0
	return character_data.get_attack()


func get_vision() -> int:
	if character_data == null:
		return 0
	return character_data.get_vision()


func get_agility() -> int:
	if character_data == null:
		return 0
	return character_data.get_agility()
