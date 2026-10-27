extends Node2D
class_name BattleMap

const CharacterScript = preload("res://scripts/units/Character.gd")
const CharacterStatusScript = preload("res://scripts/characters/CharacterStatus.gd")
const DangerLevelScript = preload("res://scripts/missions/DangerLevel.gd")
const DeploymentSidebarScript = preload("res://scripts/ui/DeploymentSidebar.gd")
const ReachExitObjectiveScript = preload("res://scripts/missions/ReachExitObjective.gd")

@onready var grid: GridSystem = $GridSystem
@onready var units_root: Node2D = $Units
@onready var highlights_root: Node2D = $Highlights
@onready var terrain_overlay: Node2D = $TerrainOverlay
@onready var action_menu: ActionMenu = $UI/ActionMenu
@onready var skill_menu: SkillMenu = $UI/SkillMenu
@onready var victory_screen: VictoryScreen = $UI/VictoryScreen
@onready var defeat_screen: DefeatScreen = $UI/DefeatScreen
@onready var game_over_screen: Control = $UI/GameOverScreen
@onready var deployment_sidebar = $UI/DeploymentSidebar  # DeploymentSidebar; untyped to avoid class load order issues
@onready var death_sound: AudioStreamPlayer = $DeathSound

@export var highlight_scene: PackedScene
@export var attack_highlight_scene: PackedScene
@export var deployment_highlight_scene: PackedScene
@export var exit_highlight_scene: PackedScene
@export var unit_scene: PackedScene
@export var character_scene: PackedScene
@export var mission: MissionData

@export_group("Action Point Costs")
@export var move_ap_cost: int = 1
@export var attack_ap_cost: int = 1
@export var talk_ap_cost: int = 1
@export var exit_ap_cost: int = 1

enum Phase { IDLE, SELECTED, AWAITING_ACTION, ATTACK_TARGETING, SKILL_PICKING, SKILL_TARGETING, DEPLOYMENT }

var phase: Phase = Phase.IDLE
var selected_unit: Unit = null
var reachable_cells: Array[Vector2i] = []
var attack_target_cells: Array[Vector2i] = []
# Skills the selected unit can use right now (computed in _enter_action_phase).
var _available_skills: Array[Skill] = []
# The skill picked from SkillMenu and awaiting targeting.
var _pending_skill: Skill = null
# Cells the player may click to complete a SKILL_TARGETING action.
var _skill_target_cells: Array[Vector2i] = []
var turn_controller: TurnController
var game_over: bool = false
# Where the selected unit stood before its most recent move. The debug-only
# debug_undo_move restores it and refunds the move's AP, but only while that
# move is the last AP spent — any attack/skill/talk (or deselecting) clears
# _can_undo_move.
var _undo_move_cell: Vector2i
var _can_undo_move: bool = false
var fog_layer: FogLayer
# Roster characters deployed into this battle. Used at end-of-battle to
# determine which characters were downed and should enter the Wounded state.
var _deployed_characters: Array[CharacterData] = []
# Recruitable NPCs whose Talk action was taken this battle. Each survivor is
# added to CampaignManager.roster on victory in _end_battle.
var _recruited_characters: Array[CharacterData] = []
# Characters that left the map through an exit cell (ReachExitObjective).
# They count as surviving for wounds, recruits and the main-character check.
var _exited_characters: Array[CharacterData] = []
var _exited_count: int = 0

# ── DEPLOYMENT phase state ────────────────────────────────────────────────────
# deployment_zone: cells the player may place units into (mirrors
#   mission.player_start_cells; treated as an unordered set, not slots).
# deployment_placements: Unit -> Vector2i for every currently-placed roster
#   unit. Reserve units are absent from this map.
# deployment_selected: the unit waiting to be placed/moved on the next zone
#   click; may be reserve or already-placed.
var deployment_zone: Array[Vector2i] = []
var deployment_placements: Dictionary = {}
var deployment_selected: Unit = null
var _deployment_highlights: Array[Node2D] = []


