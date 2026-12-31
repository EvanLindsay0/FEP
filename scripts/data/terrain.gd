class_name Terrain
extends Resource
## A kind of square. Each is a file in data/terrain.

@export var display_name := ""
@export_multiline var description := ""
## Drawn on top of the map's ground. Leave empty for bare ground.
@export var texture: Texture2D
@export var passable := true
@export var move_cost := 1
## Makes a creature standing here harder to hit.
@export var avoid_bonus := 0
## Hit Points gained (or lost, if negative) by a creature here in the Other Phase.
@export var other_phase_hit_points := 0
## 1 means every round, 2 means every second round, and so on.
@export_range(1, 10) var every_rounds := 1


func acts_on_round(round_number: int) -> bool:
	return other_phase_hit_points != 0 and round_number % every_rounds == 0
