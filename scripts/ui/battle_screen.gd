class_name BattleScreen
extends Node2D
## Runs a battle on screen: takes the player's input, plays back what the rules
## report, and plays the enemy's turns.

signal _dialog_answered(index: int)

enum Mode { BUSY, BROWSE, CHOOSE_CELL, CHOOSE_MOVE, CHOOSE_TARGET }

const PHASE_NAMES := {
	Battle.Phase.PLAYER: "Player Phase",
	Battle.Phase.ENEMY: "Enemy Phase",
	Battle.Phase.OTHER: "Other Phase",
}
const PHASE_COLORS := {
	Battle.Phase.PLAYER: Color(0.16, 0.32, 0.62, 0.92),
	Battle.Phase.ENEMY: Color(0.6, 0.18, 0.18, 0.92),
	Battle.Phase.OTHER: Color(0.2, 0.42, 0.24, 0.92),
}
const KIND_NAMES := {
	Move.Kind.PHYSICAL: "Physical",
	Move.Kind.MAGICAL: "Magical",
	Move.Kind.HEAL: "Heal",
	Move.Kind.SHIELD: "Shield",
	Move.Kind.WEAKEN: "Weaken",
	Move.Kind.REVIVE: "Revive",
}

## Off plays moves on the board instead. Kept while the game is open.
static var scenes_on := true

@export var map: BattleMap
## Used instead of the map above until the player has won it.
@export var prologue_map: BattleMap
@export var tuning: BattleTuning

var battle: Battle
var team: PlayerTeam
var mode := Mode.BUSY

var _views: Dictionary[Creature, CreatureView] = {}
var _selected: Creature
var _selected_start: Vector2i
var _cells: Array[Vector2i] = []
var _move: Move
var _targets: Array[Creature] = []

@onready var _board: BattleBoard = %Board


func _ready() -> void:
	# Read again for every battle, so leaving early or starting over undoes it.
	team = PlayerTeam.load_saved()
	if team == null:
		team = PlayerTeam.starting(map)
	elif _in_prologue():
		map = prologue_map
	battle = Battle.new(map, tuning, team.fighting)
	_board.map = map
	$Backdrop.texture = map.backdrop
	for creature in battle.creatures:
		var view := CreatureView.new(creature)
		_views[creature] = view
		%Creatures.add_child(view)
	_board.cursor = battle.on_side(Creature.Team.PLAYER)[0].cell
	_show_info(battle.on_side(Creature.Team.PLAYER)[0])
	if map.opening_message != "":
		await _ask(map.opening_message, ["Begin"])
	await _show_phase()
	_browse()


func _in_prologue() -> bool:
	return team.chapter == PlayerTeam.PROLOGUE_BATTLE


# --- Input ---

func _unhandled_input(event: InputEvent) -> void:
	if mode == Mode.BUSY:
		return
	if event is InputEventMouseMotion:
		_point_at(_board.cell_of(event))
	elif event is InputEventMouseButton and event.pressed:
		_click(event)
	elif event.is_action_pressed("ui_accept"):
		_confirm()
	elif event.is_action_pressed("ui_cancel"):
		_cancel()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_E and mode == Mode.BROWSE:
		_end_player_phase()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_B and mode == Mode.BROWSE:
		_toggle_scenes()
	else:
		_steer(event)


func _click(event: InputEventMouseButton) -> void:
	var cell := _board.cell_of(event)
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_cancel()
	elif event.button_index == MOUSE_BUTTON_LEFT and map.contains(cell):
		if mode == Mode.CHOOSE_TARGET and not _is_target(cell):
			return  # A stray click must not hit the last target pointed at.
		_point_at(cell)
		_confirm()


func _steer(event: InputEvent) -> void:
	var directions := {"ui_up": Vector2i.UP, "ui_down": Vector2i.DOWN,
			"ui_left": Vector2i.LEFT, "ui_right": Vector2i.RIGHT}
	for action: String in directions:
		if not event.is_action_pressed(action, true):
			continue
		var step: Vector2i = directions[action]
		if mode == Mode.CHOOSE_TARGET:
			# The arrow keys go through the targets one by one.
			var current := _targets.find(battle.creature_at(_board.cursor))
			var next := posmod(current + step.x + step.y, _targets.size())
			_point_at(_targets[next].cell)
		else:
			_point_at(_board.cursor + step)


