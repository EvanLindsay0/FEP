extends Control
## Placeholder title screen: the first thing the game shows.


func _unhandled_input(event: InputEvent) -> void:
	# "ui_cancel" is Godot's built-in action for the Esc key.
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
