extends StatusEffect
class_name RiposteStatus

# While active, the owner counter-attacks any unit that hits them. The counter
# uses normal attack/defense math; the riposte itself does NOT recurse (the
# attacker's on_owner_attacked is not invoked for the counter swing).

func on_owner_attacked(unit: Unit, attacker: Unit) -> void:
	if attacker == null or attacker.current_hp <= 0:
		return
	var damage: int = unit.get_attack() - attacker.get_defense()
	attacker.take_damage(damage)
