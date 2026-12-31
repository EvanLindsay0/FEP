class_name Engagement
extends Control
## The mini-cutscene for one engagement: two large creatures act out the events
## of a move and any strike-back. A click or Enter skips to the end.

## The kinds of event a cutscene can act out.
const EVENT_TYPES: Array[String] = ["attack", "support", "miss", "damage", "knockout",
		"hit_points", "shield", "weaken", "revive"]
const LEFT_SPOT := Vector2(375, 590)
const RIGHT_SPOT := Vector2(905, 590)
const CENTER := Vector2(640, 440)
const STRONG_COLOR := Color(1.0, 0.82, 0.25)
const WEAK_COLOR := Color(0.72, 0.78, 0.9)
const BOLD := preload("res://assets/ui/font/AlegreyaSans-Bold.ttf")

var _fighters: Dictionary[Creature, Fighter] = {}
var _panels: Dictionary[Creature, FighterPanel] = {}
var _skipping := false
var _tween: Tween
var _move: Move
var _user: Creature
var _glow := _make_glow()

@onready var _stage: Node2D = %Stage


## "seen" gives each creature's Hit Points before the move, as {"hp": int, "max": int}.
func play(events: Array[Dictionary], scenery: Texture2D, seen: Dictionary) -> void:
	_user = events[0]["user"]
	var target: Creature = events[0]["target"]
	# The player's side is on the left. Two of the same side: the user is.
	var left := target if _user.side != target.side and target.side == Creature.Team.PLAYER else _user
	var right := _user if left == target else target
	_skipping = false
	_fighters = {left: %Left, right: %Right}
	_panels = {left: %LeftPanel, right: %RightPanel}
	%Scenery.texture = scenery
	%MoveName.text = ""
	%MoveIcon.texture = null
	for creature: Creature in _fighters:
		_fighters[creature].setup(creature.species, 1 if creature == left else -1, seen[creature]["hp"] <= 0)
		_panels[creature].setup(creature, seen[creature]["hp"], seen[creature]["max"])
	_look_at(CENTER, 1.0)
	show()
	await _enter()
	var index := 0
	while index < events.size() and not _skipping:
		var event := events[index]
		index += 1
		match event["type"]:
			"attack":
				# What an attack leads to is always the very next event.
				await _attack(event, events[index])
				index += 1
			"support":
				await _support(event)
			"knockout":
				await _knock_out(event["target"])
			_:
				await _show_result(event)
	await _wait(0.45)
	hide()
	for effect in %Effects.get_children() + %Words.get_children():
		effect.queue_free()


func _input(event: InputEvent) -> void:
	if not visible or _skipping:
		return
	var clicked: bool = event is InputEventMouseButton and event.pressed
	if clicked or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_skipping = true
		if _tween and _tween.is_running():
			_tween.custom_step(100.0)


# --- Acting it out ---

func _enter() -> void:
	%Left.position = LEFT_SPOT - Vector2(260, 0)
	%Right.position = RIGHT_SPOT + Vector2(260, 0)
	modulate = Color(1, 1, 1, 0)
	var tween := _start().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	tween.tween_property(%Left, "position", LEFT_SPOT, 0.45)
	tween.tween_property(%Right, "position", RIGHT_SPOT, 0.45)
	await tween.finished
	await _wait(0.15)


func _attack(event: Dictionary, result: Dictionary) -> void:
	_announce(event)
	var fighter := _fighters[_user]
	var victim := _fighters[event["target"]]
	var home := fighter.position
	fighter.picture.pose = CreaturePicture.Pose.WIND_UP
	var tween := _start().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(fighter, "position", home - Vector2(fighter.facing * 45, 0), 0.32)
	_zoom(tween, home.lerp(CENTER, 0.6) - Vector2(0, 60), 1.12, 0.32)
	await tween.finished
	if _skipping:
		return
	fighter.picture.pose = CreaturePicture.Pose.ATTACK
	if _move.kind == Move.Kind.PHYSICAL and _move.max_range == 1:
		tween = _start().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(fighter, "position", victim.position - Vector2(fighter.facing * 250, 0), 0.17)
		await tween.finished
	else:
		await _throw(fighter, victim)
	if _skipping:
		return
	await _show_result(result)
	if _skipping:
		return
	fighter.picture.pose = CreaturePicture.Pose.IDLE
	tween = _start().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(fighter, "position", home, 0.25)
	_zoom(tween, CENTER, 1.0, 0.25)
	await tween.finished


