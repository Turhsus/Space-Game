class_name CombatCalculator

# Stateless combat resolution. All methods are static.
# Future: defense reduction, crits, terrain bonuses, weapon triangle, etc.


static func apply_attack(attacker: Unit, defender: Unit) -> void:
	var damage: int = attacker.get_attack() - defender.get_defense()
	defender.take_damage(damage)
	# Riposte: a defender with the active counter-attack buff hits back if both
	# combatants survive the initial swing. Skipped if defender died or the
	# attacker fell to a separate effect first.
	if defender.current_hp > 0 and defender.active_riposte and attacker.current_hp > 0:
		var counter: int = defender.get_attack() - attacker.get_defense()
		attacker.take_damage(counter)