func _ready() -> void:
	if CampaignManager.next_mission != null:
		mission = CampaignManager.next_mission

	turn_controller = TurnController.new()
	turn_controller.battle = self
	add_child(turn_controller)

	_load_terrain()
	_show_exit_markers()

	for child in units_root.get_children():
		if child is Unit:
			_register_unit(child)
			grid.place_unit(child, child.start_cell)

	_deploy_roster()
	_deploy_enemies()
	_deploy_npcs()

	action_menu.set_costs(move_ap_cost, attack_ap_cost, talk_ap_cost, exit_ap_cost)
	action_menu.move_chosen.connect(_on_move_chosen)
	action_menu.attack_chosen.connect(_on_attack_chosen)
	action_menu.skills_chosen.connect(_on_skills_chosen)
	action_menu.talk_chosen.connect(_on_talk_chosen)
	action_menu.exit_chosen.connect(_on_exit_chosen)
	action_menu.end_turn_chosen.connect(_on_end_turn_chosen)
	skill_menu.skill_chosen.connect(_on_skill_chosen)
	skill_menu.cancelled.connect(_on_skill_cancelled)

	if mission != null and mission.fog_of_war:
		fog_layer = FogLayer.new()
		fog_layer.name = "FogLayer"
		add_child(fog_layer)
		fog_layer.setup(grid)

	deployment_sidebar.character_picked.connect(_on_deployment_character_picked)
	deployment_sidebar.start_pressed.connect(_on_deployment_start_pressed)

	DebugOverlay.attach_battle(self)

	if _has_deployment_choice():
		_begin_deployment()
		refresh_fog()
	else:
		_free_reserve_units()
		_finalize_deployed_characters()
		refresh_fog()
		turn_controller.start_battle()


func _register_unit(unit: Unit) -> void:
	unit.died.connect(_on_unit_died)


func _deploy_roster() -> void:
	deployment_placements.clear()
	if mission == null or character_scene == null:
		return
	var deployable: Array[CharacterData] = _assigned_characters()
	var slots: Array[Vector2i] = mission.player_start_cells
	# All assigned characters become Unit children. Those that fit in the first
	# N slots are pre-placed as a default deployment layout; any extras start
	# in reserve (invisible, not on the grid) and the player can drop them onto
	# the zone during the DEPLOYMENT phase. _deployed_characters is finalized
	# in _finalize_deployed_characters once the player presses Start.
	for i in deployable.size():
		var data: CharacterData = deployable[i]
		var character = character_scene.instantiate()
		character.stats = data.base_stats
		character.faction = Unit.Faction.PLAYER
		character.character_data = data
		character.status = _campaign_status_for(data)
		if i < slots.size():
			character.start_cell = slots[i]
		units_root.add_child(character)
		_register_unit(character)
		if i < slots.size():
			grid.place_unit(character, slots[i])
			character.current_cell = slots[i]
			deployment_placements[character] = slots[i]
		else:
			character.visible = false


func _assigned_characters() -> Array[CharacterData]:
	# Prefer the squad picked in SquadAssignmentScreen. Fall back to the full
	# roster so this scene still runs when launched directly from the editor.
	var assignment: SquadAssignment = CampaignManager.next_assignment
	if assignment != null and not assignment.characters.is_empty():
		return assignment.characters.duplicate()
	return CampaignManager.get_deployable()


func _campaign_status_for(data: CharacterData) -> int:
	var persistent = CampaignManager.get_status(data)
	if persistent == null:
		return CharacterScript.Status.HEALTHY
	match persistent.wound_state:
		CharacterStatusScript.WoundState.WOUNDED:
			return CharacterScript.Status.WOUNDED
		CharacterStatusScript.WoundState.DEAD:
			return CharacterScript.Status.DEAD
		_:
			return CharacterScript.Status.HEALTHY


func _load_terrain() -> void:
	# Terrain scenes use a Node2D root ("TerrainRoot") with two TileMapLayer
	# children: "TerrainLayer" for ground tiles and "ObjectsLayer" for
	# paintable objects. The TileSet custom data layer "tile_type" maps each
	# terrain tile to a TileType resource; "object_type" maps each object tile
	# to an ObjectType resource.
	if mission == null or mission.terrain_scene == null:
		return
	var terrain_root: Node = mission.terrain_scene.instantiate()
	terrain_overlay.add_child(terrain_root)

	var terrain_layer: TileMapLayer
	var objects_layer: TileMapLayer
	if terrain_root is TileMapLayer:
		# Legacy format: root is directly the terrain layer (no objects support).
		terrain_layer = terrain_root as TileMapLayer
	else:
		terrain_layer = terrain_root.get_node_or_null("TerrainLayer") as TileMapLayer
		objects_layer = terrain_root.get_node_or_null("ObjectsLayer") as TileMapLayer

	if terrain_layer == null:
		push_warning("Mission terrain_scene has no TileMapLayer named 'TerrainLayer'.")
		return

	# GridSystem uses this layer for cell <-> world conversion; must be set
	# before any units are placed.
	grid.tile_map_layer = terrain_layer
	for cell in terrain_layer.get_used_cells():
		var data: TileData = terrain_layer.get_cell_tile_data(cell)
		if data == null:
			continue
		var type: TileType = data.get_custom_data("tile_type") as TileType
		if type:
			grid.set_tile_type(cell, type)

	if objects_layer == null:
		return
	for cell in objects_layer.get_used_cells():
		var data: TileData = objects_layer.get_cell_tile_data(cell)
		if data == null:
			continue
		var type: ObjectType = data.get_custom_data("object_type") as ObjectType
		if type:
			grid.set_object(cell, type)


