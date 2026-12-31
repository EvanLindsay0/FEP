class_name FighterPanel
extends PanelContainer
## Name, type and Hit Points of one creature in a cutscene.

var health := HealthBar.new()

var _icon := TextureRect.new()
var _name := Label.new()


func _init() -> void:
	var lines := VBoxContainer.new()
	var heading := HBoxContainer.new()
	add_child(lines)
	lines.add_child(heading)
	lines.add_child(health)
	heading.add_child(_icon)
	heading.add_child(_name)
	_icon.custom_minimum_size = Vector2(34, 34)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_name.add_theme_font_size_override("font_size", 25)
	health.custom_minimum_size.y = 32


func setup(creature: Creature, hit_points: int, max_hit_points: int) -> void:
	_icon.texture = creature.species.type.icon
	_name.text = "%s  Lv %d" % [creature.display_name(), creature.level]
	health.setup(hit_points, max_hit_points, creature.side)
