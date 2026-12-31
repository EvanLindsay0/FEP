extends Control
## Placeholder title screen: the first thing the game shows.


func _ready() -> void:
	%StartButton.pressed.connect(_start_battle)
	%StartButton.grab_focus()


func _start_battle() -> void:
	get_tree().change_scene_to_file("res://scenes/battle.tscn")


func _unhandled_input(event: InputEvent) -> void:
	# "ui_cancel" is Godot's built-in action for the Esc key.
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
