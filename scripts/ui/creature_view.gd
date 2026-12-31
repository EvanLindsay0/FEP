class_name CreatureView
extends Node2D
## Shows one creature on the board.
##
## The rules finish a whole move at once, so this keeps its own copy of the
## numbers and changes them as each event is played back.

const TEAM_COLORS := {
	Creature.Team.PLAYER: Color(0.35, 0.65, 1.0),
	Creature.Team.ENEMY: Color(1.0, 0.4, 0.35),
}

var creature: Creature
var hit_points: int
var max_hit_points: int
var shield: int

var _sprite := Sprite2D.new()
var _time := randf() * TAU


func _init(shown: Creature) -> void:
	creature = shown
	position = BattleBoard.center_of(creature.cell)
	_sprite.texture = creature.species.sprite
	_sprite.flip_h = creature.side == Creature.Team.ENEMY
	add_child(_sprite)
	refresh()


## Copies everything from the creature. Call when no events are left to play.
func refresh() -> void:
	hit_points = creature.hit_points
	max_hit_points = creature.max_hit_points()
	shield = creature.shield
	update_look()


func update_look() -> void:
	var down := hit_points <= 0
	_sprite.rotation = PI / 2 if down else 0.0
	_sprite.modulate = Color.WHITE
	if down:
		_sprite.modulate = Color(0.5, 0.5, 0.58)
	elif creature.has_acted:
		_sprite.modulate = Color(0.62, 0.62, 0.62)
	z_index = 0 if down else 1
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta * 4.0
	# A small idle bob, standing in for real animation.
	_sprite.position.y = 0.0 if hit_points <= 0 else roundf(sin(_time) * 0.9) - 2.0


func _draw() -> void:
	if hit_points <= 0:
		return
	draw_rect(Rect2(-12, 11, 24, 4), Color(0.09, 0.1, 0.16))
	var filled := ceilf(22.0 * hit_points / max_hit_points)
	draw_rect(Rect2(-11, 12, filled, 2), TEAM_COLORS[creature.side])
	if shield > 0:
		draw_arc(Vector2(0, -2), 15.0, 0, TAU, 24, Color(0.6, 0.9, 1.0), 1.0)
	if not creature.weakened.is_empty():
		draw_colored_polygon([Vector2(9, -14), Vector2(15, -14), Vector2(12, -9)], Color(0.85, 0.5, 1.0))


func walk(path: Array[Vector2i]) -> void:
	for cell in path:
		var tween := create_tween()
		tween.tween_property(self, "position", BattleBoard.center_of(cell), 0.09)
		await tween.finished


func lunge_at(target: Vector2) -> void:
	var home := position
	var tween := create_tween()
	tween.tween_property(self, "position", home + (target - home).normalized() * 9.0, 0.1)
	tween.tween_property(self, "position", home, 0.14)
	await tween.finished


func flash(color: Color) -> void:
	modulate = color
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.25)