func _point_at(cell: Vector2i) -> void:
	if not map.contains(cell) or cell == _board.cursor or mode == Mode.CHOOSE_MOVE:
		return
	if mode == Mode.CHOOSE_TARGET and not _is_target(cell):
		return
	_board.cursor = cell
	_describe_cursor()


func _is_target(cell: Vector2i) -> bool:
	return battle.creature_at(cell) in _targets


func _confirm() -> void:
	var cell := _board.cursor
	var creature := battle.creature_at(cell)
	match mode:
		Mode.BROWSE:
			if creature == null or creature.is_down():
				_board.highlights = {}
			elif creature.side == Creature.Team.PLAYER and creature.can_act():
				_select(creature)
			else:
				_show_reach(creature)
		Mode.CHOOSE_CELL:
			if cell in _cells:
				_walk_selected_to(cell)
			elif creature and creature.side == Creature.Team.PLAYER and creature.can_act():
				_select(creature)
			else:
				_browse()
		Mode.CHOOSE_TARGET:
			_act(_move, creature)


func _cancel() -> void:
	match mode:
		Mode.BROWSE:
			_board.highlights = {}
		Mode.CHOOSE_CELL:
			_browse()
		Mode.CHOOSE_MOVE:
			# Take back the walk.
			_selected.cell = _selected_start
			_views[_selected].position = BattleBoard.center_of(_selected_start)
			_board.cursor = _selected_start
			_select(_selected)
		Mode.CHOOSE_TARGET:
			_board.cursor = _selected.cell
			_open_move_menu()


# --- The steps of a player's turn ---

func _browse() -> void:
	mode = Mode.BROWSE
	_selected = null
	_show_matchups(null)
	_board.highlights = {}
	_clear_menu()
	_add_menu_button("End turn (E)", _end_player_phase).focus_mode = Control.FOCUS_NONE
	var scenes := "On" if scenes_on else "Off"
	_add_menu_button("Battle scenes: %s (B)" % scenes, _toggle_scenes).focus_mode = Control.FOCUS_NONE
	_add_menu_button("Leave battle", _go_to_title).focus_mode = Control.FOCUS_NONE
	_describe_cursor()


func _toggle_scenes() -> void:
	scenes_on = not scenes_on
	_browse()


func _select(creature: Creature) -> void:
	mode = Mode.CHOOSE_CELL
	_selected = creature
	_selected_start = creature.cell
	_show_matchups(null)
	_clear_menu()
	_cells = battle.reachable_cells(creature)
	_show_reach(creature)
	_describe_cursor()


## Blue where a creature can move, red where it could attack after moving.
func _show_reach(creature: Creature) -> void:
	var colors: Dictionary[Vector2i, Color] = {}
	var cells := battle.reachable_cells(creature)
	for y in map.size().y:
		for x in map.size().x:
			var target := Vector2i(x, y)
			if map.terrain_at(target).passable and _could_attack(creature, cells, target):
				colors[target] = BattleBoard.ATTACK_COLOR
	for cell in cells:
		colors[cell] = BattleBoard.MOVE_COLOR
	_board.highlights = colors


func _could_attack(creature: Creature, from_cells: Array[Vector2i], target: Vector2i) -> bool:
	for move in creature.moves:
		if move.is_attack():
			for cell in from_cells:
				if move.reaches(Creature.grid_distance(cell, target)):
					return true
	return false


func _walk_selected_to(cell: Vector2i) -> void:
	mode = Mode.BUSY
	var path := battle.path_to(_selected, cell)
	_board.highlights = {}
	await _views[_selected].walk(path)
	_selected.cell = cell
	_open_move_menu()


func _open_move_menu() -> void:
	mode = Mode.CHOOSE_MOVE
	_board.highlights = {}
	_clear_menu()
	for move in _selected.moves:
		var button := _add_menu_button(move.display_name, _choose_move.bind(move), _describe_move(move))
		button.icon = move.type.icon
		button.expand_icon = true
		button.focus_entered.connect(_show_matchups.bind(move))
		button.mouse_entered.connect(_show_matchups.bind(move))
		button.disabled = battle.valid_targets(_selected, move).is_empty()
		if button.disabled:
			button.focus_mode = Control.FOCUS_NONE
	for button: Button in [_add_menu_button("Wait", _wait, "End this creature's turn here."),
			_add_menu_button("Back", _cancel, "Return to where it started.")]:
		button.focus_entered.connect(_show_matchups.bind(null))
		button.mouse_entered.connect(_show_matchups.bind(null))
	_show_info(_selected)
	_focus_first(%Menu)


