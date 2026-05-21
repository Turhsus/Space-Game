class_name CombatCalculator

# Stateless combat resolution. All methods are static.
# Future: defense reduction, crits, terrain bonuses, weapon triangle, etc.


static func apply_attack(attacker: Unit, defender: Unit) -> void:
	var damage: int = attacker.get_attack() - defender.get_defense()
	defender.take_damage(damage)
	# Surviving defender's statuses get a chance to react (Riposte counters
	# from RiposteStatus.on_owner_attacked).
	if defender.current_hp > 0:
		defender.on_attacked(attacker)
