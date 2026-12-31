extends Control
## Between battles: shows every creature the player has, and lets them choose
## which ones fight next.

const FIRST_MAP := preload("res://data/maps/first_battle.tres")
const TUNING := preload("res://data/battle_tuning.tres")

var team: PlayerTeam


func _ready() -> void:
	team = PlayerTeam.load_saved()
	if team == null:
		team = PlayerTeam.starting(FIRST_MAP)
	for creature in team.creatures:
		var card := CreatureCard.new(creature)
		card.pressed.connect(_toggle.bind(creature))
		card.focus_entered.connect(_show_details.bind(creature))
		card.mouse_entered.connect(_show_details.bind(creature))
		%Cards.add_child(card)
	%BattleButton.pressed.connect(_go_to.bind("res://scenes/battle.tscn"))
	%TitleButton.pressed.connect(_go_to.bind("res://scenes/title.tscn"))
	_refresh()
	_show_details(team.fighting[0])
	%BattleButton.grab_focus()


func _toggle(creature: Creature) -> void:
	if team.toggle(creature):
		_refresh()
		if not team.save():
			%Message.text = "Your team could not be saved. Check that your disk is not full."
	elif creature in team.fighting:
		%Message.text = "At least one creature has to fight."
	else:
		%Message.text = "Your team is full. Click a fighting creature to take it out first."


func _refresh() -> void:
	for card: CreatureCard in %Cards.get_children():
		card.show_order(team.fighting.find(card.creature) + 1)
	%Count.text = "%d of %d fighting" % [team.fighting.size(), team.slots]
	%Message.text = "Click a creature to put it in your team or take it out."


func _show_details(creature: Creature) -> void:
	%InfoPanel.show_creature(creature, TUNING.experience_per_level)
	var names := creature.moves.map(func(move: Move) -> String: return move.display_name)
	%Moves.text = "Moves: " + ", ".join(names)


func _go_to(scene: String) -> void:
	get_tree().change_scene_to_file(scene)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_to("res://scenes/title.tscn")