func _choose_move(move: Move) -> void:
	mode = Mode.CHOOSE_TARGET
	_move = move
	_targets = battle.valid_targets(_selected, move)
	_clear_menu()
	_add_menu_button("Back", _cancel).focus_mode = Control.FOCUS_NONE
	var colors: Dictionary[Vector2i, Color] = {}
	for target in _targets:
		colors[target.cell] = (BattleBoard.ATTACK_COLOR if move.targets_enemies()
				else BattleBoard.HELP_COLOR)
	_board.highlights = colors
	_board.cursor = _targets[0].cell
	_show_matchups(move)
	_describe_cursor()


## Marks the enemies in reach that the move is strong or weak against. Null
## clears the marks.
func _show_matchups(move: Move) -> void:
	var targets: Array[Creature] = []
	if move and move.is_attack():
		targets = battle.valid_targets(_selected, move)
	for creature in _views:
		var matchup := CreatureView.Matchup.NONE
		if creature in targets:
			var multiplier := battle.type_multiplier(move, creature)
			if multiplier > 1.0:
				matchup = CreatureView.Matchup.STRONG
			elif multiplier < 1.0:
				matchup = CreatureView.Matchup.WEAK
		_views[creature].matchup = matchup
		_views[creature].at_risk = 0


func _wait() -> void:
	_show_matchups(null)
	battle.wait(_selected)
	_views[_selected].update_look()
	_after_player_action()


func _act(move: Move, target: Creature) -> void:
	mode = Mode.BUSY
	_show_matchups(null)
	_board.highlights = {}
	_clear_menu()
	await _play(battle.use_move(_selected, move, target))
	_after_player_action()


func _after_player_action() -> void:
	if battle.outcome() != Battle.Outcome.ONGOING:
		_finish()
	elif battle.side_has_moves_left(Creature.Team.PLAYER):
		_browse()
	else:
		_end_player_phase()


# --- Phases ---

func _end_player_phase() -> void:
	mode = Mode.BUSY
	_board.highlights = {}
	_clear_menu()

	battle.start_next_phase()
	await _show_phase()
	for enemy in battle.on_side(Creature.Team.ENEMY):
		if enemy.can_act():
			await _play_enemy_turn(enemy)
		if battle.outcome() != Battle.Outcome.ONGOING:
			_finish()
			return

	var terrain_events := battle.start_next_phase()
	await _show_phase()
	await _play(terrain_events)

	battle.start_next_phase()
	await _show_phase()
	_browse()


func _play_enemy_turn(enemy: Creature) -> void:
	var action := BattleAI.choose_action(battle, enemy)
	_board.cursor = enemy.cell
	_show_info(enemy)
	await _pause(0.25)
	await _views[enemy].walk(battle.path_to(enemy, action["cell"]))
	enemy.cell = action["cell"]
	_board.cursor = enemy.cell
	if action["move"]:
		await _play(battle.use_move(enemy, action["move"], action["target"]))
	else:
		battle.wait(enemy)
		_views[enemy].update_look()
	await _pause(0.2)


func _show_phase() -> void:
	# Terrain has already acted by now, so its events still have to be played:
	# only the looks that depend on whose turn it is change here.
	for view: CreatureView in _views.values():
		view.shield = view.creature.shield
		view.update_look()
	_board.round_number = battle.round_number
	%Status.text = "Round %d - %s" % [battle.round_number, PHASE_NAMES[battle.phase]]
	%Message.text = ""
	%Banner.text = PHASE_NAMES[battle.phase]
	var strip := StyleBoxFlat.new()
	strip.bg_color = PHASE_COLORS[battle.phase]
	%Banner.add_theme_stylebox_override("normal", strip)
	%Banner.show()
	await _pause(0.8)
	%Banner.hide()


