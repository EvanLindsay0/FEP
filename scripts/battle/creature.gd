class_name Creature
extends RefCounted
## One creature: its species plus everything that changes.

enum Team { PLAYER, ENEMY }

const MAX_MOVES := 4

var species: CreatureSpecies
var side: Team
var cell: Vector2i
var level := 1
var experience := 0
var hit_points := 1
var moves: Array[Move] = []
var has_acted := false
## Damage the creature's shield can still absorb.
var shield := 0
## Weakened stats: name -> {"amount": int, "rounds": int}.
var weakened := {}
## Wild creatures only: whether it may ask to join after a victory, and the
## percent chance, which is set when it is knocked out.
var can_join := false
var join_chance := 0

var _stats := {}


func _init(placement: CreaturePlacement, its_side: Team) -> void:
	species = placement.species
	side = its_side
	cell = placement.cell
	level = placement.level
	for stat in Stats.NAMES:
		# Starting above level 1 adds the average gain for the levels skipped.
		var gained := roundi(species.growth_chances.get(stat) * (level - 1) / 100.0)
		_stats[stat] = maxi(1 if stat == &"hit_points" else 0,
				species.base_stats.get(stat) + gained + placement.stat_bonus)
	can_join = placement.can_join
	hit_points = max_hit_points()
	moves.assign(species.starting_moves.slice(0, MAX_MOVES))


func display_name() -> String:
	return species.display_name


func max_hit_points() -> int:
	return _stats[&"hit_points"]


## The stat as it counts right now, including any weakening.
func stat(stat_name: StringName) -> int:
	var value: int = _stats[stat_name]
	if weakened.has(stat_name):
		value = maxi(0, value - weakened[stat_name]["amount"])
	return value


## Overall strength: its level plus all its stats. Weakening does not count.
func power() -> int:
	var total := level
	for stat_name in Stats.NAMES:
		total += _stats[stat_name]
	return total


func raise_stat(stat_name: StringName) -> void:
	_stats[stat_name] += 1
	if stat_name == &"hit_points":
		hit_points += 1


func is_down() -> bool:
	return hit_points <= 0


func can_act() -> bool:
	return not is_down() and not has_acted


func is_enemy_of(other: Creature) -> bool:
	return side != other.side


func distance_to(other: Creature) -> int:
	return grid_distance(cell, other.cell)


static func grid_distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


# --- Saving ---

## What is kept between battles. Health is not: every battle starts at full.
func to_save() -> Dictionary:
	var stats := {}
	for stat_name in Stats.NAMES:
		stats[String(stat_name)] = _stats[stat_name]
	return {
		"species": species.resource_path,
		"level": level,
		"experience": experience,
		"stats": stats,
		"moves": moves.map(func(move: Move) -> String: return move.resource_path),
	}


## A healthy creature on the player's side, or null if the data makes no sense.
static func from_save(data: Variant) -> Creature:
	if not (data is Dictionary and data.get("stats") is Dictionary and data.get("moves") is Array):
		return null
	var placement := CreaturePlacement.new()
	placement.species = _load_saved(data.get("species")) as CreatureSpecies
	if placement.species == null or not _is_count(data.get("level"), 1):
		return null
	placement.level = int(data["level"])
	var creature := Creature.new(placement, Team.PLAYER)
	if not _is_count(data.get("experience"), 0):
		return null
	creature.experience = int(data["experience"])
	for stat_name in Stats.NAMES:
		var value: Variant = data["stats"].get(String(stat_name))
		if not _is_count(value, 1 if stat_name == &"hit_points" else 0):
			return null
		creature._stats[stat_name] = int(value)
	creature.hit_points = creature.max_hit_points()
	creature.moves.clear()
	for path: Variant in data["moves"].slice(0, MAX_MOVES):
		var move := _load_saved(path) as Move
		if move == null:
			return null
		creature.moves.append(move)
	return creature


static func _load_saved(path: Variant) -> Resource:
	return load(path) if path is String and ResourceLoader.exists(path) else null


## Numbers read from a file always come back as float.
static func _is_count(value: Variant, lowest: int) -> bool:
	return (value is float or value is int) and value >= lowest
