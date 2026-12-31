class_name PlayerTeam
extends RefCounted
## Every creature the player has, and which of them fight. Saved between battles.

const SAVE_PATH := "user://team.json"
const SAVE_VERSION := 1
## How many creatures can fight at once when the game begins.
const STARTING_SLOTS := 3
## How far the story has come. Saves from before the prologue have none, and
## carry on at the optional maps.
const PROLOGUE_BATTLE := "prologue_battle"
const PROLOGUE_ENDING := "prologue_ending"
const OPTIONAL_MAPS := "optional_maps"
const NEXT_SCENES := {
	PROLOGUE_BATTLE: "res://scenes/battle.tscn",
	PROLOGUE_ENDING: "res://scenes/prologue.tscn",
	OPTIONAL_MAPS: "res://scenes/team.tscn",
}

var creatures: Array[Creature] = []
## The ones that go into battle, in the order of the starting squares.
var fighting: Array[Creature] = []
var slots := STARTING_SLOTS
var chapter := OPTIONAL_MAPS


## The team a new game begins with, once the player has chosen a starter.
static func with_starter(species: CreatureSpecies, level: int) -> PlayerTeam:
	var placement := CreaturePlacement.new()
	placement.species = species
	placement.level = level
	var team := PlayerTeam.new()
	team.creatures.append(Creature.new(placement, Creature.Team.PLAYER))
	team.fighting.append(team.creatures[0])
	team.chapter = PROLOGUE_BATTLE
	return team


## A ready-made team, for running a battle straight from Godot without a save.
static func starting(map: BattleMap) -> PlayerTeam:
	var team := PlayerTeam.new()
	for placement in map.player_creatures:
		var creature := Creature.new(placement, Creature.Team.PLAYER)
		team.creatures.append(creature)
		if team.has_room():
			team.fighting.append(creature)
	return team


## Where to carry on from.
func next_scene() -> String:
	return NEXT_SCENES[chapter]


func has_room() -> bool:
	return fighting.size() < slots


## Adds a wild creature, healed. Returns whether there was room for it to fight.
func add(wild: Creature) -> bool:
	var creature := Creature.from_save(wild.to_save())
	creatures.append(creature)
	if not has_room():
		return false
	fighting.append(creature)
	return true


## Puts a creature in or takes it out of the fighting team. Returns false if the
## team is full, or would be left empty.
func toggle(creature: Creature) -> bool:
	if creature in fighting:
		if fighting.size() == 1:
			return false
		fighting.erase(creature)
		return true
	if not has_room():
		return false
	fighting.append(creature)
	return true


# --- Saving ---

## Returns whether it worked.
func save(path := SAVE_PATH) -> bool:
	var data := {
		"version": SAVE_VERSION,
		"slots": slots,
		"chapter": chapter,
		"creatures": creatures.map(func(c: Creature) -> Dictionary: return c.to_save()),
		"fighting": fighting.map(func(c: Creature) -> int: return creatures.find(c)),
	}
	# Written beside the old save first, so a crash half-way cannot ruin it.
	var unfinished := path + ".new"
	var file := FileAccess.open(unfinished, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return written and DirAccess.rename_absolute(unfinished, path) == OK


static func has_save(path := SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


## The saved team, or null if there is none or it cannot be read.
static func load_saved(path := SAVE_PATH) -> PlayerTeam:
	if not has_save(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return null
	var data: Dictionary = json.data
	if data.get("version") != SAVE_VERSION or not data.get("slots") is float:
		return null
	if not (data.get("creatures") is Array and data.get("fighting") is Array):
		return null
	var team := PlayerTeam.new()
	team.slots = int(data["slots"])
	team.chapter = str(data.get("chapter", OPTIONAL_MAPS))
	if not NEXT_SCENES.has(team.chapter):
		return null
	for saved: Variant in data["creatures"]:
		var creature := Creature.from_save(saved)
		if creature == null:
			return null
		team.creatures.append(creature)
	for index: Variant in data["fighting"]:
		if not index is float or index < 0 or index >= team.creatures.size():
			return null
		var creature := team.creatures[int(index)]
		if creature not in team.fighting and team.has_room():
			team.fighting.append(creature)
	return null if team.fighting.is_empty() else team
