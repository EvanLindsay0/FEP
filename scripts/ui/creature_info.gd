class_name CreatureInfo
extends PanelContainer
## The details of one creature: name, type, level, health, experience and stats.

const EXPERIENCE_COLOR := Color(0.93, 0.69, 0.2)
const QUIET_COLOR := Color(0.72, 0.77, 0.9)
const WEAKENED_COLOR := Color(0.88, 0.62, 1.0)
const TILE_COLOR := Color(0.19, 0.22, 0.34)

var _icon := TextureRect.new()
var _name := _label(23)
var _level := _label(19, QUIET_COLOR)
var _health := HealthBar.new()
var _experience := HealthBar.new()
var _experience_row: Control
var _wild_note := _label(18, QUIET_COLOR)
## The number in each stat's tile.
var _values: Dictionary[StringName, Label] = {}


func _init() -> void:
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 7)
	add_child(lines)

	var heading := HBoxContainer.new()
	_icon.custom_minimum_size = Vector2(30, 30)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_name.size_flags_horizontal = SIZE_EXPAND_FILL
	for part: Control in [_icon, _name, _level]:
		heading.add_child(part)
	lines.add_child(heading)

	lines.add_child(_bar_row("HP", _health))
	_experience_row = _bar_row("EXP", _experience)
	lines.add_child(_experience_row)
	# Takes the place of the experience bar, so the stats never shift.
	_wild_note.custom_minimum_size.y = 24
	_wild_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lines.add_child(_wild_note)

	var tiles := GridContainer.new()
	tiles.columns = 2
	tiles.add_theme_constant_override("h_separation", 6)
	tiles.add_theme_constant_override("v_separation", 4)
	for stat: StringName in Stats.NAMES.slice(1) + [&"movement"]:
		tiles.add_child(_tile(stat))
	lines.add_child(tiles)


func show_creature(creature: Creature, experience_per_level: int) -> void:
	_icon.texture = creature.species.type.icon
	_name.text = creature.display_name()
	_level.text = "%s  Lv %d" % [creature.species.type.display_name, creature.level]
	_health.note = "  +%d shield" % creature.shield if creature.shield > 0 else ""
	_health.setup(creature.hit_points, creature.max_hit_points(), creature.side)
	var is_ours := creature.side == Creature.Team.PLAYER
	_experience_row.visible = is_ours
	_wild_note.visible = not is_ours
	_wild_note.text = "Wild, may ask to join" if creature.can_join else "Wild creature"
	_experience.color = EXPERIENCE_COLOR
	_experience.max_value = experience_per_level
	_experience.value = creature.experience
	for stat in _values:
		var is_weakened := creature.weakened.has(stat)
		var value := creature.species.movement if stat == &"movement" else creature.stat(stat)
		_values[stat].text = str(value)
		_values[stat].add_theme_color_override("font_color", WEAKENED_COLOR if is_weakened else Color.WHITE)


func _bar_row(title: String, bar: HealthBar) -> Control:
	var row := HBoxContainer.new()
	var label := _label(18, QUIET_COLOR)
	label.text = title
	label.custom_minimum_size.x = 34
	bar.custom_minimum_size.y = 24
	bar.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(bar)
	return row


## A box with the stat's name on the left and its number on the right.
func _tile(stat: StringName) -> Control:
	var tile := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = TILE_COLOR
	box.set_corner_radius_all(4)
	box.content_margin_left = 8
	box.content_margin_right = 8
	tile.add_theme_stylebox_override("panel", box)
	tile.custom_minimum_size.y = 27
	tile.size_flags_horizontal = SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	var title := _label(18, QUIET_COLOR)
	title.text = String(stat).capitalize()
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	_values[stat] = _label(21)
	_values[stat].add_theme_font_override("font", HealthBar.FONT)
	row.add_child(title)
	row.add_child(_values[stat])
	tile.add_child(row)
	return tile


static func _label(font_size: int, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