func _deploy_enemies() -> void:
	if mission == null or unit_scene == null:
		return
	for placement in mission.enemy_placements:
		if placement == null or placement.unit_data == null:
			continue
		var enemy: Unit = unit_scene.instantiate() as Unit
		enemy.unit_data = placement.unit_data
		enemy.stats = placement.unit_data.base_stats
		enemy.faction = Unit.Faction.ENEMY
		enemy.start_cell = placement.cell
		units_root.add_child(enemy)
		_register_unit(enemy)
		grid.place_unit(enemy, placement.cell)


# Spawns recruitable NPCs as NEUTRAL Characters. They participate in initiative
# but have no AI so their turn auto-passes. Talk action flips faction to PLAYER.
func _deploy_npcs() -> void:
	if mission == null or character_scene == null:
		return
	for placement in mission.npc_placements:
		if placement == null or placement.character_data == null:
			continue
		var npc = character_scene.instantiate()
		npc.character_data = placement.character_data
		npc.stats = placement.character_data.base_stats
		npc.faction = Unit.Faction.NEUTRAL
		npc.start_cell = placement.cell
		units_root.add_child(npc)
		_register_unit(npc)
		grid.place_unit(npc, placement.cell)


func _on_unit_died(unit: Unit) -> void:
	if turn_controller:
		turn_controller.on_unit_removed(unit)
	grid.remove_unit(unit)
	if unit.stats and unit.stats.death_sound:
		death_sound.stream = unit.stats.death_sound
		death_sound.play()
	if unit == selected_unit:
		_deselect()
	unit.queue_free()
	# Defeat first: the main character going down fails the mission even if
	# the same death would also satisfy the objective.
	_check_defeat()
	_check_victory()


func _check_victory() -> void:
	if game_over:
		return
	if mission == null or mission.objective == null:
		return
	if mission.objective.is_satisfied(self):
		_end_battle(true)


func count_living_enemies() -> int:
	var n: int = 0
	for unit in units_of_faction(Unit.Faction.ENEMY):
		if not unit.is_queued_for_deletion():
			n += 1
	return n


func _check_defeat() -> void:
	if game_over:
		return
	# Mission fails if the main character is downed.
	var main: CharacterData = CampaignManager.get_main_character()
	if main and not _has_living_unit_for(main):
		_end_battle(false)
		return
	# Anyone who got out through an exit means the squad wasn't wiped out.
	if _exited_count > 0:
		return
	# A unit that just queue_free'd is still a child until end of frame —
	# is_queued_for_deletion() filters it out so we count only living players.
	for player in units_of_faction(Unit.Faction.PLAYER):
		if not player.is_queued_for_deletion():
			return
	_end_battle(false)


# Debug hook: ends the battle right now through the normal end-of-battle path
# (recruits, levels, wound resolution, and the matching end screen), so the
# cheat exercises the real code rather than bypassing it.
func debug_end_battle(victorious: bool) -> void:
	if not DebugMode.enabled:
		return
	_end_battle(victorious)


func _end_battle(victorious: bool) -> void:
	if game_over:
		return
	game_over = true
	if turn_controller:
		turn_controller.clear_active_indicators()
	if victorious:
		_commit_recruits()
		_award_levels()
		CampaignManager.sequence_index += 1
	_resolve_wounds()
	# An empty roster after wound resolution is terminal regardless of the
	# mission outcome or its danger level — there is no squad to deploy next.
	if CampaignManager.roster.is_empty():
		game_over_screen.show_game_over()
		return
	if victorious:
		victory_screen.show_victory()
	else:
		_resolve_defeat()


# On a victorious end-of-battle, add every recruited character whose unit is
# still alive to the persistent roster. Recruits downed during the same battle
# are simply not added. The mission's victory_unlocks join unconditionally.
func _commit_recruits() -> void:
	for character in _recruited_characters:
		if _has_living_unit_for(character):
			CampaignManager.recruit_character(character)
	if mission != null:
		for character in mission.victory_unlocks:
			CampaignManager.recruit_character(character)


func _resolve_defeat() -> void:
	# HIGH-danger missions end the campaign outright. LOW-danger missions
	# lock the host node so the squad can keep playing elsewhere.
	var danger: int = DangerLevelScript.Level.LOW
	if mission != null:
		danger = mission.danger_level
	if danger == DangerLevelScript.Level.HIGH:
		game_over_screen.show_game_over()
		return
	if CampaignManager.state != null:
		CampaignManager.lock_node(CampaignManager.state.squad_location)
	defeat_screen.show_defeat()


