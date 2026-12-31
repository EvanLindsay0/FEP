extends SceneTree
## Checks the battle rules without opening a window. The README says how to run it.

const MAP := preload("res://data/maps/first_battle.tres")
const PROLOGUE_MAP := preload("res://data/maps/prologue.tres")
const STARTERS: Array[String] = ["siltpaw", "kindlewren", "mossfawn"]
const TUNING := preload("res://data/battle_tuning.tres")

var _checks := 0
var _failures := 0


## Counts errors Godot reports, so a test that crashes part-way counts as failed.
class ErrorCounter extends Logger:
	var errors := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			errors += 1


func _initialize() -> void:
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	for method in get_method_list():
		if method["name"].begins_with("test_"):
			print(method["name"])
			call(method["name"])
	print("%d checks, %d failed, %d errors" % [_checks, _failures, counter.errors])
	quit(1 if _failures or counter.errors else 0)


func check(actual: Variant, expected: Variant, what: String) -> void:
	_checks += 1
	if actual != expected:
		_failures += 1
		print("  FAILED: %s: got %s, expected %s" % [what, actual, expected])


# --- Helpers ---

func new_battle() -> Battle:
	var battle := Battle.new(MAP, TUNING.duplicate(), PlayerTeam.starting(MAP).fighting)
	battle.random.seed = 1
	return battle


func find(battle: Battle, species_name: String) -> Creature:
	for creature in battle.creatures:
		if creature.display_name() == species_name:
			return creature
	return null


func make_move(kind: Move.Kind, power := 0, reach := 1) -> Move:
	var move := Move.new()
	move.kind = kind
	move.power = power
	move.accuracy = 100
	move.type = CreatureType.new()  # Neutral: no matchups and no own-type boost.
	move.max_range = reach
	return move


## Puts two creatures side by side on open grass with chosen stats.
func face_off(battle: Battle, a: Creature, b: Creature) -> void:
	for creature in battle.creatures:
		creature.cell = Vector2i(9, 7) - Vector2i(battle.creatures.find(creature), 0)
	a.cell = Vector2i(3, 6)
	b.cell = Vector2i(4, 6)
	for creature: Creature in [a, b]:
		creature._stats = {&"hit_points": 30, &"strength": 8, &"magic": 6, &"defense": 3,
				&"resistance": 2, &"dexterity": 6, &"speed": 5, &"luck": 4}
		creature.hit_points = 30


func types(events: Array[Dictionary]) -> Array:
	return events.map(func(e: Dictionary) -> String: return e["type"])


func count(events: Array[Dictionary], type: String) -> int:
	return types(events).count(type)


func experience_gained(events: Array[Dictionary], creature: Creature) -> int:
	var total := 0
	for event in events:
		if event["type"] == "experience" and event["target"] == creature:
			total += event["amount"]
	return total


# --- Tests ---

func test_map_is_ten_by_eight_with_three_a_side() -> void:
	var battle := new_battle()
	check(MAP.size(), Vector2i(10, 8), "map size")
	for row in MAP.rows:
		check(row.length(), 10, "row length")
	check(battle.on_side(Creature.Team.PLAYER).size(), 3, "player creatures")
	check(battle.on_side(Creature.Team.ENEMY).size(), 3, "enemy creatures")
	for creature in battle.creatures:
		check(creature.moves.size() in [2, 3, 4], true, "number of moves")
		check(MAP.terrain_at(creature.cell).passable, true, "starts on open ground")


func test_stat_formulas() -> void:
	var battle := new_battle()
	var a := find(battle, "Siltpaw")
	var b := find(battle, "Quillkit")
	face_off(battle, a, b)
	check(battle.damage_of(a, make_move(Move.Kind.PHYSICAL, 5), b), 10, "physical damage")
	check(battle.damage_of(a, make_move(Move.Kind.MAGICAL, 5), b), 9, "magical damage")
	var move := make_move(Move.Kind.PHYSICAL, 5)
	move.accuracy = 70
	move.critical = 10
	# 70 + 2*6 + 4/2 = 84, less 2*5 + 4/2 = 12
	check(battle.hit_chance(a, move, b), 72, "hit chance")
	# 10 + 6/2 - 4
	check(battle.critical_chance(a, move, b), 9, "critical chance")
	b.cell = Vector2i(2, 7)
	check(battle.hit_chance(a, move, b), 52, "hit chance against a thicket")


