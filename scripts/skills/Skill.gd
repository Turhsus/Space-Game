extends Resource
class_name Skill

# Thin container for a castable ability. All behavior lives in the two
# sub-resource hierarchies that compose it:
#   - target_strategy chooses what the cast hits (where the player clicks +
#     which units receive effects).
#   - effects are applied in order against every selected target.
# To add a new skill shape, write or reuse a TargetStrategy / SkillEffect
# subclass and author a new .tres — never touch this file.

@export var display_name: String = ""
@export var description: String = ""
@export var icon: Texture2D
# Action points spent from the caster's pool when this skill resolves.
@export_range(0, 4) var ap_cost: int = 1
@export var target_strategy: TargetStrategy
@export var effects: Array[SkillEffect] = []


# Resolves a cast. For self / no-click skills, target_cell is ignored (the
# strategy returns the user as the only target regardless).
func cast(user: Unit, target_cell: Vector2i, battle_map: BattleMap) -> void:
	if target_strategy == null:
		push_warning("Skill '%s' has no target_strategy." % display_name)
		return
	var targets: Array[Unit] = target_strategy.get_affected_units(user, target_cell, battle_map)
	for effect in effects:
		if effect != null:
			effect.apply(user, targets, battle_map)