func _resolve_wounds() -> void:
	if DebugMode.is_suppressing_wounds():
		return
	for character in _deployed_characters:
		if not _has_living_unit_for(character):
			CampaignManager.resolve_downed(character)


# Every character that was on the map at battle start gets one level. Downed
# characters get a level too — wound resolution still runs separately, and
# permadeath erases their status anyway, so the award is moot in that case.
func _award_levels() -> void:
	for character in _deployed_characters:
		CampaignManager.award_level(character)


# Exited characters count as living — they left the map unharmed.
func _has_living_unit_for(character: CharacterData) -> bool:
	if _exited_characters.has(character):
		return true
	for unit in units_of_faction(Unit.Faction.PLAYER):
		if unit is CharacterScript and unit.character_data == character and not unit.is_queued_for_deletion():
			return true
	return false


func units_of_faction(faction: Unit.Faction) -> Array[Unit]:
	var result: Array[Unit] = []
	for child in units_root.get_children():
		if child is Unit and (child as Unit).faction == faction:
			result.append(child)
	return result


func all_units() -> Array[Unit]:
	var result: Array[Unit] = []
	for child in units_root.get_children():
		if child is Unit:
			result.append(child as Unit)
	return result


# ── Input ─────────────────────────────────────────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if game_over:
		return
	if not (event is InputEventMouseButton and event.pressed):
		return

	if event.button_index == MOUSE_BUTTON_RIGHT:
		match phase:
			Phase.SELECTED:
				_cancel_move_targeting()
			Phase.AWAITING_ACTION:
				# The unit keeps whatever AP it has left and stays in the turn
				# queue, so the player can switch to another tied unit.
				_deselect()
			Phase.ATTACK_TARGETING:
				_cancel_attack_targeting()
			Phase.SKILL_TARGETING:
				_cancel_skill_targeting()
			Phase.DEPLOYMENT:
				_clear_deployment_selection()
			# SKILL_PICKING and IDLE: ignore — menus drive.
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return

	var cell: Vector2i = grid.world_to_cell(get_global_mouse_position())

	match phase:
		Phase.IDLE:
			if grid.is_in_bounds(cell):
				_handle_idle_click(cell)
		Phase.SELECTED:
			if grid.is_in_bounds(cell):
				_handle_selected_click(cell)
			else:
				_deselect()
		Phase.AWAITING_ACTION:
			pass  # Locked — the ActionMenu drives the next step.
		Phase.ATTACK_TARGETING:
			if grid.is_in_bounds(cell):
				_handle_attack_target_click(cell)
			else:
				_cancel_attack_targeting()
		Phase.SKILL_PICKING:
			pass  # Locked — SkillMenu drives the next step.
		Phase.SKILL_TARGETING:
			if grid.is_in_bounds(cell):
				_handle_skill_target_click(cell)
			else:
				_cancel_skill_targeting()
		Phase.DEPLOYMENT:
			if grid.is_in_bounds(cell):
				_handle_deployment_click(cell)
			else:
				_clear_deployment_selection()


func _handle_idle_click(cell: Vector2i) -> void:
	var unit_at_cell: Unit = grid.get_unit_at(cell) as Unit
	if unit_at_cell and _can_select(unit_at_cell):
		_select(unit_at_cell)


func _handle_selected_click(cell: Vector2i) -> void:
	var unit_at_cell: Unit = grid.get_unit_at(cell) as Unit
	if unit_at_cell and unit_at_cell != selected_unit and _can_select(unit_at_cell):
		_deselect()
		_select(unit_at_cell)
	elif cell in reachable_cells:
		_move_selected_to(cell)
	else:
		_cancel_move_targeting()


func _cancel_move_targeting() -> void:
	# Returns to the action menu without spending AP.
	_clear_highlights()
	_enter_action_phase()


func _can_select(unit: Unit) -> bool:
	return unit.faction == Unit.Faction.PLAYER and turn_controller.can_act(unit)


func _handle_attack_target_click(cell: Vector2i) -> void:
	if cell in attack_target_cells:
		var target: Unit = grid.get_unit_at(cell) as Unit
		if target and target.faction != selected_unit.faction:
			var unit: Unit = _spend_selected_ap(attack_ap_cost)
			CombatCalculator.apply_attack(unit, target)
			_after_ap_spent(unit)
			return
	_cancel_attack_targeting()


func _cancel_attack_targeting() -> void:
	# Returns to the action menu without spending AP.
	_clear_highlights()
	_enter_action_phase()


