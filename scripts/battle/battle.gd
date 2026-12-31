class_name Battle
extends RefCounted
## The rules of a battle. It knows nothing about the screen.
##
## Anything that happens is returned as a list of events, in order, which the
## screen then plays back. Each event is a Dictionary with a "type".

enum Phase { PLAYER, ENEMY, OTHER }
enum Outcome { ONGOING, VICTORY, DEFEAT }

const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var map: BattleMap
var tuning: BattleTuning
var creatures: Array[Creature] = []
var phase := Phase.PLAYER
var round_number := 1
var random := RandomNumberGenerator.new()


## The player's creatures take the map's starting squares in order.
func _init(battle_map: BattleMap, battle_tuning: BattleTuning, player_creatures: Array[Creature]) -> void:
	map = battle_map
	tuning = battle_tuning
	random.randomize()
	for i in mini(player_creatures.size(), map.player_creatures.size()):
		player_creatures[i].cell = map.player_creatures[i].cell
		creatures.append(player_creatures[i])
	for placement in _enemies_to_bring():
		creatures.append(Creature.new(placement, Creature.Team.ENEMY))


func _enemies_to_bring() -> Array[CreaturePlacement]:
	var team := on_side(Creature.Team.PLAYER)
	var enemies := map.enemy_creatures.duplicate()
	while map.match_team_size and enemies.size() > team.size():
		# The ones with a type advantage stay home first: a small team has no
		# partner to cover for it.
		var threats := enemies.filter(func(e: CreaturePlacement) -> bool:
			return team.any(func(c: Creature) -> bool:
				return c.species.type.display_name in e.species.type.strong_against))
		var candidates := threats if not threats.is_empty() else enemies
		enemies.erase(candidates[random.randi_range(0, candidates.size() - 1)])
	return enemies


# --- Who is where ---

func on_side(side: Creature.Team) -> Array[Creature]:
	return creatures.filter(func(c: Creature) -> bool: return c.side == side)


func creature_at(cell: Vector2i) -> Creature:
	for creature in creatures:
		if creature.cell == cell:
			return creature
	return null


func outcome() -> Outcome:
	var is_down := func(c: Creature) -> bool: return c.is_down()
	if on_side(Creature.Team.PLAYER).all(is_down):
		return Outcome.DEFEAT
	if on_side(Creature.Team.ENEMY).all(is_down):
		return Outcome.VICTORY
	return Outcome.ONGOING


# --- Movement ---

## Squares the creature can end its move on, including where it stands.
func reachable_cells(creature: Creature) -> Array[Vector2i]:
	var costs := _travel_costs(creature, creature.species.movement)["costs"] as Dictionary
	var cells: Array[Vector2i] = []
	for cell: Vector2i in costs:
		if _is_free_for(creature, cell):
			cells.append(cell)
	return cells


## The squares walked through to get to a cell, not counting the start.
func path_to(creature: Creature, destination: Vector2i, limit := -1) -> Array[Vector2i]:
	var reach := creature.species.movement if limit < 0 else limit
	var came_from := _travel_costs(creature, reach)["came_from"] as Dictionary
	var path: Array[Vector2i] = []
	var cell := destination
	while came_from.has(cell):
		path.push_front(cell)
		cell = came_from[cell]
	return path


## Movement needed to get to every cell within the limit.
func travel_costs(creature: Creature, limit: int) -> Dictionary:
	return _travel_costs(creature, limit)["costs"]


func _is_free_for(creature: Creature, cell: Vector2i) -> bool:
	var occupant := creature_at(cell)
	return occupant == null or occupant == creature