## Every creature needs a standing picture. The other poses are optional.
func test_pictures() -> void:
	for file in ResourceLoader.list_directory("res://data/species"):
		var species: CreatureSpecies = load("res://data/species/" + file)
		check(species.picture("idle") != null, true, species.display_name + " has idle.png")
		check(species.picture("no_such_pose"), null, "a missing picture is not an error")


func test_types() -> void:
	var types := {}
	for id: String in ["fire", "water", "grass", "light", "dark"]:
		var type: CreatureType = load("res://data/types/%s.tres" % id)
		types[type.display_name] = type
	for type: CreatureType in types.values():
		for other in type.strong_against + type.weak_against:
			check(types.has(other), true, "%s is a type" % other)
	var battle := new_battle()
	var a := find(battle, "Siltpaw")  # Water
	var b := find(battle, "Quillkit")  # Fire
	var c := find(battle, "Cragkid")  # Grass
	face_off(battle, a, b)
	face_off(battle, a, c)
	var move := make_move(Move.Kind.PHYSICAL, 5)  # 10 damage before types
	move.type = types["Water"]
	check(battle.damage_of(a, move, b), 18, "strong and own type: 10 * 1.5 * 1.25")
	check(battle.damage_of(a, move, c), 6, "weak and own type: 10 * 0.5 * 1.25")
	move.type = types["Grass"]
	check(battle.damage_of(a, move, b), 5, "grass on fire, not its own type")
	move.type = types["Light"]
	check(battle.damage_of(a, move, b), 10, "light on fire is normal")
	check(battle.type_multiplier(move, find(battle, "Duskflit")), 1.5, "light on dark")
	check("Light" in types["Dark"].strong_against, true, "dark on light")
	for creature in battle.creatures:
		var own := creature.moves.filter(func(m: Move) -> bool: return m.type == creature.species.type)
		check(own.size() * 2 > creature.moves.size() or creature.moves.size() < 4, true,
				"%s knows mostly its own type" % creature.display_name())


func test_strike_back_and_second_attack() -> void:
	var battle := new_battle()
	var a := find(battle, "Siltpaw")
	var b := find(battle, "Quillkit")
	face_off(battle, a, b)
	var move := make_move(Move.Kind.PHYSICAL, 1)
	check(count(battle.use_move(a, move, b), "attack"), 2, "attack, then strike back")
	b._stats[&"speed"] = 9
	check(count(battle.use_move(a, move, b), "attack"), 2, "a lead of 4 is not enough")
	a.hit_points = 30
	b._stats[&"speed"] = 10
	var events := battle.use_move(a, move, b)
	var users := events.filter(func(e: Dictionary) -> bool: return e["type"] == "attack")
	check(users.map(func(e: Dictionary) -> Creature: return e["user"]), [a, b, b], "a lead of 5 strikes twice")


func test_strike_back_uses_first_attack_that_reaches() -> void:
	var battle := new_battle()
	var a := find(battle, "Siltpaw")
	var b := find(battle, "Quillkit")
	face_off(battle, a, b)
	check(battle.strike_back_move(b, a).display_name, "Ember Jab", "next to it")
	a.cell = Vector2i(2, 6)
	check(battle.strike_back_move(b, a).display_name, "Soot Quill", "two squares away")
	a.cell = Vector2i(1, 6)
	check(battle.strike_back_move(b, a), null, "three squares away")


func test_critical_hits_triple() -> void:
	var battle := new_battle()
	var a := find(battle, "Siltpaw")
	var b := find(battle, "Quillkit")
	face_off(battle, a, b)
	var move := make_move(Move.Kind.PHYSICAL, 2)
	move.critical = 100
	battle.tuning.strike_back = false
	battle.use_move(a, move, b)
	check(b.hit_points, 9, "30 - 7 * 3")


