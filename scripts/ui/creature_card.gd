class_name CreatureCard
extends Button
## A creature on the team screen. Gold means it fights in the next battle.

const SIZE := Vector2(216, 212)
const FIGHTING_COLOR := Color(1.0, 0.8, 0.3)

var creature: Creature

var _badge := Label.new()


func _init(shown: Creature) -> void:
	creature = shown
	custom_minimum_size = SIZE

	var picture := TextureRect.new()
	picture.texture = creature.species.picture("idle")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_place(picture, Rect2(33, 22, 150, 150))

	var icon := TextureRect.new()
	icon.texture = creature.species.type.icon
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_place(icon, Rect2(10, 178, 26, 26))

	var title := Label.new()
	title.text = creature.display_name()
	_place(title, Rect2(42, 176, 110, 30))

	var level := Label.new()
	level.text = "Lv %d" % creature.level
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(level, Rect2(140, 176, 66, 30))

	_badge.add_theme_color_override("font_color", FIGHTING_COLOR)
	_badge.add_theme_font_size_override("font_size", 18)
	_place(_badge, Rect2(10, 4, 196, 26))


## Order counts from 1. 0 means it is not fighting.
func show_order(order: int) -> void:
	_badge.text = "Fighting (%d)" % order if order > 0 else ""
	for state: String in ["normal", "hover", "pressed"]:
		remove_theme_stylebox_override(state)
		if order > 0:
			var box := get_theme_stylebox(state, "Button").duplicate() as StyleBoxFlat
			box.border_color = FIGHTING_COLOR
			box.set_border_width_all(3)
			add_theme_stylebox_override(state, box)


func _place(part: Control, area: Rect2) -> void:
	part.position = area.position
	part.size = area.size
	part.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(part)
