extends StatusEffect
class_name DefenseBuffStatus

# Flat defense bonus while active. Used by Bulwark.

@export var bonus: int = 0


func modify_defense(_unit: Unit, base_defense: int) -> int:
	return base_defense + bonus
