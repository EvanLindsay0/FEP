class_name StoryScreen
extends Control
## Plays a conversation: the words appear in the box, and a click moves on.

signal _moved_on

const LETTERS_PER_SECOND := 55.0
## Whoever is listening is dimmed.
const LISTENING_TINT := Color(0.68, 0.7, 0.8)
const HERO := "hero"

var _skipped := false
var _typing: Tween


## Returns when the conversation is over or skipped. "[show starter]" shows the
## creature given here.
func play(scene: StoryScene, starter: CreatureSpecies = null) -> void:
	_skipped = false
	%HeroPortrait.hide()
	%OtherPortrait.hide()
	%CreaturePicture.hide()
	show()
	for step in StoryScript.parse(scene, starter):
		if step.has("instruction"):
			_follow(step["instruction"], step["value"], starter)
		elif not _skipped:
			await _say(step["speaker"], step["text"])
	hide()


## Skipping still follows the instructions, so the right backdrop is left behind.
func _follow(instruction: String, value: String, starter: CreatureSpecies) -> void:
	match instruction:
		"backdrop":
			_change_backdrop(StoryScript.backdrop(value))
		"enter":
			var portrait := %HeroPortrait if value == HERO else %OtherPortrait
			portrait.texture = StoryScript.character(value).portrait
			_appear(portrait)
		"leave":
			(%HeroPortrait if value == HERO else %OtherPortrait).hide()
		"show":
			var species := starter if value == "starter" else StoryScript.species(value)
			%CreaturePicture.texture = species.picture("idle")
			_appear(%CreaturePicture)
		"hide":
			%CreaturePicture.hide()


func _say(speaker: String, text: String) -> void:
	%NamePlate.visible = speaker != ""
	if speaker != "":
		%SpeakerName.text = StoryScript.character(speaker).display_name
	%HeroPortrait.self_modulate = Color.WHITE if speaker in ["", HERO] else LISTENING_TINT
	%OtherPortrait.self_modulate = LISTENING_TINT if speaker == HERO else Color.WHITE
	%Words.text = text
	%Words.visible_ratio = 0.0
	_typing = create_tween()
	_typing.tween_property(%Words, "visible_ratio", 1.0, text.length() / LETTERS_PER_SECOND)
	await _moved_on


func _change_backdrop(picture: Texture2D) -> void:
	if %Backdrop.texture and %Backdrop.texture != picture and not _skipped:
		# The old one fades out on top of the new one.
		%OldBackdrop.texture = %Backdrop.texture
		%OldBackdrop.modulate.a = 1.0
		create_tween().tween_property(%OldBackdrop, "modulate:a", 0.0, 0.8)
	%Backdrop.texture = picture


func _appear(picture: Control) -> void:
	picture.show()
	picture.modulate.a = 0.0
	create_tween().tween_property(picture, "modulate:a", 1.0, 0.3)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var clicked: bool = (event is InputEventMouseButton and event.pressed
			and event.button_index == MOUSE_BUTTON_LEFT)
	if clicked or (event.is_action_pressed("ui_accept") and not event.is_echo()):
		get_viewport().set_input_as_handled()
		if _typing and _typing.is_running():
			_typing.kill()
			%Words.visible_ratio = 1.0
		else:
			_moved_on.emit()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_skipped = true
		_moved_on.emit()