func test_knockout_experience_and_victory() -> void:
	var battle := new_battle()
	var a := find(battle, "Siltpaw")
	var b := find(battle, "Quillkit")
	face_off(battle, a, b)
	var events := battle.use_move(a, make_move(Move.Kind.PHYSICAL, 99), b)
	check(count(events, "attack"), 1, "a knocked-out creature does not strike back")
	check(b in battle.creatures and b.is_down(), true, "it stays on the field")
	check(experience_gained(events, a), TUNING.experience_for_knockout, "knockout experience")
	check(battle.outcome(), Battle.Outcome.ONGOING, "others are standing")
	for creature in battle.on_side(Creature.Team.ENEMY):
		creature.hit_points = 0
	check(battle.outcome(), Battle.Outcome.VICTORY, "all enemies down")
	for creature in battle.on_side(Creature.Team.PLAYER):
		creature.hit_points = 0
	check(battle.outcome(), Battle.Outcome.DEFEAT, "all of yours down")


func test_damage_experience_goes_to_defender_too() -> void:
	var battle := new_battle()
	var a := find(battle, "Siltpaw")
	var b := find(battle, "Quillkit")
	face_off(battle, a, b)
	var events := battle.use_move(b, make_move(Move.Kind.PHYSICAL, 1), a)
	check(experience_gained(events, a), TUNING.experience_for_damage, "for striking back")
	check(experience_gained(events, b), 0, "enemies earn none")


func test_support_moves() -> void:
	var battle := new_battle()
	var a := find(battle, "Mossfawn")
	var b := find(battle, "Siltpaw")
	face_off(battle, a, b)
	var heal := make_move(Move.Kind.HEAL, 5)
	check(battle.is_valid_target(a, heal, b), false, "nothing to heal")
	b.hit_points = 10
	var events := battle.use_move(a, heal, b)
	check(b.hit_points, 18, "10 + 5 + half of 6")
	check(experience_gained(events, a), TUNING.experience_for_support, "support experience")

	battle.use_move(a, make_move(Move.Kind.SHIELD, 8), b)
	var foe := find(battle, "Quillkit")
	face_off(battle, foe, b)
	battle.use_move(foe, make_move(Move.Kind.PHYSICAL, 5), b)
	check(b.hit_points, 28, "10 damage, 8 absorbed")

	face_off(battle, a, b)
	b.hit_points = 0
	var revive := make_move(Move.Kind.REVIVE)
	check(battle.is_valid_target(a, heal, b), false, "cannot heal a knocked-out creature")
	battle.use_move(a, revive, b)
	check(b.hit_points, 15, "revived at half")
	check(b.can_act(), false, "waits until the next Player Phase")


func test_weaken_wears_off() -> void:
	var battle := new_battle()
	var a := find(battle, "Siltpaw")
	var b := find(battle, "Quillkit")
	face_off(battle, a, b)
	var move := make_move(Move.Kind.WEAKEN, 4)
	battle.use_move(a, move, b)
	check(b.stat(&"speed"), 1, "speed drops")
	for i in 3:
		battle.start_next_phase()
	check(b.stat(&"speed"), 1, "still down in the next round")
	for i in 3:
		battle.start_next_phase()
	check(b.stat(&"speed"), 5, "back to normal after that")


func test_phase_order_and_terrain() -> void:
	var battle := new_battle()
	var a := find(battle, "Siltpaw")
	var b := find(battle, "Quillkit")
	a.cell = Vector2i(3, 3)  # Spring
	a.hit_points = 10
	b.cell = Vector2i(2, 5)  # Steam vent
	b.hit_points = 3
	battle.start_next_phase()
	check(battle.phase, Battle.Phase.ENEMY, "enemies second")
	battle.start_next_phase()
	check(battle.phase, Battle.Phase.OTHER, "other third")
	check(a.hit_points, 15, "spring heals")
	check(b.hit_points, 3, "vent is quiet in round 1")
	battle.start_next_phase()
	check(battle.phase, Battle.Phase.PLAYER, "back to the player")
	check(battle.round_number, 2, "round goes up")
	battle.start_next_phase()
	battle.start_next_phase()
	check(b.hit_points, 1, "vent erupts in round 2, and cannot knock out")


