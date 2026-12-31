class_name Creature
extends RefCounted
## One creature in a battle: its species plus everything that changes.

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

var _stats := {}


func _init(placement: CreaturePlacement, its_side: Team) -> void:
	species = placement.species
	side = its_side
	cell = placement.cell
	level = placement.level
	for stat in Stats.NAMES:
		# Starting above level 1 adds the average gain for the levels skipped.
		var gained := roundi(species.growth_chances.get(stat) * (level - 1) / 100.0)
		_stats[stat] = species.base_stats.get(stat) + gained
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
