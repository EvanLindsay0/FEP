class_name StarterChoice
extends Control
## Shows the starter creatures side by side. The player picks one, then confirms.

signal chosen(species: CreatureSpecies)

const CARD_SIZE := Vector2(384, 500)

var _picked: CreatureSpecies
var _picked_card: Button


func offer(starters: Array[CreatureSpecies]) -> void:
	for species in starters:
		var card := _make_card(species)
		card.pressed.connect(_pick.bind(species, card))
		%Cards.add_child(card)
	%YesButton.pressed.connect(func() -> void: chosen.emit(_picked))
	%NoButton.pressed.connect(_go_back)
	%Confirm.hide()
	show()
	%Cards.get_child(0).grab_focus()


func _pick(species: CreatureSpecies, card: Button) -> void:
	_picked = species
	_picked_card = card
	%Question.text = "Choose %s?" % species.display_name
	%QuestionPicture.texture = species.picture("idle")
	%YesButton.text = "Yes, make a pact with %s" % species.display_name
	%Confirm.show()
	%YesButton.grab_focus()


func _go_back() -> void:
	%Confirm.hide()
	_picked_card.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if %Confirm.is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()


func _make_card(species: CreatureSpecies) -> Button:
	var card := Button.new()
	card.custom_minimum_size = CARD_SIZE
	var lines := VBoxContainer.new()
	lines.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 18)
	lines.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(lines)

	var picture := TextureRect.new()
	picture.texture = species.picture("idle")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = SIZE_EXPAND_FILL
	lines.add_child(picture)

	var heading := HBoxContainer.new()
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	var icon := TextureRect.new()
	icon.texture = species.type.icon
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(34, 34)
	heading.add_child(icon)
	heading.add_child(_label(species.display_name, 30))
	lines.add_child(heading)

	lines.add_child(_label("%s type\nStrong against %s, weak against %s" % [
			species.type.display_name, ", ".join(species.type.strong_against),
			", ".join(species.type.weak_against)], 19, CreatureInfo.QUIET_COLOR))
	lines.add_child(_label(species.description, 21))
	for part in lines.get_children() + heading.get_children():
		part.mouse_filter = MOUSE_FILTER_IGNORE
	return card


static func _label(text: String, font_size: int, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font_size < 30:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
