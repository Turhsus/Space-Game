extends RefCounted
class_name DangerLevel

# Per-mission failure severity. LOW failures lock the node from further
# missions but the campaign continues; HIGH failures end the campaign.
# Authored on MissionData; consumed by BattleMap when resolving defeat.

enum Level {
	LOW = 0,
	HIGH = 1,
}


static func display_name(level: int) -> String:
	match level:
		Level.HIGH:
			return "HIGH"
		_:
			return "LOW"