func test_map_experience_skips_the_knocked_out() -> void:
	var battle := new_battle()
	var a := find(battle, "Siltpaw")
	var b := find(battle, "Mossfawn")
	b.hit_points = 0
	var events := battle.award_map_experience()
	check(experience_gained(events, a), TUNING.experience_for_map, "standing")
	check(experience_gained(events, b), 0, "at 0 Hit Points")


func test_level_up_and_replacing_a_move() -> void:
	var battle := new_battle()
	var a := find(battle, "Siltpaw")
	a.experience = 95
	var movement := a.species.movement
	var events := battle.award_map_experience()
	check(a.level, 5, "level")
	check(a.experience, 35, "left over experience carries on")
	check(a.species.movement, movement, "movement stays the same")
	check(count(events, "choose_move"), 1, "a fifth move asks the player")
	check(a.moves.size(), 4, "still four moves until they choose")
	var undertow: Move = load("res://data/moves/undertow.tres")
	battle.replace_move(a, a.moves[1], undertow)
	check(a.moves[1], undertow, "new move takes the forgotten one's place")


func test_movement() -> void:
	var battle := new_battle()
	var a := find(battle, "Siltpaw")
	var ally := find(battle, "Mossfawn")
	var foe := find(battle, "Quillkit")
	for creature in battle.creatures:
		creature.cell = Vector2i(9, 7)
	a.cell = Vector2i(0, 0)
	ally.cell = Vector2i(1, 0)
	foe.cell = Vector2i(0, 1)
	var cells := battle.reachable_cells(a)
	check(Vector2i(1, 0) in cells, false, "cannot stop on an ally")
	check(Vector2i(1, 1) in cells, true, "can pass an ally")
	check(Vector2i(0, 1) in cells, false, "cannot enter a foe's square")
	check(Vector2i(4, 1) in cells, false, "cannot enter rock")
	check(Vector2i(2, 0) in cells, true, "thicket is reachable")
	check(battle.path_to(a, Vector2i(1, 1)), [Vector2i(1, 0), Vector2i(1, 1)] as Array[Vector2i], "path")
	foe.hit_points = 0
	check(Vector2i(0, 2) in battle.reachable_cells(a), true, "can pass a knocked-out foe")


func test_join_chance_grows_with_strength() -> void:
	var battle := new_battle()
	var a := find(battle, "Siltpaw")
	var b := find(battle, "Quillkit")
	face_off(battle, a, b)
	a.level = b.level
	check(battle.join_chance(a, b), 25, "equally strong")
	a.level += 2
	check(battle.join_chance(a, b), 28, "two points ahead")
	a.weakened[&"strength"] = {"amount": 4, "rounds": 2}
	check(battle.join_chance(a, b), 28, "weakening does not count")
	a._stats[&"strength"] += 200
	check(battle.join_chance(a, b), TUNING.highest_join_chance, "never certain")
	b._stats[&"strength"] += 400
	check(battle.join_chance(a, b), TUNING.lowest_join_chance, "never hopeless")
	check(battle.join_chance(b, a), 0, "yours never leave")
	b.can_join = false
	check(battle.join_chance(a, b), 0, "a creature that cannot join")


func test_only_knocked_out_creatures_ask_to_join() -> void:
	var battle := new_battle()
	var a := find(battle, "Siltpaw")
	var b := find(battle, "Quillkit")
	face_off(battle, a, b)
	battle.tuning.highest_join_chance = 100
	battle.tuning.join_chance_when_equal = 100
	check(battle.roll_recruits().is_empty(), true, "nobody is down yet")
	var before := battle.join_chance(a, b)
	battle.use_move(b, make_move(Move.Kind.PHYSICAL, 1), a)
	b.hit_points = 1
	b.has_acted = false
	battle.use_move(b, make_move(Move.Kind.PHYSICAL, 1), a)  # Falls to the strike back.
	if b.is_down():
		check(b.join_chance, before, "a strike back counts as well")
	else:
		b.hit_points = 1
		battle.use_move(a, make_move(Move.Kind.PHYSICAL, 99), b)
	check(battle.roll_recruits(), [b] as Array[Creature], "the one knocked out asks")


