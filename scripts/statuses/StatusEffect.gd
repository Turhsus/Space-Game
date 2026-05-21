extends Resource
class_name StatusEffect

# Abstract base for persistent state attached to a Unit (buffs, debuffs,
# counters, ticking damage, etc.). A StatusEffect resource is a *template*:
# the same template can be applied to many units, each tracked by its own
# ActiveStatus wrapper that holds the per-application duration.
#
# Subclasses override the hooks they care about; the default implementations
# below are no-ops so subclasses only write what's relevant.

@export var display_name: String = ""


# Called once when the status is first attached to a unit (Unit.apply_status).
func on_apply(_unit: Unit) -> void:
	pass


# Called once when the status's duration expires or it is removed.
func on_remove(_unit: Unit) -> void:
	pass


# Called at the start of the owning unit's turn, after duration has been
# decremented. Use for tick effects (e.g., poison damage).
func on_turn_start(_unit: Unit) -> void:
	pass


# Stat modifier hook: given the unit's pre-modifier defense, return the
# modified value. Default passes the base through unchanged.
func modify_defense(_unit: Unit, base_defense: int) -> int:
	return base_defense


# Combat event hook: fires after the owning unit is hit by an attacker that
# survived the swing. Default no-op; Riposte uses this to counter.
func on_owner_attacked(_unit: Unit, _attacker: Unit) -> void:
	pass