func _travel_costs(creature: Creature, limit: int) -> Dictionary:
	var costs := {creature.cell: 0}
	var came_from := {}
	var frontier: Array[Vector2i] = [creature.cell]
	while not frontier.is_empty():
		# Always continue from the cheapest square found so far.
		var nearest := 0
		for i in frontier.size():
			if costs[frontier[i]] < costs[frontier[nearest]]:
				nearest = i
		var cell: Vector2i = frontier.pop_at(nearest)
		for direction in DIRECTIONS:
			var next := cell + direction
			if not map.contains(next) or not map.terrain_at(next).passable:
				continue
			# Standing enemies block the way. Allies and knocked-out creatures do not.
			var occupant := creature_at(next)
			if occupant and occupant.is_enemy_of(creature) and not occupant.is_down():
				continue
			var cost: int = costs[cell] + map.terrain_at(next).move_cost
			if cost <= limit and cost < costs.get(next, limit + 1):
				costs[next] = cost
				came_from[next] = cell
				if next not in frontier:
					frontier.append(next)
	return {"costs": costs, "came_from": came_from}


# --- Choosing a target ---

func valid_targets(user: Creature, move: Move) -> Array[Creature]:
	return creatures.filter(func(c: Creature) -> bool: return is_valid_target(user, move, c))


func is_valid_target(user: Creature, move: Move, target: Creature) -> bool:
	if not move.reaches(user.distance_to(target)):
		return false
	if move.targets_enemies() != user.is_enemy_of(target):
		return false
	match move.kind:
		Move.Kind.REVIVE:
			return target.is_down()
		Move.Kind.HEAL:
			return not target.is_down() and target.hit_points < target.max_hit_points()
	return not target.is_down()


# --- Numbers (Fire Emblem Engage formulas, plus types) ---

func damage_of(user: Creature, move: Move, target: Creature) -> int:
	var base := move.power + user.stat(&"magic") - target.stat(&"resistance")
	if move.kind == Move.Kind.PHYSICAL:
		base = move.power + user.stat(&"strength") - target.stat(&"defense")
	return floori(maxi(0, base) * own_type_multiplier(user, move) * type_multiplier(move, target))


## How well the move's type does against the target's type. 1 is normal.
func type_multiplier(move: Move, target: Creature) -> float:
	var target_type := target.species.type.display_name
	if target_type in move.type.strong_against:
		return tuning.strong_multiplier
	if target_type in move.type.weak_against:
		return tuning.weak_multiplier
	return 1.0


func own_type_multiplier(user: Creature, move: Move) -> float:
	return tuning.own_type_multiplier if move.type == user.species.type else 1.0


func avoid_of(creature: Creature) -> int:
	return (2 * creature.stat(&"speed") + creature.stat(&"luck") / 2
			+ map.terrain_at(creature.cell).avoid_bonus)


func hit_chance(user: Creature, move: Move, target: Creature) -> int:
	var hit := move.accuracy + 2 * user.stat(&"dexterity") + user.stat(&"luck") / 2
	return clampi(hit - avoid_of(target), 0, 100)


func critical_chance(user: Creature, move: Move, target: Creature) -> int:
	return clampi(move.critical + user.stat(&"dexterity") / 2 - target.stat(&"luck"), 0, 100)


func heal_amount(user: Creature, move: Move) -> int:
	return move.power + int(user.stat(&"magic") * tuning.heal_magic_share)


func attacks_twice(user: Creature, target: Creature) -> bool:
	return user.stat(&"speed") - target.stat(&"speed") >= tuning.speed_lead_for_second_attack


## The move a creature strikes back with, or null if none reaches.
func strike_back_move(defender: Creature, attacker: Creature) -> Move:
	if tuning.strike_back:
		for move in defender.moves:
			if move.is_attack() and move.reaches(defender.distance_to(attacker)):
				return move
	return null


## What one side of a fight can expect, for showing before the player commits.
func forecast(user: Creature, move: Move, target: Creature) -> Dictionary:
	return {
		"damage": damage_of(user, move, target),
		"times": 2 if attacks_twice(user, target) else 1,
		"hit": hit_chance(user, move, target),
		"critical": critical_chance(user, move, target),
	}


# --- Acting ---

func wait(creature: Creature) -> void:
	creature.has_acted = true