# Spends one move's AP and relocates the selected unit. Fog refreshes right
# away (in _after_ap_spent) so the player can act on what the move revealed.
func _move_selected_to(cell: Vector2i) -> void:
	_undo_move_cell = selected_unit.current_cell
	grid.move_unit(selected_unit, cell)
	selected_unit.current_cell = cell
	selected_unit.spend_ap(move_ap_cost)
	_can_undo_move = true
	_after_ap_spent(selected_unit)


# Charges the selected unit for an action that can't be undone. Returns the
# unit so callers keep a handle even if the action kills it and _deselect runs.
func _spend_selected_ap(cost: int) -> Unit:
	var unit: Unit = selected_unit
	unit.spend_ap(cost)
	_can_undo_move = false
	return unit


# Shared tail of every AP-spending action: ends the unit's turn once it's out
# of AP (or died mid-action, e.g. to a counter-attack), otherwise reopens the
# action menu so it can keep acting.
func _after_ap_spent(unit: Unit) -> void:
	if game_over:
		return
	if unit.is_queued_for_deletion() or unit.current_ap <= 0:
		_finish_unit_action(unit)
		return
	_clear_highlights()
	refresh_fog()
	_enter_action_phase()


# ── Phases ────────────────────────────────────────────────────────────────────

func _select(unit: Unit) -> void:
	selected_unit = unit
	unit.set_highlighted(true)
	_enter_action_phase()


# Shows the move range (entered via the Move button). Clicking a blue cell
# spends move_ap_cost; clicking anywhere else, or right-clicking, cancels
# back to the action menu for free.
func _begin_move_targeting() -> void:
	phase = Phase.SELECTED
	reachable_cells = grid.get_reachable_cells(selected_unit.current_cell, selected_unit.get_move())
	_show_highlights(reachable_cells, highlight_scene)


func _deselect() -> void:
	if selected_unit:
		selected_unit.set_highlighted(false)
	selected_unit = null
	phase = Phase.IDLE
	reachable_cells = []
	attack_target_cells = []
	_available_skills = []
	_pending_skill = null
	_skill_target_cells = []
	_can_undo_move = false
	_clear_highlights()
	action_menu.hide_menu()
	skill_menu.hide_menu()


func _enter_action_phase() -> void:
	phase = Phase.AWAITING_ACTION
	attack_target_cells = _adjacent_enemy_cells(selected_unit)
	var can_talk: bool = _adjacent_recruitable_npc(selected_unit) != null
	var can_exit: bool = _exit_cells().has(selected_unit.current_cell)
	_available_skills = _skills_for(selected_unit)
	_position_menu_near_unit(action_menu, selected_unit)
	action_menu.show_menu(
		selected_unit.current_ap,
		selected_unit.get_max_ap(),
		not attack_target_cells.is_empty(),
		can_talk,
		not _available_skills.is_empty(),
		can_exit,
	)


# Unlocked class skills for a unit, or empty if it has no character_data
# (enemies, NPCs, units without a class). Read from CampaignManager so unlocks
# made on the WorldMap take effect immediately.
func _skills_for(unit: Unit) -> Array[Skill]:
	if not (unit is CharacterScript):
		return []
	var data: CharacterData = (unit as CharacterScript).character_data
	if data == null:
		return []
	return CampaignManager.get_unlocked_skills(data)


func _position_menu_near_unit(menu: Control, unit: Unit) -> void:
	# Anchor the menu's top-left at the unit's top-right corner.
	# Convert the world-space anchor point to screen-space (accounts for camera pan/zoom).
	var unit_top_right_world: Vector2 = unit.position + Vector2(32, -64)
	var screen_pos: Vector2 = get_viewport().canvas_transform * unit_top_right_world
	menu.global_position = screen_pos


func _on_move_chosen() -> void:
	_begin_move_targeting()


func _on_attack_chosen() -> void:
	phase = Phase.ATTACK_TARGETING
	# Paint the whole adjacent reach, but clicks still confirm only on
	# attack_target_cells (cells with an enemy) — see _handle_attack_target_click.
	_show_highlights(_adjacent_cells(selected_unit), attack_highlight_scene)


func _on_skills_chosen() -> void:
	phase = Phase.SKILL_PICKING
	_position_menu_near_unit(skill_menu, selected_unit)
	skill_menu.show_menu(_available_skills, selected_unit.current_ap)