func _finish() -> void:
	mode = Mode.BUSY
	_clear_menu()
	var won := battle.outcome() == Battle.Outcome.VICTORY
	var in_prologue := _in_prologue()
	if won:
		%Message.text = "The battle is won! Everyone still standing gains experience."
		await _play(battle.award_map_experience())
		if in_prologue:
			team.chapter = PlayerTeam.PROLOGUE_ENDING
	# Experience from a lost battle is kept too.
	var saved := team.save()
	var text := "Victory!" if won else "Defeat\nNone of your creatures can act."
	for creature in battle.on_side(Creature.Team.PLAYER):
		text += "\n%s  Lv %d  EXP %d" % [creature.display_name(), creature.level, creature.experience]
	if won:
		var recruits := battle.roll_recruits()
		if recruits.is_empty() and map.enemy_creatures.any(
				func(e: CreaturePlacement) -> bool: return e.can_join):
			text += "\n\nNo wild creature asked to join this time."
		await _ask(text, ["Continue"])
		for wild in recruits:
			await _offer_to_join(wild)
		saved = team.save()
	if not saved:
		await _ask("Your team could not be saved.\nCheck that your disk is not full.", ["Continue"])
	if won:
		get_tree().change_scene_to_file(team.next_scene())
		return
	var options: Array[String] = ["Try again", "Title screen"]
	if not in_prologue:
		options.append("Choose your team")
	match await _ask(text, options):
		0: get_tree().reload_current_scene()
		1: _go_to_title()
		2: get_tree().change_scene_to_file("res://scenes/team.tscn")


func _offer_to_join(wild: Creature) -> void:
	%DialogPicture.texture = wild.species.picture("idle")
	%DialogPicture.show()
	_show_info(wild)
	var creature_name := wild.display_name()
	var answer := await _ask("%s wants to join you!\n%s, level %d" % [
			creature_name, wild.species.type.display_name, wild.level],
			["Welcome %s" % creature_name, "Not this time"])
	if answer == 0:
		var fights := team.add(wild)
		await _ask("%s joined you!\n%s" % [creature_name, "It will fight in your next battle." if fights
				else "Your team is full, so swap it in on the next screen."], ["Continue"])
	%DialogPicture.hide()


func _go_to_title() -> void:
	get_tree().change_scene_to_file("res://scenes/title.tscn")


# --- Playing back events ---

func _play(events: Array[Dictionary]) -> void:
	# A move aimed at another creature opens a cutscene. The rest, such as
	# experience, always plays on the board.
	if scenes_on and not events.is_empty() and events[0].has("user") and events[0]["user"] != events[0]["target"]:
		var scene_events := events.filter(func(e: Dictionary) -> bool: return e["type"] in Engagement.EVENT_TYPES)
		await _play_scene(scene_events)
		events = events.filter(func(e: Dictionary) -> bool: return e["type"] not in Engagement.EVENT_TYPES)
	for event in events:
		await _play_event(event)
	for view: CreatureView in _views.values():
		view.refresh()


func _play_scene(events: Array[Dictionary]) -> void:
	var seen := {}
	for creature: Creature in [events[0]["user"], events[0]["target"]]:
		seen[creature] = {"hp": _views[creature].hit_points, "max": _views[creature].max_hit_points}
	await _pause(0.2)
	await %Engagement.play(events, map.backdrop, seen)
	for event in events:
		var view := _views[event["target"]]
		view.hit_points = event.get("hit_points", view.hit_points)
		view.shield = event.get("shield", view.shield)
		view.update_look()


func _play_event(event: Dictionary) -> void:
	var target: Creature = event["target"]
	var view := _views[target]
	match event["type"]:
		"attack", "support":
			var user: Creature = event["user"]
			%Message.text = "%s uses %s!" % [user.display_name(), event["move"].display_name]
			await _pause(0.3)
			await _views[user].lunge_at(view.position)
		"miss":
			await _float_text(target, "Miss", Color.LIGHT_GRAY)
		"damage":
			view.hit_points = event["hit_points"]
			view.shield = event["shield"]
			view.flash(Color(1.0, 0.45, 0.4))
			view.queue_redraw()
			var text := str(event["amount"])
			if event["critical"]:
				text = "Critical! " + text
			if event["absorbed"] > 0:
				text += " (%d blocked)" % event["absorbed"]
			if event["type_multiplier"] != 1.0:
				text += " Strong hit!" if event["type_multiplier"] > 1.0 else " Weak hit"
			await _float_text(target, text, Color(1.0, 0.8, 0.35))
		"knockout":
			view.update_look()
			%Message.text = "%s is knocked out!" % target.display_name()
			await _pause(0.6)
		"hit_points":
			view.hit_points = event["hit_points"]
			view.queue_redraw()
			var healed: bool = event["change"] > 0
			if battle.phase == Battle.Phase.OTHER:
				%Message.text = "%s: %s is %s." % [map.terrain_at(target.cell).display_name,
						target.display_name(), "healed" if healed else "hurt"]
			await _float_text(target, "%+d" % event["change"],
					Color(0.5, 1.0, 0.6) if healed else Color(1.0, 0.8, 0.35))
		"shield":
			view.shield = event["shield"]
			view.queue_redraw()
			await _float_text(target, "Shield %d" % event["shield"], Color(0.6, 0.9, 1.0))
		"weaken":
			view.queue_redraw()
			await _float_text(target, "%s -%d" % [Stats.LABELS[event["stat"]], event["amount"]],
					Color(0.85, 0.6, 1.0))
		"revive":
			view.hit_points = event["hit_points"]
			view.update_look()
			await _float_text(target, "Revived", Color(0.5, 1.0, 0.6))
		"experience":
			await _float_text(target, "+%d EXP" % event["amount"], Color.WHITE)
		"level_up":
			view.hit_points = event["hit_points"]
			view.max_hit_points = event["max_hit_points"]
			view.queue_redraw()
			await _ask(_level_up_text(event), ["Continue"])
		"learned":
			await _ask("%s learned %s!" % [target.display_name(), event["move"].display_name], ["Continue"])
		"choose_move":
			await _choose_forgotten_move(target, event["move"])


