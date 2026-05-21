extends SkillEffect
class_name DamageEffect

# Deals `floor(user.attack * attack_multiplier) - target.defense` damage to
# each target. Mirrors CombatCalculator.apply_attack's math but skips the
# on_owner_attacked hook — skill damage is not a "basic attack" and should
# not trigger ripostes (Power Attack + Riposte enemy shouldn't ping-pong).

@export var attack_multiplier: float = 1.0


func apply(user: Unit, targets: Array[Unit], _battle_map: BattleMap) -> void:
	for target in targets:
		if target == null:
			continue
		var attack: int = int(floor(user.get_attack() * attack_multiplier))
		target.take_damage(attack - target.get_defense())
