extends SkillEffect
class_name ApplyStatusEffect

# Attaches a StatusEffect to each target for `duration_turns` of that target's
# turns. Duration lives on the effect (not on the status template) so the
# same template can be applied for different durations by different skills.

@export var status: StatusEffect
@export var duration_turns: int = 1


func apply(_user: Unit, targets: Array[Unit], _battle_map: BattleMap) -> void:
	if status == null or duration_turns <= 0:
		return
	for target in targets:
		if target != null:
			target.apply_status(status, duration_turns)
