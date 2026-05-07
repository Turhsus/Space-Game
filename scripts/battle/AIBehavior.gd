extends Resource
class_name AIBehavior

# Base class for enemy AI. Subclass and override take_turn().
# TurnController dispatches each enemy's turn to its stats.ai_behavior.

func take_turn(_enemy: Unit, _battle: BattleMap) -> void:
	push_warning("AIBehavior.take_turn not overridden by subclass")
