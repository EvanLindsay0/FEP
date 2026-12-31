class_name CreatureView
extends Node2D
## Shows one creature on the board.
##
## The rules finish a whole move at once, so this keeps its own copy of the
## numbers and changes them as each event is played back.

enum Matchup { NONE, STRONG, WEAK }

const PICTURE_SIZE := 100.0
const FEET_Y := 20.0
const BAR := Rect2(-30, 17, 60, 15)
const STRONG_COLOR := Color(0.16, 0.56, 0.24)
const WEAK_COLOR := Color(0.38, 0.4, 0.5)

var creature: Creature
var hit_points: int
var max_hit_points: int
var shield: int
## Marker above the creature while the player weighs up an attack.
var matchup := Matchup.NONE:
	set(value):
		matchup = value
		_overlay.queue_redraw()
## Hit Points the attack being weighed up would take.
var at_risk := 0:
	set(value):
		at_risk = value
		_overlay.queue_redraw()

var _picture := CreaturePicture.new()
## Drawn above every creature, so that nothing covers the bars.
var _overlay := Node2D.new()


func _init(shown: Creature) -> void:
	creature = shown
	position = BattleBoard.center_of(creature.cell)
	_picture.position.y = FEET_Y
	_picture.setup(creature.species, PICTURE_SIZE, 1 if creature.side == Creature.Team.PLAYER else -1, true)
	add_child(_picture)
	_overlay.z_index = 1
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	refresh()


## Copies everything from the creature. Call when no events are left to play.
func refresh() -> void:
	hit_points = creature.hit_points
	max_hit_points = creature.max_hit_points()
	shield = creature.shield
	update_look()


func update_look() -> void:
	_picture.pose = CreaturePicture.Pose.DOWN if hit_points <= 0 else CreaturePicture.Pose.IDLE
	var is_done := hit_points > 0 and creature.has_acted
	_picture.modulate = Color(0.55, 0.55, 0.6) if is_done else Color.WHITE
	queue_redraw()
	_overlay.queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, 18), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 27.0, Color(0.05, 0.08, 0.02, 0.35))


func _draw_overlay() -> void:
	if hit_points <= 0:
		return
	HealthBar.paint(_overlay, BAR, hit_points, max_hit_points,
			HealthBar.TEAM_COLORS[creature.side], str(hit_points), at_risk)
	if shield > 0:
		_overlay.draw_arc(Vector2(0, -12), 34.0, 0, TAU, 40, Color(0.7, 0.92, 1.0, 0.9), 3.0, true)
	if not creature.weakened.is_empty():
		_overlay.draw_colored_polygon([Vector2(18, -30), Vector2(32, -30), Vector2(25, -18)], Color(0.85, 0.5, 1.0))
	if matchup != Matchup.NONE:
		_draw_matchup()


## A pill reading "Strong" with arrows up, or "Weak" with arrows down.
func _draw_matchup() -> void:
	var strong := matchup == Matchup.STRONG
	var color := STRONG_COLOR if strong else WEAK_COLOR
	var pill := StyleBoxFlat.new()
	pill.bg_color = color
	pill.border_color = Color(1.0, 0.86, 0.4) if strong else Color(0.8, 0.83, 0.9)
	pill.set_border_width_all(2)
	pill.set_corner_radius_all(11)
	var area := Rect2(-41, -66, 82, 23)
	# Creatures in the top row would push the marker off the board.
	if creature.cell.y == 0:
		area.position.y = -34
	_overlay.draw_style_box(pill, area)
	var up := -1.0 if strong else 1.0
	for i in 2:
		var middle := area.position + Vector2(14, 11.5 + (i * 7.0 - 3.5))
		_overlay.draw_polyline([middle + Vector2(-5, -2.5 * up), middle + Vector2(0, 2.5 * up),
				middle + Vector2(5, -2.5 * up)], Color.WHITE, 2.5, true)
	_overlay.draw_string(HealthBar.FONT, area.position + Vector2(24, 17), "Strong" if strong else "Weak",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)


func walk(path: Array[Vector2i]) -> void:
	for cell in path:
		var tween := create_tween()
		tween.tween_property(self, "position", BattleBoard.center_of(cell), 0.09)
		await tween.finished


func lunge_at(target: Vector2) -> void:
	var home := position
	_picture.pose = CreaturePicture.Pose.ATTACK
	var tween := create_tween()
	tween.tween_property(self, "position", home + (target - home).normalized() * 18.0, 0.1)
	tween.tween_property(self, "position", home, 0.14)
	await tween.finished
	_picture.pose = CreaturePicture.Pose.IDLE


func flash(color: Color) -> void:
	modulate = color
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.25)
