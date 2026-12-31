class_name CreaturePicture
extends Node2D
## Draws a creature from its art folder. Its position is where the feet are.
##
## Only idle.png is needed. Without a picture for a pose, the idle picture is
## leaned, squashed or tipped over instead, so better art can be added one file
## at a time.

enum Pose { IDLE, WIND_UP, ATTACK, HURT, DOWN }

## Where the feet are in every picture, as a share of its height from the top.
const FEET := 0.92
const FILES := {
	Pose.IDLE: "idle", Pose.WIND_UP: "idle", Pose.ATTACK: "attack",
	Pose.HURT: "hurt", Pose.DOWN: "down",
}
## Lean in radians, used when a pose has no picture of its own.
const LEANS := {
	Pose.IDLE: 0.0, Pose.WIND_UP: -0.13, Pose.ATTACK: 0.2, Pose.HURT: -0.2, Pose.DOWN: -1.45,
}
const DOWN_TINT := Color(0.62, 0.62, 0.7)

var pose := Pose.IDLE:
	set(value):
		if value != pose:
			pose = value
			_show_pose()

var _species: CreatureSpecies
var _size := 100.0
var _facing := 1
var _on_map := false
var _sprite := Sprite2D.new()
var _time := randf() * TAU


func _init() -> void:
	add_child(_sprite)


## "facing" is 1 for right and -1 for left. The pictures all face right.
func setup(species: CreatureSpecies, size: float, facing: int, on_map := false) -> void:
	_species = species
	_size = size
	_facing = facing
	_on_map = on_map
	_show_pose()


func _show_pose() -> void:
	var own_picture := _species.picture(FILES[pose])
	if own_picture == null or (pose == Pose.IDLE and _on_map):
		var standing := _species.picture("map") if _on_map else null
		_sprite.texture = standing if standing else _species.picture("idle")
	else:
		_sprite.texture = own_picture
	var has_own_pose: bool = own_picture != null and FILES[pose] != "idle"
	rotation = 0.0 if has_own_pose else LEANS[pose] * _facing
	# Tipping over about the feet would leave the body floating beside them.
	_sprite.position = Vector2.ZERO
	if pose == Pose.DOWN and not has_own_pose:
		_sprite.position = Vector2(-0.14 * _size * _facing, 0.3 * _size)
	_sprite.modulate = DOWN_TINT if pose == Pose.DOWN else Color.WHITE
	_sprite.flip_h = _facing < 0
	_sprite.offset.y = _sprite.texture.get_height() * (0.5 - FEET)
	_sprite.scale = Vector2.ONE * _size / _sprite.texture.get_height()


func _process(delta: float) -> void:
	if _sprite.texture == null:
		return
	_time += delta * 3.0
	var breath := sin(_time) * 0.015 if pose == Pose.IDLE else 0.0
	_sprite.scale = Vector2(1.0 - breath, 1.0 + breath) * _size / _sprite.texture.get_height()