## Sends a glowing ball of the move's type across.
func _throw(fighter: Fighter, victim: Fighter) -> void:
	var ball := Sprite2D.new()
	ball.texture = _glow
	ball.modulate = _move.type.color
	ball.scale = Vector2.ONE * 0.9
	ball.position = fighter.chest() + Vector2(fighter.facing * 130, 0)
	var core := Sprite2D.new()
	core.texture = _glow
	core.modulate = Color(1.5, 1.5, 1.5)
	core.scale = Vector2.ONE * 0.45
	ball.add_child(core)
	%Effects.add_child(ball)
	var trail := _make_particles(_move.type.color, 40, 60.0)
	trail.one_shot = false
	trail.explosiveness = 0.0
	trail.local_coords = false
	ball.add_child(trail)
	trail.emitting = true
	var tween := _start()
	tween.tween_property(ball, "position", victim.chest(), 0.34)
	await tween.finished
	ball.queue_free()


func _support(event: Dictionary) -> void:
	_announce(event)
	var fighter := _fighters[_user]
	fighter.picture.pose = CreaturePicture.Pose.WIND_UP
	var tween := _start().set_parallel().set_trans(Tween.TRANS_SINE)
	_zoom(tween, CENTER - Vector2(0, 40), 1.1, 0.4)
	await tween.finished
	if _skipping:
		return
	fighter.picture.pose = CreaturePicture.Pose.ATTACK
	await _throw(fighter, _fighters[event["target"]])
	fighter.picture.pose = CreaturePicture.Pose.IDLE


func _show_result(event: Dictionary) -> void:
	if _skipping:
		return
	var creature: Creature = event["target"]
	var fighter := _fighters[creature]
	match event["type"]:
		"miss":
			var home := fighter.position
			_write(creature, "Missed", Color.WHITE)
			var tween := _start().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tween.tween_property(fighter, "position", home - Vector2(fighter.facing * 70, 0), 0.14)
			tween.tween_property(fighter, "position", home, 0.3)
			await tween.finished
		"damage":
			await _show_damage(event)
		"hit_points", "revive":
			var text := "Revived" if event["type"] == "revive" else "%+d" % event["change"]
			fighter.picture.pose = CreaturePicture.Pose.IDLE
			_burst(fighter.chest(), 40, 1.2)
			_write(creature, text, Color(0.6, 1.0, 0.6))
			await _move_health(creature, event["hit_points"])
			await _wait(0.4)
		"shield":
			_burst(fighter.chest(), 30, 2.0)
			_write(creature, "Shield %d" % event["shield"], Color(0.7, 0.92, 1.0))
			await _wait(0.8)
		"weaken":
			fighter.picture.pose = CreaturePicture.Pose.HURT
			_burst(fighter.chest(), 25, 1.0)
			_write(creature, "%s -%d" % [Stats.LABELS[event["stat"]], event["amount"]], Color(0.88, 0.7, 1.0))
			await _wait(0.8)
			fighter.picture.pose = CreaturePicture.Pose.IDLE


func _show_damage(event: Dictionary) -> void:
	var creature: Creature = event["target"]
	var fighter := _fighters[creature]
	var home := fighter.position
	var strong: bool = event["type_multiplier"] > 1.0
	var weak: bool = event["type_multiplier"] < 1.0
	fighter.picture.pose = CreaturePicture.Pose.HURT
	fighter.modulate = Color(2.0, 1.5, 1.4)
	_burst(fighter.chest(), 80 if strong else (14 if weak else 36), 2.6 if strong else (0.8 if weak else 1.5))
	var text := str(event["amount"])
	if event["critical"]:
		text = "Critical! " + text
	if event["absorbed"] > 0:
		text += " (%d blocked)" % event["absorbed"]
	_write(creature, text, Color.WHITE, 62 if not weak else 46)
	if strong:
		_write(creature, "Strong hit!", STRONG_COLOR, 44, -72.0)
	elif weak:
		_write(creature, "Weak hit", WEAK_COLOR, 34, -56.0)
	var force := 16.0 if strong or event["critical"] else (3.0 if weak else 8.0)
	var tween := _start().set_parallel()
	tween.tween_property(fighter, "modulate", Color.WHITE, 0.3)
	tween.tween_property(fighter, "position", home - Vector2(fighter.facing * force * 4.0, 0), 0.12)
	tween.tween_method(_shake.bind(_stage.position), force, 0.0, 0.35)
	tween.tween_property(_panels[creature].health, "value", float(event["hit_points"]), 0.45)
	await tween.finished
	if _skipping:
		return
	tween = _start()
	tween.tween_property(fighter, "position", home, 0.2)
	await tween.finished
	await _wait(0.2)
	if event["hit_points"] > 0:
		fighter.picture.pose = CreaturePicture.Pose.IDLE


