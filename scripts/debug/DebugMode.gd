extends Node

# Global developer cheat switches. Autoloaded as `DebugMode`.
#
# Everything here is gated behind `enabled`, which is true only in a debug
# build (running from the editor, or an export with debug enabled). In a
# release export `enabled` is false, every toggle reads as off, the Debug
# button on the main menu is hidden, and the F1 overlay never attaches — so
# none of this is reachable by a player.
#
# Call sites check the toggles through the `is_*` helpers so they never have to
# repeat the `enabled` guard. Toggles live for the whole session and are not
# touched by CampaignManager.reset_campaign — a debug session stays set up the
# way it was left.

var enabled: bool = OS.is_debug_build()

# ── World map ─────────────────────────────────────────────────────────────────
# Any node can be deployed to regardless of the squad's current location.
var ignore_reachability: bool = false
# Nodes locked by a LOW-danger defeat stay playable.
var ignore_node_locks: bool = false

# ── Battle flow ───────────────────────────────────────────────────────────────
# Enemy initiative slots come up and immediately pass without running AI.
var skip_enemy_turns: bool = false
# Fog of war is drawn as fully revealed and all enemies stay visible.
var reveal_fog: bool = false

# ── Progression ───────────────────────────────────────────────────────────────
# Every character's full class skill tree is treated as unlocked.
var unlock_all_skills: bool = false
# End-of-battle wound/permadeath resolution is skipped, so testing a loss
# never costs the roster.
var suppress_wound_resolution: bool = false


func is_ignoring_reachability() -> bool:
	return enabled and ignore_reachability


func is_ignoring_node_locks() -> bool:
	return enabled and ignore_node_locks


func is_skipping_enemy_turns() -> bool:
	return enabled and skip_enemy_turns


func is_revealing_fog() -> bool:
	return enabled and reveal_fog


func is_unlocking_all_skills() -> bool:
	return enabled and unlock_all_skills


func is_suppressing_wounds() -> bool:
	return enabled and suppress_wound_resolution


func set_toggle(property: StringName, value: bool) -> void:
	if not enabled:
		return
	set(property, value)


# ── Campaign cheats ───────────────────────────────────────────────────────────
# These mutate CampaignManager directly rather than going through its normal
# progression methods, which is exactly the point.

func heal_all_wounds() -> void:
	if not enabled:
		return
	for character in CampaignManager.roster:
		var status: CharacterStatus = CampaignManager.get_status(character)
		if status == null:
			continue
		status.wound_state = CharacterStatus.WoundState.HEALTHY
		status.days_to_recover = 0


# Puts a permanently dead character back in the active roster as HEALTHY.
# Their CharacterStatus was erased on death, so this rebuilds one from the
# CharacterData's authored level.
func revive(character: CharacterData) -> void:
	if not enabled or character == null:
		return
	CampaignManager.departed.erase(character)
	CampaignManager.recruit_character(character)
	var status: CharacterStatus = CampaignManager.get_status(character)
	if status != null:
		status.wound_state = CharacterStatus.WoundState.HEALTHY
		status.days_to_recover = 0


func grant_skill_points(amount: int) -> void:
	if not enabled:
		return
	for character in CampaignManager.roster:
		var status: CharacterStatus = CampaignManager.get_status(character)
		if status != null:
			status.skill_points = maxi(0, status.skill_points + amount)


func set_level(character: CharacterData, level: int) -> void:
	if not enabled or character == null:
		return
	var status: CharacterStatus = CampaignManager.get_status(character)
	if status != null:
		status.level = maxi(1, level)


func unlock_all_nodes() -> void:
	if not enabled or CampaignManager.state == null:
		return
	CampaignManager.state.locked_node_ids.clear()


func set_day(day: int) -> void:
	if not enabled or CampaignManager.state == null:
		return
	CampaignManager.state.day = maxi(1, day)