func _on_skill_chosen(skill: Skill) -> void:
	_pending_skill = skill
	if skill.target_strategy == null:
		push_warning("Skill '%s' has no target_strategy." % skill.display_name)
		_on_skill_cancelled()
		return
	if not selected_unit.can_afford(skill.ap_cost):
		_on_skill_cancelled()
		return
	if not skill.target_strategy.requires_target_click():
		var unit: Unit = _spend_selected_ap(skill.ap_cost)
		skill.cast(unit, Vector2i.ZERO, self)
		_after_ap_spent(unit)
		return
	_skill_target_cells = skill.target_strategy.get_valid_target_cells(selected_unit, self)
	if _skill_target_cells.is_empty():
		# No valid target — bounce back to the action menu rather than
		# dead-ending in SKILL_TARGETING with nothing clickable.
		_on_skill_cancelled()
		return
	phase = Phase.SKILL_TARGETING
	# Paint the full reach (every in-range cell), but clicks still confirm only
	# on _skill_target_cells — see _handle_skill_target_click.
	var highlight_cells: Array[Vector2i] = skill.target_strategy.get_highlight_cells(selected_unit, self)
	_show_highlights(highlight_cells, attack_highlight_scene)


func _on_skill_cancelled() -> void:
	_pending_skill = null
	_skill_target_cells = []
	_clear_highlights()
	_enter_action_phase()


func _handle_skill_target_click(cell: Vector2i) -> void:
	if _pending_skill == null or not (cell in _skill_target_cells):
		_cancel_skill_targeting()
		return
	var skill: Skill = _pending_skill
	_pending_skill = null
	var unit: Unit = _spend_selected_ap(skill.ap_cost)
	skill.cast(unit, cell, self)
	_after_ap_spent(unit)


func _cancel_skill_targeting() -> void:
	_on_skill_cancelled()


func _on_talk_chosen() -> void:
	var npc = _adjacent_recruitable_npc(selected_unit)
	if npc == null:
		# Defensive: action menu shouldn't have shown Talk if there's no NPC.
		_enter_action_phase()
		return
	var unit: Unit = _spend_selected_ap(talk_ap_cost)
	npc.faction = Unit.Faction.PLAYER
	if not _recruited_characters.has(npc.character_data):
		_recruited_characters.append(npc.character_data)
	_after_ap_spent(unit)


func _on_exit_chosen() -> void:
	if not _exit_cells().has(selected_unit.current_cell):
		# Defensive: action menu shouldn't have shown Exit off an exit cell.
		_enter_action_phase()
		return
	var unit: Unit = _spend_selected_ap(exit_ap_cost)
	_exit_unit(unit)


# Takes a unit off the map without killing it: it leaves the grid and the turn
# order, can't be hurt again, and counts as surviving at end-of-battle.
func _exit_unit(unit: Unit) -> void:
	_deselect()
	grid.remove_unit(unit)
	turn_controller.on_unit_removed(unit)
	unit.set_active_turn(false)
	_exited_count += 1
	if unit is CharacterScript and (unit as CharacterScript).character_data != null:
		_exited_characters.append((unit as CharacterScript).character_data)
	unit.queue_free()
	_check_victory()
	_check_defeat()
	if game_over:
		return
	# The unit is already off the queue; this just advances to whoever is next.
	turn_controller.end_unit_turn(unit)
	refresh_fog()


func exited_unit_count() -> int:
	return _exited_count


func _on_end_turn_chosen() -> void:
	_finish_unit_action(selected_unit)


# Debug hook: reverts the selected unit's most recent move, refunds its AP,
# and reopens move targeting so a different destination can be picked. Works
# from any in-turn phase (menu open, mid-targeting) as long as nothing else
# has spent AP since the move.
func debug_undo_move() -> void:
	if not DebugMode.enabled or selected_unit == null or not _can_undo_move:
		return
	action_menu.hide_menu()
	skill_menu.hide_menu()
	_pending_skill = null
	_skill_target_cells = []
	grid.move_unit(selected_unit, _undo_move_cell)
	selected_unit.current_cell = _undo_move_cell
	selected_unit.refund_ap(move_ap_cost)
	_can_undo_move = false
	refresh_fog()
	_begin_move_targeting()


func refresh_fog() -> void:
	if DebugMode.is_revealing_fog():
		_reveal_all_fog()
		return
	if fog_layer == null:
		for enemy in units_of_faction(Unit.Faction.ENEMY):
			enemy.visible = true
		return
	var player_units: Array[Unit] = units_of_faction(Unit.Faction.PLAYER)
	# During deployment, reserve characters exist as children but have no grid
	# position yet — they sit at world (0,0) and would seed fake vision around
	# that corner. Filter them out so fog reflects only the placed squad.
	if phase == Phase.DEPLOYMENT:
		var placed_only: Array[Unit] = []
		for unit in player_units:
			if deployment_placements.has(unit):
				placed_only.append(unit)
		player_units = placed_only
	var visible_cells: Array[Vector2i] = grid.get_visible_cells(player_units)
	fog_layer.refresh(visible_cells)
	var visible_set: Dictionary = {}
	for cell in visible_cells:
		visible_set[cell] = true
	for enemy in units_of_faction(Unit.Faction.ENEMY):
		enemy.visible = visible_set.has(enemy.current_cell)


