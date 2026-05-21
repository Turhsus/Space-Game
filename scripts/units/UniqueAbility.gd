extends Resource
class_name UniqueAbility

# Base class for per-character signature abilities. Subclasses override the
# hook(s) they care about; the defaults here are no-ops so abilities only
# implement what they actually change.

@export var display_name: String = ""
@export var description: String = ""


# Multiplier applied to a skill's tunable range when this character casts.
# Only strategies that expose an explicit range parameter (e.g.,
# InclusiveRangeEnemyTargetStrategy.max_range) honor this — adjacent and
# self-target skills have no range field to scale.
func get_skill_range_multiplier() -> float:
	return 1.0