func test_team_slots() -> void:
	var team := PlayerTeam.starting(MAP)
	var wild := new_battle().on_side(Creature.Team.ENEMY)[0]
	wild.hit_points = 0
	check(team.add(wild), false, "a full team has no room")
	check(team.creatures.size(), 4, "but the creature is kept")
	var recruit := team.creatures[3]
	check([recruit.side, recruit.hit_points, recruit.level],
			[Creature.Team.PLAYER, wild.max_hit_points(), wild.level], "healed and on your side")
	check(wild.side, Creature.Team.ENEMY, "the battle's own copy is left alone")
	check(team.toggle(recruit), false, "cannot fight while the team is full")
	check(team.toggle(team.creatures[0]), true, "take one out")
	check(team.toggle(recruit), true, "put the recruit in")
	var battle := Battle.new(MAP, TUNING, team.fighting)
	check(recruit in battle.on_side(Creature.Team.PLAYER), true, "the recruit is in the battle")
	check(recruit.cell, MAP.player_creatures[2].cell, "on a starting square")
	team.toggle(team.creatures[1])
	team.toggle(team.creatures[2])
	check(team.toggle(recruit), false, "the last one cannot be taken out")


func test_saving_the_team() -> void:
	const PATH := "user://test_team.json"
	var team := PlayerTeam.starting(MAP)
	team.add(new_battle().on_side(Creature.Team.ENEMY)[0])
	team.toggle(team.creatures[0])
	var changed := team.creatures[1]
	changed.level = 9
	changed.experience = 42
	changed.raise_stat(&"speed")
	changed.moves[0] = load("res://data/moves/flare_up.tres")
	changed.hit_points = 0
	check(team.save(PATH), true, "saves")
	check(team.save(PATH), true, "saves over the old file")
	var loaded := PlayerTeam.load_saved(PATH)
	check(loaded.creatures.map(func(c: Creature) -> Dictionary: return c.to_save()),
			team.creatures.map(func(c: Creature) -> Dictionary: return c.to_save()), "same creatures")
	check(loaded.fighting.map(func(c: Creature) -> String: return c.display_name()),
			team.fighting.map(func(c: Creature) -> String: return c.display_name()), "same fighters")
	check(loaded.creatures[1].hit_points, changed.max_hit_points(), "healed between battles")
	for broken: String in ["", "{", "[]", "{}", '{"version": 1, "slots": 3, "creatures": [{}], "fighting": [0]}',
			'{"version": 1, "slots": 3, "creatures": [], "fighting": []}']:
		var file := FileAccess.open(PATH, FileAccess.WRITE)
		file.store_string(broken)
		file.close()
		check(PlayerTeam.load_saved(PATH), null, "unreadable: " + broken)
	DirAccess.remove_absolute(PATH)
	check(PlayerTeam.load_saved(PATH), null, "no save")


func test_old_saves_carry_on_after_the_prologue() -> void:
	const PATH := "user://test_team.json"
	var team := PlayerTeam.starting(MAP)
	team.save(PATH)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	for chapter: Variant in [null, "no_such_chapter"]:
		data.erase("chapter")
		if chapter:
			data["chapter"] = chapter
		var file := FileAccess.open(PATH, FileAccess.WRITE)
		file.store_string(JSON.stringify(data))
		file.close()
		var loaded := PlayerTeam.load_saved(PATH)
		check(loaded.chapter if loaded else "", "" if chapter else PlayerTeam.OPTIONAL_MAPS,
				"chapter %s" % chapter)
	DirAccess.remove_absolute(PATH)


func test_starting_with_one_creature() -> void:
	const PATH := "user://test_team.json"
	var team := PlayerTeam.with_starter(load("res://data/species/mossfawn.tres"), 3)
	team.save(PATH)
	var loaded := PlayerTeam.load_saved(PATH)
	DirAccess.remove_absolute(PATH)
	check([loaded.creatures.size(), loaded.fighting.size(), loaded.slots], [1, 1, 3], "one of three")
	check(loaded.creatures[0].display_name(), "Mossfawn", "the chosen one")
	check(loaded.chapter, PlayerTeam.PROLOGUE_BATTLE, "the battle comes next")
	for scene: String in PlayerTeam.NEXT_SCENES.values():
		check(ResourceLoader.exists(scene), true, scene)
	var battle := Battle.new(MAP, TUNING, loaded.fighting)
	check(battle.on_side(Creature.Team.ENEMY).size(), 1, "the optional map matches a team of one")
	check(find(battle, "Quillkit"), null, "Fire is not sent against a lone Grass creature")
	battle = Battle.new(PROLOGUE_MAP, TUNING, loaded.fighting)
	check(battle.on_side(Creature.Team.ENEMY).size(), 2, "the prologue always has two")
	for creature in battle.creatures:
		check(PROLOGUE_MAP.terrain_at(creature.cell).passable, true, "starts on open ground")
		check(creature.can_join, false, "nobody joins on a story map")