## Uses a move from where the creature stands, and ends its turn.
func use_move(user: Creature, move: Move, target: Creature) -> Array[Dictionary]:
	assert(is_valid_target(user, move, target))
	user.has_acted = true
	var events: Array[Dictionary] = []
	if move.is_attack():
		_fight(user, move, target, events)
		return events
	events.append({"type": "support", "user": user, "move": move, "target": target})
	var worked := true
	match move.kind:
		Move.Kind.HEAL:
			_change_hit_points(target, heal_amount(user, move), events)
		Move.Kind.SHIELD:
			target.shield = maxi(target.shield, move.power)
			events.append({"type": "shield", "target": target, "shield": target.shield})
		Move.Kind.REVIVE:
			target.hit_points = maxi(1, int(target.max_hit_points() * tuning.revive_health_share))
			target.has_acted = true  # It can act from its side's next phase.
			events.append({"type": "revive", "target": target, "hit_points": target.hit_points})
		Move.Kind.WEAKEN:
			worked = random.randi_range(1, 100) <= hit_chance(user, move, target)
			if worked:
				target.weakened[StringName(move.weakened_stat)] = {
					"amount": move.power, "rounds": tuning.weaken_rounds}
				events.append({"type": "weaken", "target": target,
						"stat": StringName(move.weakened_stat), "amount": move.power})
			else:
				events.append({"type": "miss", "target": target})
	if worked:
		_gain_experience(user, tuning.experience_for_support, events)
	return events


func _fight(attacker: Creature, move: Move, defender: Creature, events: Array[Dictionary]) -> void:
	var dealt := {attacker: false, defender: false}
	var answer := strike_back_move(defender, attacker)
	_strike(attacker, move, defender, dealt, events)
	if answer:
		_strike(defender, answer, attacker, dealt, events)
	if attacks_twice(attacker, defender):
		_strike(attacker, move, defender, dealt, events)
	elif answer and attacks_twice(defender, attacker):
		_strike(defender, answer, attacker, dealt, events)
	for pair: Array in [[attacker, defender], [defender, attacker]]:
		if pair[1].is_down():
			_gain_experience(pair[0], tuning.experience_for_knockout, events)
		elif dealt[pair[0]]:
			_gain_experience(pair[0], tuning.experience_for_damage, events)


func _strike(user: Creature, move: Move, target: Creature, dealt: Dictionary,
		events: Array[Dictionary]) -> void:
	if user.is_down() or target.is_down():
		return
	events.append({"type": "attack", "user": user, "move": move, "target": target})
	if random.randi_range(1, 100) > hit_chance(user, move, target):
		events.append({"type": "miss", "target": target})
		return
	var damage := damage_of(user, move, target)
	var critical := random.randi_range(1, 100) <= critical_chance(user, move, target)
	if critical:
		damage *= tuning.critical_multiplier
	if damage > 0:
		dealt[user] = true
	var absorbed := mini(damage, target.shield)
	target.shield -= absorbed
	target.hit_points = maxi(0, target.hit_points - (damage - absorbed))
	events.append({"type": "damage", "target": target, "amount": damage - absorbed,
			"absorbed": absorbed, "critical": critical,
			"type_multiplier": type_multiplier(move, target),
			"hit_points": target.hit_points, "shield": target.shield})
	if target.is_down():
		_knock_out(target, user, events)


func _knock_out(creature: Creature, by: Creature, events: Array[Dictionary]) -> void:
	creature.shield = 0
	creature.weakened.clear()
	creature.join_chance = join_chance(by, creature)
	events.append({"type": "knockout", "target": creature})


## Heals or hurts outside a fight. Never knocks a creature out.
func _change_hit_points(creature: Creature, change: int, events: Array[Dictionary]) -> void:
	var before := creature.hit_points
	creature.hit_points = clampi(before + change, 1, creature.max_hit_points())
	if creature.hit_points != before:
		events.append({"type": "hit_points", "target": creature,
				"change": creature.hit_points - before, "hit_points": creature.hit_points})