func _knock_out(creature: Creature) -> void:
	var fighter := _fighters[creature]
	fighter.picture.pose = CreaturePicture.Pose.DOWN
	_write(creature, "Knocked out", Color(1.0, 0.75, 0.7), 44)
	var tween := _start()
	tween.tween_property(fighter, "modulate", Color(0.6, 0.6, 0.68), 0.7)
	await tween.finished


# --- Tools ---

func _announce(event: Dictionary) -> void:
	_move = event["move"]
	_user = event["user"]
	%MoveIcon.texture = _move.type.icon
	%MoveName.text = "%s uses %s" % [_user.display_name(), _move.display_name]


## Starts a tween that a skip can finish early.
func _start() -> Tween:
	_tween = create_tween()
	if _skipping:
		_tween.set_speed_scale(1000.0)
	return _tween


func _wait(seconds: float) -> void:
	var tween := _start()
	tween.tween_interval(seconds)
	await tween.finished


func _move_health(creature: Creature, hit_points: int) -> void:
	var tween := _start()
	tween.tween_property(_panels[creature].health, "value", float(hit_points), 0.45)
	await tween.finished


## Moves the "camera": the stage is scaled so that the focus is mid-screen.
func _look_at(focus: Vector2, zoom: float) -> void:
	_stage.scale = Vector2.ONE * zoom
	_stage.position = CENTER - focus * zoom


func _zoom(tween: Tween, focus: Vector2, zoom: float, seconds: float) -> void:
	tween.tween_property(_stage, "scale", Vector2.ONE * zoom, seconds)
	tween.tween_property(_stage, "position", CENTER - focus * zoom, seconds)


func _shake(force: float, around: Vector2) -> void:
	_stage.position = around + Vector2(randf_range(-force, force), randf_range(-force, force))


func _write(creature: Creature, text: String, color: Color, font_size := 46, rise := 0.0) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", BOLD)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.08))
	label.add_theme_constant_override("outline_size", 14)
	%Words.add_child(label)
	var spot := _stage.transform * (_fighters[creature].position + Vector2(0, -400)) + Vector2(0, rise)
	var width := label.get_minimum_size().x
	label.position = Vector2(clampf(spot.x - width / 2.0, 20.0, 1260.0 - width), maxf(spot.y, 205.0 + rise))
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 28.0, 0.9)
	tween.tween_property(label, "modulate:a", 0.0, 0.2)
	tween.tween_callback(label.queue_free)


func _burst(at: Vector2, amount: int, strength: float) -> void:
	var particles := _make_particles(_move.type.color, amount, 260.0 * strength)
	particles.position = at
	particles.finished.connect(particles.queue_free)
	%Effects.add_child(particles)
	particles.emitting = true
	var flash := Sprite2D.new()
	flash.texture = _glow
	flash.modulate = _move.type.color.lightened(0.4)
	flash.position = at
	%Effects.add_child(flash)
	var tween := flash.create_tween().set_parallel()
	tween.tween_property(flash, "scale", Vector2.ONE * (1.5 + strength), 0.3).from(Vector2.ONE * 0.4)
	tween.tween_property(flash, "modulate:a", 0.0, 0.3)
	tween.chain().tween_callback(flash.queue_free)


func _make_particles(color: Color, amount: int, speed: float) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.amount = amount
	particles.lifetime = 0.7
	particles.texture = _glow
	particles.direction = Vector2.UP
	particles.spread = 180.0
	particles.gravity = Vector2(0, 320)
	particles.initial_velocity_min = speed * 0.3
	particles.initial_velocity_max = speed
	particles.scale_amount_min = 0.08
	particles.scale_amount_max = 0.24
	particles.color = color.lightened(0.25)
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	particles.scale_amount_curve = fade
	return particles


func _make_glow() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = [0.0, 0.45, 1.0]
	gradient.colors = [Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)]
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 128
	texture.height = 128
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture
