extends Control
## Placeholder title screen: the first thing the game shows.

const FIRST_MAP := preload("res://data/maps/first_battle.tres")


func _ready() -> void:
	%ContinueButton.pressed.connect(_go_to_team)
	%NewGameButton.pressed.connect(_new_game)
	%StartOverButton.pressed.connect(_start_over)
	%KeepButton.pressed.connect(_show_choices)
	_show_choices()


func _show_choices() -> void:
	var can_continue := PlayerTeam.load_saved() != null
	%Note.visible = PlayerTeam.has_save() and not can_continue
	%Note.text = "Your saved team could not be read."
	%ContinueButton.visible = can_continue
	%Hint.text = "Press Esc to quit"
	%NewGameButton.show()
	%StartOverButton.hide()
	%KeepButton.hide()
	(%ContinueButton if can_continue else %NewGameButton).grab_focus()


func _new_game() -> void:
	if not PlayerTeam.has_save():
		_start_over()
		return
	%Hint.text = "Press Esc to go back"
	%Note.text = "Starting over erases your saved team for good."
	%Note.show()
	%ContinueButton.hide()
	%NewGameButton.hide()
	%StartOverButton.show()
	%KeepButton.show()
	%KeepButton.grab_focus()


func _start_over() -> void:
	if PlayerTeam.starting(FIRST_MAP).save():
		_go_to_team()
	else:
		%Note.text = "A new game could not be saved. Check that your disk is not full."
		%Note.show()


func _go_to_team() -> void:
	get_tree().change_scene_to_file("res://scenes/team.tscn")


func _unhandled_input(event: InputEvent) -> void:
	# "ui_cancel" is Godot's built-in action for the Esc key.
	if event.is_action_pressed("ui_cancel"):
		if %KeepButton.visible:
			_show_choices()
		else:
			get_tree().quit()
