extends Control
## The prologue, apart from its battle: the opening, the choice of a starter
## and, once the battle is won, the ending.

@export var opening: StoryScene
@export var after_choice: StoryScene
@export var ending: StoryScene
## The creatures to choose from.
@export var starters: Array[CreatureSpecies] = []
@export var starter_level := 4


func _ready() -> void:
	%StarterChoice.hide()
	var team := PlayerTeam.load_saved()
	if team and team.chapter == PlayerTeam.PROLOGUE_ENDING:
		await _play_ending(team)
	else:
		await _play_opening()


func _play_opening() -> void:
	await %StoryScreen.play(opening)
	%StarterChoice.offer(starters)
	var species: CreatureSpecies = await %StarterChoice.chosen
	%StarterChoice.hide()
	# This is the moment a new game replaces an old save.
	if not PlayerTeam.with_starter(species, starter_level).save():
		%SaveProblem.show()
		return
	await %StoryScreen.play(after_choice, species)
	get_tree().change_scene_to_file("res://scenes/battle.tscn")


func _play_ending(team: PlayerTeam) -> void:
	await %StoryScreen.play(ending, team.creatures[0].species)
	team.chapter = PlayerTeam.OPTIONAL_MAPS
	if team.save():
		get_tree().change_scene_to_file(team.next_scene())
	else:
		%SaveProblem.show()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file("res://scenes/title.tscn")
