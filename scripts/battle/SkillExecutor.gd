class_name SkillExecutor

# Stateless skill resolution. Mirrors the CombatCalculator pattern.
# For SELF skills, target_cell is ignored. For ALL_ADJACENT_ENEMIES, the
# target_cell is the click anchor; the skill resolves against every enemy in
# the user's 4-neighborhood regardless of which cell was clicked.

const _OFFSETS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
]


static func execute(skill: Skill, user: Unit, target_cell: Vector2i, battle_map: BattleMap) -> void:
	if skill == null or user == null:
		return
	match skill.target_mode:
		Skill.TargetMode.SELF:
			_apply_self_buff(skill, user)
		Skill.TargetMode.SINGLE_ADJACENT_ENEMY:
			var target: Unit = battle_map.grid.get_unit_at(target_cell) as Unit
			if target != null and target.faction != user.faction:
				_apply_damage(skill, user, target)
		Skill.TargetMode.ALL_ADJACENT_ENEMIES:
			for offset in _OFFSETS:
				var cell: Vector2i = user.current_cell + offset
				if not battle_map.grid.is_in_bounds(cell):
					continue
				var occupant: Unit = battle_map.grid.get_unit_at(cell) as Unit
				if occupant != null and occupant.faction != user.faction:
					_apply_damage(skill, user, occupant)


static func _apply_self_buff(skill: Skill, user: Unit) -> void:
	user.active_defense_bonus = skill.defense_bonus
	user.active_riposte = skill.grants_riposte
	user.buff_remaining_turns = skill.buff_duration_turns


static func _apply_damage(skill: Skill, user: Unit, target: Unit) -> void:
	var attack: int = int(floor(user.get_attack() * skill.damage_multiplier))
	var damage: int = attack - target.get_defense()
	target.take_damage(damage)