# --- Experience ---

func _gain_experience(creature: Creature, amount: int, events: Array[Dictionary]) -> void:
	if creature.side != Creature.Team.PLAYER or creature.is_down():
		return
	creature.experience += amount
	events.append({"type": "experience", "target": creature, "amount": amount})
	while creature.experience >= tuning.experience_per_level:
		creature.experience -= tuning.experience_per_level
		_level_up(creature, events)


func _level_up(creature: Creature, events: Array[Dictionary]) -> void:
	creature.level += 1
	var raised: Array[StringName] = []
	for stat in Stats.NAMES:
		if random.randi_range(1, 100) <= creature.species.growth_chances.get(stat):
			creature.raise_stat(stat)
			raised.append(stat)
	events.append({"type": "level_up", "target": creature, "level": creature.level,
			"raised": raised, "hit_points": creature.hit_points,
			"max_hit_points": creature.max_hit_points()})
	for learnable in creature.species.learnable_moves:
		if learnable.level != creature.level or learnable.move in creature.moves:
			continue
		if creature.moves.size() < Creature.MAX_MOVES:
			creature.moves.append(learnable.move)
			events.append({"type": "learned", "target": creature, "move": learnable.move})
		else:
			# The player picks what to forget; the screen then calls replace_move.
			events.append({"type": "choose_move", "target": creature, "move": learnable.move})


func replace_move(creature: Creature, forgotten: Move, learned: Move) -> void:
	creature.moves[creature.moves.find(forgotten)] = learned


# --- Recruiting ---

## Percent chance that a wild creature asks to join if this creature knocks it
## out. The stronger the creature, the higher the chance.
func join_chance(user: Creature, wild: Creature) -> int:
	if not wild.can_join or not user.is_enemy_of(wild):
		return 0
	var lead := user.power() - wild.power()
	return clampi(roundi(tuning.join_chance_when_equal + lead * tuning.join_chance_per_point),
			tuning.lowest_join_chance, tuning.highest_join_chance)


## The wild creatures that ask to join. Call once, after a victory.
func roll_recruits() -> Array[Creature]:
	return on_side(Creature.Team.ENEMY).filter(func(c: Creature) -> bool:
		return c.is_down() and random.randi_range(1, 100) <= c.join_chance)


# --- Phases ---

func side_has_moves_left(side: Creature.Team) -> bool:
	return on_side(side).any(func(c: Creature) -> bool: return c.can_act())


## Moves on to the next phase and runs whatever happens as it starts.
func start_next_phase() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	match phase:
		Phase.PLAYER:
			phase = Phase.ENEMY
			_ready_side(Creature.Team.ENEMY)
		Phase.ENEMY:
			phase = Phase.OTHER
			_run_terrain(events)
		Phase.OTHER:
			phase = Phase.PLAYER
			round_number += 1
			_wear_off_weakening()
			_ready_side(Creature.Team.PLAYER)
	return events


func _ready_side(side: Creature.Team) -> void:
	for creature in on_side(side):
		creature.has_acted = false
		creature.shield = 0  # Shields last until their side's next phase.


func _wear_off_weakening() -> void:
	for creature in creatures:
		for stat: StringName in creature.weakened.keys():
			creature.weakened[stat]["rounds"] -= 1
			if creature.weakened[stat]["rounds"] <= 0:
				creature.weakened.erase(stat)


func _run_terrain(events: Array[Dictionary]) -> void:
	for creature in creatures:
		var terrain := map.terrain_at(creature.cell)
		if not creature.is_down() and terrain.acts_on_round(round_number):
			_change_hit_points(creature, terrain.other_phase_hit_points, events)


## Gives the end-of-map experience. Call once, after a victory.
func award_map_experience() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for creature in on_side(Creature.Team.PLAYER):
		_gain_experience(creature, tuning.experience_for_map, events)
	return events