# Debug hook: clears the fog overlay and unhides every enemy, regardless of
# player vision. Toggling the cheat back off and calling refresh_fog again
# restores normal vision.
func _reveal_all_fog() -> void:
	if fog_layer != null:
		var all_cells: Array[Vector2i] = []
		for y in GridSystem.MAP_HEIGHT:
			for x in GridSystem.MAP_WIDTH:
				all_cells.append(Vector2i(x, y))
		fog_layer.refresh(all_cells)
	for enemy in units_of_faction(Unit.Faction.ENEMY):
		enemy.visible = true


func _finish_unit_action(unit: Unit) -> void:
	_deselect()
	turn_controller.end_unit_turn(unit)
	refresh_fog()


# ── Deployment phase ──────────────────────────────────────────────────────────

# True when there is at least one roster character AND at least one zone cell.
# Otherwise we skip deployment entirely and go straight into battle (keeps the
# scene playable when launched from the editor with sparse mission data).
func _has_deployment_choice() -> bool:
	if mission == null or mission.player_start_cells.is_empty():
		return false
	for child in units_root.get_children():
		if child is CharacterScript and (child as Unit).faction == Unit.Faction.PLAYER:
			return true
	return false


func _begin_deployment() -> void:
	phase = Phase.DEPLOYMENT
	deployment_zone = mission.player_start_cells.duplicate()
	_show_deployment_highlights()
	var assigned_units: Array[Unit] = _assigned_player_units()
	deployment_sidebar.setup(assigned_units)
	deployment_sidebar.refresh(deployment_placements)


func _finish_deployment() -> void:
	_clear_deployment_selection()
	_clear_deployment_highlights()
	deployment_sidebar.hide()
	_free_reserve_units()
	_finalize_deployed_characters()
	phase = Phase.IDLE
	refresh_fog()
	turn_controller.start_battle()


# Reserve characters never went onto the grid; remove them so they don't
# linger as ghosts or get picked up by turn order / fog logic.
func _free_reserve_units() -> void:
	var to_free: Array[Unit] = []
	for child in units_root.get_children():
		if not (child is CharacterScript):
			continue
		var unit: Unit = child as Unit
		if unit.faction != Unit.Faction.PLAYER:
			continue
		if not deployment_placements.has(unit):
			to_free.append(unit)
	for unit in to_free:
		unit.queue_free()


# Source of truth for end-of-battle wound resolution: whoever was actually on
# the map when the player pressed Start.
func _finalize_deployed_characters() -> void:
	_deployed_characters.clear()
	for unit in deployment_placements.keys():
		if unit is CharacterScript and (unit as CharacterScript).character_data != null:
			_deployed_characters.append((unit as CharacterScript).character_data)


func _assigned_player_units() -> Array[Unit]:
	var result: Array[Unit] = []
	for child in units_root.get_children():
		if child is CharacterScript and (child as Unit).faction == Unit.Faction.PLAYER:
			result.append(child as Unit)
	return result


func _show_deployment_highlights() -> void:
	_clear_deployment_highlights()
	if deployment_highlight_scene == null:
		return
	for cell in deployment_zone:
		var hl: Node2D = deployment_highlight_scene.instantiate()
		highlights_root.add_child(hl)
		hl.position = grid.cell_to_world(cell)
		_deployment_highlights.append(hl)


func _clear_deployment_highlights() -> void:
	for hl in _deployment_highlights:
		if is_instance_valid(hl):
			hl.queue_free()
	_deployment_highlights.clear()


func _on_deployment_character_picked(unit: Unit) -> void:
	if phase != Phase.DEPLOYMENT:
		return
	_set_deployment_selected(unit)


func _on_deployment_start_pressed() -> void:
	if phase != Phase.DEPLOYMENT:
		return
	if deployment_placements.is_empty():
		return
	_finish_deployment()


func _set_deployment_selected(unit: Unit) -> void:
	if deployment_selected != null and deployment_selected != unit:
		deployment_selected.set_highlighted(false)
	deployment_selected = unit
	if unit != null and deployment_placements.has(unit):
		unit.set_highlighted(true)
	deployment_sidebar.set_selected(unit)


func _clear_deployment_selection() -> void:
	if deployment_selected != null:
		deployment_selected.set_highlighted(false)
	deployment_selected = null
	deployment_sidebar.set_selected(null)


