extends RefCounted
class_name ActiveStatus

# Per-application wrapper around a StatusEffect template. Holds the runtime
# duration counter; the template itself is shared and immutable. Created by
# Unit.apply_status; removed when remaining_turns reaches 0.

var template: StatusEffect
var remaining_turns: int = 0


func _init(p_template: StatusEffect = null, p_duration: int = 0) -> void:
	template = p_template
	remaining_turns = p_duration