func _level_up_text(event: Dictionary) -> String:
	var text := "%s reached level %d!" % [event["target"].display_name(), event["level"]]
	var raised: Array = event["raised"]
	if raised.is_empty():
		return text + "\nNo stats rose this time."
	var labels := raised.map(func(stat: StringName) -> String: return Stats.LABELS[stat] + " +1")
	text += "\n" + "  ".join(labels.slice(0, 4))
	if labels.size() > 4:
		text += "\n" + "  ".join(labels.slice(4))
	return text


func _choose_forgotten_move(creature: Creature, learned: Move) -> void:
	var options: Array[String] = []
	var hints: Array[String] = []
	for move in creature.moves:
		options.append("Forget " + move.display_name)
		hints.append(_describe_move(move))
	options.append("Do not learn " + learned.display_name)
	hints.append("Keep the four moves it has.")
	var text := "%s can learn %s!\n%s\nIt already knows four moves." % [
			creature.display_name(), learned.display_name, _move_numbers(learned)]
	var index := await _ask(text, options, hints)
	if index < creature.moves.size():
		battle.replace_move(creature, creature.moves[index], learned)


func _float_text(creature: Creature, text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.z_index = 10
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.09, 0.1, 0.16))
	label.add_theme_constant_override("outline_size", 8)
	_board.add_child(label)
	var width := label.get_minimum_size().x
	var center := _views[creature].position
	var left := clampf(center.x - width / 2.0, 0.0, map.size().x * BattleBoard.CELL - width)
	label.position = Vector2(left, center.y - 80.0).round()
	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y - 20.0, 0.6)
	await tween.finished
	label.queue_free()


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# --- Panels ---

func _describe_cursor() -> void:
	var cell := _board.cursor
	var creature := battle.creature_at(cell)
	if mode == Mode.CHOOSE_TARGET:
		_show_info(creature)
		for other in _targets:
			var aimed := other == creature and _move.is_attack()
			_views[other].at_risk = _expected_loss(_selected, _move, other) if aimed else 0
		%Message.text = _forecast_text(_selected, _move, creature)
		return
	_show_info(creature if creature else _selected)
	var terrain := map.terrain_at(cell)
	var lines: Array[String] = ["%s: %s" % [terrain.display_name, terrain.description]]
	if creature:
		var names := creature.moves.map(func(m: Move) -> String: return m.display_name)
		lines.append("%s knows %s." % [creature.display_name(), ", ".join(names)])
	if mode == Mode.CHOOSE_CELL:
		lines.append("Pick a blue square to move to, or its own square to stay put.")
	elif creature == null:
		lines.append("Pick one of your creatures (blue bars) to give it an order.")
	%Message.text = "\n".join(lines)


## Hit Points the target loses if every strike lands and none is critical.
func _expected_loss(user: Creature, move: Move, target: Creature) -> int:
	var seen := battle.forecast(user, move, target)
	return clampi(seen["damage"] * seen["times"] - target.shield, 0, target.hit_points)


