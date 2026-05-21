extends Resource
class_name Skill

# A class skill authored as a .tres. Single Resource with enough fields to
# express every effect shape currently supported (damage, AOE, self-buff,
# riposte). Never subclassed — author new skills as new .tres files.

enum TargetMode { SELF, SINGLE_ADJACENT_ENEMY, ALL_ADJACENT_ENEMIES }

@export var display_name: String = ""
@export var description: String = ""
@export var target_mode: TargetMode = TargetMode.SINGLE_ADJACENT_ENEMY
# Multiplied against the user's attack. 0 = skill deals no damage component.
@export var damage_multiplier: float = 0.0
# Added to the user's defense while a self-buff is active.
@export var defense_bonus: int = 0
# While the buff is active, the user counter-attacks anyone who hits them.
@export var grants_riposte: bool = false
# 0 = instantaneous (no buff state); 1 = active until start of the user's next
# turn (i.e. survives one full round of other units' turns).
@export var buff_duration_turns: int = 0
