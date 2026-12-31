class_name BattleAI
extends RefCounted
## Decides what an enemy creature does on its turn.


## Returns {"cell": Vector2i, "move": Move or null, "target": Creature or null}.
static func choose_action(battle: Battle, creature: Creature) -> Dictionary:
	var start := creature.cell
	var best := {"cell": start, "move": null, "target": null}
	var best_score := 0.0
	for cell in battle.reachable_cells(creature):
		creature.cell = cell  # Try the square out; put back below.
		for move in creature.moves:
			for target in battle.valid_targets(creature, move):
				var score := _score(battle, creature, move, target)
				if score > best_score:
					best_score = score
					best = {"cell": cell, "move": move, "target": target}
	creature.cell = start
	if best["move"] == null:
		best["cell"] = _step_towards_player(battle, creature)
	return best


static func _score(battle: Battle, user: Creature, move: Move, target: Creature) -> float:
	var score := battle.map.terrain_at(user.cell).avoid_bonus * 0.02
	if move.is_attack():
		var expected := _expected_damage(battle, user, move, target)
		if expected <= 0.0:
			return 0.0
		score += expected
		var remaining := target.hit_points + target.shield
		if battle.damage_of(user, move, target) >= remaining:
			score += 15.0 * battle.hit_chance(user, move, target) / 100.0
		var answer := battle.strike_back_move(target, user)
		if answer:
			score -= 0.3 * _expected_damage(battle, target, answer, user)
		return maxf(score, 0.1)  # Any attack that can hurt beats doing nothing.
	match move.kind:
		Move.Kind.WEAKEN:
			if target.weakened.has(StringName(move.weakened_stat)):
				return 0.0
			return score + 4.0 * battle.hit_chance(user, move, target) / 100.0
		Move.Kind.HEAL:
			var missing := target.max_hit_points() - target.hit_points
			return score + minf(missing, battle.heal_amount(user, move))
		Move.Kind.REVIVE:
			return score + 20.0
		Move.Kind.SHIELD:
			# Worth it only once badly hurt.
			var hurt := target.hit_points * 2 <= target.max_hit_points()
			return score + 5.0 if hurt and target.shield == 0 else 0.0
	return 0.0


static func _expected_damage(battle: Battle, user: Creature, move: Move, target: Creature) -> float:
	var seen := battle.forecast(user, move, target)
	return seen["damage"] * seen["times"] * seen["hit"] / 100.0


static func _step_towards_player(battle: Battle, creature: Creature) -> Vector2i:
	const WHOLE_MAP := 999
	var costs := battle.travel_costs(creature, WHOLE_MAP)
	# Find the cheapest square that is next to a standing player creature.
	var goal := creature.cell
	var goal_cost := WHOLE_MAP
	for target in battle.on_side(Creature.Team.PLAYER):
		if target.is_down():
			continue
		for direction in Battle.DIRECTIONS:
			var cell := target.cell + direction
			if costs.get(cell, WHOLE_MAP) < goal_cost:
				goal = cell
				goal_cost = costs[cell]
	# Go as far along that path as this turn allows.
	var allowed := battle.reachable_cells(creature)
	var destination := creature.cell
	for cell in battle.path_to(creature, goal, WHOLE_MAP):
		if cell in allowed:
			destination = cell
	return destination