func _forecast_text(user: Creature, move: Move, target: Creature) -> String:
	const HOW := "Click the target or press Enter to go ahead."
	if move.is_attack():
		var answer := battle.strike_back_move(target, user)
		var reply := "%s cannot strike back from there." % target.display_name()
		if answer:
			reply = "Strikes back: " + _fight_numbers(target, answer, user)
		var lines: Array[String] = [_fight_numbers(user, move, target),
				_matchup_text(user, move, target), reply]
		if target.can_join:
			lines.append("If %s knocks it out: %d%% chance it asks to join." % [
					user.display_name(), battle.join_chance(user, target)])
		lines.append(HOW)
		return "\n".join(lines)
	var effect := ""
	match move.kind:
		Move.Kind.HEAL:
			effect = "heals up to %d" % battle.heal_amount(user, move)
		Move.Kind.SHIELD:
			effect = "blocks %d damage until your next phase" % move.power
		Move.Kind.REVIVE:
			effect = "revives with %d%% health" % roundi(tuning.revive_health_share * 100)
		Move.Kind.WEAKEN:
			effect = "%s -%d, %d%% to hit" % [Stats.LABELS[StringName(move.weakened_stat)],
					move.power, battle.hit_chance(user, move, target)]
	return "%s on %s: %s.\n%s" % [move.display_name, target.display_name(), effect, HOW]


func _fight_numbers(user: Creature, move: Move, target: Creature) -> String:
	var seen := battle.forecast(user, move, target)
	var times := " x2" if seen["times"] == 2 else ""
	return "%s's %s: %d damage%s, %d%% to hit, %d%% critical" % [
			user.display_name(), move.display_name, seen["damage"], times, seen["hit"], seen["critical"]]


func _matchup_text(user: Creature, move: Move, target: Creature) -> String:
	var type_multiplier := battle.type_multiplier(move, target)
	var how := "normal"
	if type_multiplier > 1.0:
		how = "strong, x%s damage" % type_multiplier
	elif type_multiplier < 1.0:
		how = "weak, x%s damage" % type_multiplier
	var text := "%s against %s: %s." % [move.type.display_name, target.species.type.display_name, how]
	var boost := battle.own_type_multiplier(user, move)
	if boost != 1.0:
		text += " Own-type boost: x%s." % boost
	return text


func _describe_move(move: Move) -> String:
	return "%s\n%s" % [_move_numbers(move), move.description]


func _move_numbers(move: Move) -> String:
	var parts: Array[String] = [move.type.display_name, KIND_NAMES[move.kind].to_lower()]
	if move.kind != Move.Kind.REVIVE:
		parts.append("power %d" % move.power)
	if move.targets_enemies():
		parts.append("accuracy %d" % move.accuracy)
	if move.max_range == 0:
		parts.append("self only")
	else:
		var nearest := maxi(1, move.min_range)
		var reach := str(nearest) if nearest == move.max_range else "%d-%d" % [nearest, move.max_range]
		parts.append(("self or range " if move.min_range == 0 else "range ") + reach)
	return ", ".join(parts)


func _show_info(creature: Creature) -> void:
	%InfoPanel.visible = creature != null
	if creature == null:
		return
	%InfoPanel.show_creature(creature, tuning.experience_per_level)


func _clear_menu() -> void:
	for button in %Menu.get_children():
		%Menu.remove_child(button)
		button.queue_free()


func _add_menu_button(text: String, action: Callable, hint := "") -> Button:
	var button := _make_button(text, hint)
	button.pressed.connect(action)
	%Menu.add_child(button)
	return button


## A button that shows a hint in the message panel when pointed at.
func _make_button(text: String, hint: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 34
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if hint != "":
		var show_hint := func() -> void: %Message.text = hint
		button.focus_entered.connect(show_hint)
		button.mouse_entered.connect(show_hint)
	return button


func _focus_first(box: Container) -> void:
	for button: Button in box.get_children():
		if not button.disabled:
			button.grab_focus()
			return


## Shows a box with buttons and returns the number of the one chosen, from 0.
func _ask(text: String, options: Array[String], hints: Array[String] = []) -> int:
	%DialogText.text = text
	for i in options.size():
		var button := _make_button(options[i], hints[i] if i < hints.size() else "")
		button.pressed.connect(func() -> void: _dialog_answered.emit(i))
		%DialogButtons.add_child(button)
	%Dialog.show()
	_focus_first(%DialogButtons)
	var chosen: int = await _dialog_answered
	for button in %DialogButtons.get_children():
		%DialogButtons.remove_child(button)
		button.queue_free()
	%Dialog.hide()
	%Message.text = ""
	return chosen