## Everything the story files mention has to exist, or the game stops there.
func test_story_files() -> void:
	var starter: CreatureSpecies = load("res://data/species/siltpaw.tres")
	for file in ResourceLoader.list_directory("res://data/story"):
		var steps := StoryScript.parse(load("res://data/story/" + file), starter)
		check(steps.is_empty(), false, file + " has lines")
		check(steps[0].get("instruction"), "backdrop", file + " sets a backdrop first")
		for step in steps:
			var value: String = step.get("value", "")
			match step.get("instruction", ""):
				"backdrop":
					check(StoryScript.backdrop(value) != null, true, "%s: backdrop %s" % [file, value])
				"enter", "leave":
					check(StoryScript.character(value) != null, true, "%s: character %s" % [file, value])
				"show":
					check(value == "starter" or StoryScript.species(value) != null, true,
							"%s: creature %s" % [file, value])
				"":
					check("{" in step["text"], false, "%s: a name is left out: %s" % [file, step["text"]])


func test_story_script() -> void:
	var scene := StoryScene.new()
	scene.script_text = "# a note\n[show starter]\n\nhero: Hi: {starter}.\nNote: {starter} nods."
	check(StoryScript.parse(scene, load("res://data/species/siltpaw.tres")), [
			{"instruction": "show", "value": "starter"},
			{"speaker": "hero", "text": "Hi: Siltpaw."},
			{"speaker": "", "text": "Note: Siltpaw nods."}] as Array[Dictionary], "steps")


## Lets the computer play both sides many times, to catch crashes and endless battles.
func test_computer_plays_whole_battles() -> void:
	play_battles("a full team", new_battle)
	for id in STARTERS:
		var species: CreatureSpecies = load("res://data/species/%s.tres" % id)
		play_battles("the prologue with " + id, func() -> Battle:
			return Battle.new(PROLOGUE_MAP, TUNING, PlayerTeam.with_starter(species, 4).fighting))
		play_battles("the optional map with only " + id, func() -> Battle:
			return Battle.new(MAP, TUNING, PlayerTeam.with_starter(species, 5).fighting))


func play_battles(what: String, make_battle: Callable) -> void:
	var wins := 0
	var rounds := 0
	var knocked_out := 0
	const GAMES := 40
	for i in GAMES:
		var battle: Battle = make_battle.call()
		battle.random.seed = i
		while battle.outcome() == Battle.Outcome.ONGOING and battle.round_number < 60:
			if battle.phase != Battle.Phase.OTHER:
				var side := (Creature.Team.PLAYER if battle.phase == Battle.Phase.PLAYER
						else Creature.Team.ENEMY)
				for creature in battle.on_side(side):
					if creature.can_act() and battle.outcome() == Battle.Outcome.ONGOING:
						var action := BattleAI.choose_action(battle, creature)
						creature.cell = action["cell"]
						if action["move"]:
							battle.use_move(creature, action["move"], action["target"])
						else:
							battle.wait(creature)
			battle.start_next_phase()
		check(battle.outcome() != Battle.Outcome.ONGOING, true, "battle %d ends" % i)
		wins += int(battle.outcome() == Battle.Outcome.VICTORY)
		rounds += battle.round_number
		knocked_out += battle.on_side(Creature.Team.PLAYER).filter(
				func(c: Creature) -> bool: return c.is_down()).size()
	print("  %s: computer won %d of %d as the player; average %.1f rounds, %.1f of your creatures down"
			% [what, wins, GAMES, float(rounds) / GAMES, float(knocked_out) / GAMES])
