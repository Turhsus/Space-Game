extends Resource
class_name SkillEffect

# Abstract base for the "what does the skill do?" axis of a Skill.
# A Skill holds an ordered Array[SkillEffect]; on cast each effect's apply()
# fires against every unit the TargetStrategy selected. Effects don't know
# about each other — composition is purely additive.

func apply(_user: Unit, _targets: Array[Unit], _battle_map: BattleMap) -> void:
	pass