# Placement rules:
#   No selection + click placed unit  → select that unit.
#   Selection + click own cell        → just deselect.
#   Selection placed + click empty    → move selected from old cell to new.
#   Selection placed + click other    → swap the two.
#   Selection reserve + click empty   → place reserve unit there.
#   Selection reserve + click other   → bumped occupant goes to reserve.
# Clicking outside the deployment zone clears the selection.
func _handle_deployment_click(cell: Vector2i) -> void:
	if not (cell in deployment_zone):
		_clear_deployment_selection()
		return
	var occupant: Unit = grid.get_unit_at(cell) as Unit
	if deployment_selected == null:
		if occupant != null and deployment_placements.has(occupant):
			_set_deployment_selected(occupant)
		return
	var selected: Unit = deployment_selected
	if occupant == selected:
		_clear_deployment_selection()
		return
	# Defensive: ignore non-roster occupants standing in the zone.
	if occupant != null and not deployment_placements.has(occupant):
		return
	if deployment_placements.has(selected):
		var from_cell: Vector2i = deployment_placements[selected]
		grid.remove_unit(selected)
		if occupant != null:
			grid.remove_unit(occupant)
			grid.place_unit(occupant, from_cell)
			occupant.current_cell = from_cell
			deployment_placements[occupant] = from_cell
		grid.place_unit(selected, cell)
		selected.current_cell = cell
		deployment_placements[selected] = cell
	else:
		if occupant != null:
			grid.remove_unit(occupant)
			occupant.visible = false
			deployment_placements.erase(occupant)
		grid.place_unit(selected, cell)
		selected.current_cell = cell
		selected.visible = true
		deployment_placements[selected] = cell
	_clear_deployment_selection()
	deployment_sidebar.refresh(deployment_placements)
	refresh_fog()


# ── Spawning ──────────────────────────────────────────────────────────────────

func spawn_enemy(data: UnitData) -> void:
	if data == null:
		return
	var candidates: Array[Vector2i] = []
	for y in GridSystem.MAP_HEIGHT:
		for x in GridSystem.MAP_WIDTH:
			var c := Vector2i(x, y)
			if grid.is_walkable(c):
				candidates.append(c)
	if candidates.is_empty():
		return
	candidates.shuffle()
	var cell: Vector2i = candidates[0]
	var enemy: Unit = unit_scene.instantiate() as Unit
	enemy.unit_data = data
	enemy.stats = data.base_stats
	enemy.faction = Unit.Faction.ENEMY
	enemy.start_cell = cell
	units_root.add_child(enemy)
	_register_unit(enemy)
	grid.place_unit(enemy, cell)
	if turn_controller:
		turn_controller.on_unit_spawned(enemy)
	refresh_fog()


# ── Helpers ───────────────────────────────────────────────────────────────────

# Exit cells come from the mission's objective; empty unless it's a
# ReachExitObjective.
func _exit_cells() -> Array[Vector2i]:
	if mission != null and mission.objective is ReachExitObjectiveScript:
		return mission.objective.exit_cells
	return []


# Persistent markers on every exit cell. Parented under TerrainOverlay rather
# than Highlights, which is wiped whenever a targeting overlay is cleared.
func _show_exit_markers() -> void:
	if exit_highlight_scene == null:
		return
	for cell in _exit_cells():
		var marker: Node2D = exit_highlight_scene.instantiate()
		terrain_overlay.add_child(marker)
		marker.position = grid.cell_to_world(cell)


# Every in-bounds 4-neighbour cell, regardless of occupant. Used to paint the
# attack overlay across the whole reach during ATTACK_TARGETING.
func _adjacent_cells(unit: Unit) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var offsets: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)
	]
	for offset in offsets:
		var neighbor: Vector2i = unit.current_cell + offset
		if grid.is_in_bounds(neighbor):
			cells.append(neighbor)
	return cells


func _adjacent_enemy_cells(unit: Unit) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for neighbor in _adjacent_cells(unit):
		var occupant: Unit = grid.get_unit_at(neighbor) as Unit
		if occupant and occupant.faction != unit.faction:
			cells.append(neighbor)
	return cells


# Returns the first 4-adjacent NEUTRAL Character with character_data set, or
# null. Used to gate the Talk action in _enter_action_phase.
func _adjacent_recruitable_npc(unit: Unit) -> CharacterScript:
	var offsets: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)
	]
	for offset in offsets:
		var neighbor: Vector2i = unit.current_cell + offset
		if not grid.is_in_bounds(neighbor):
			continue
		var occupant = grid.get_unit_at(neighbor)
		if occupant is CharacterScript \
				and occupant.faction == Unit.Faction.NEUTRAL \
				and occupant.character_data != null:
			return occupant
	return null


func _show_highlights(cells: Array[Vector2i], scene: PackedScene) -> void:
	_clear_highlights()
	if scene == null:
		return
	for cell in cells:
		var hl: Node2D = scene.instantiate()
		highlights_root.add_child(hl)
		hl.position = grid.cell_to_world(cell)


func _clear_highlights() -> void:
	for child in highlights_root.get_children():
		child.queue_free()
