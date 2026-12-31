class_name StoryScript
extends RefCounted
## Turns the text of a StoryScene into steps for the story screen.
##
## "hero: Hello." is speech, where "hero" is the name of a file in data/characters.
## "[backdrop village]" is an instruction. Anything else is narration.

const INSTRUCTIONS: Array[String] = ["backdrop", "enter", "leave", "show", "hide"]
const CHARACTERS := "res://data/characters/%s.tres"
const SPECIES := "res://data/species/%s.tres"
const BACKDROPS := "res://assets/backdrops/%s.png"


## Each step is a Dictionary with either "instruction" and "value", or "speaker"
## and "text". The speaker is empty for narration.
static func parse(scene: StoryScene, starter: CreatureSpecies = null) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	for raw in scene.script_text.split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		if line.begins_with("[") and line.ends_with("]"):
			var words := line.substr(1, line.length() - 2).split(" ", false)
			if words.is_empty() or words[0] not in INSTRUCTIONS:
				push_error("Unknown story instruction: " + line)
				continue
			steps.append({"instruction": words[0], "value": words[1] if words.size() > 1 else ""})
			continue
		var speaker := ""
		var colon := line.find(":")
		if colon > 0 and character(line.left(colon)) != null:
			speaker = line.left(colon)
			line = line.substr(colon + 1).strip_edges()
		steps.append({"speaker": speaker, "text": _fill_in(line, starter)})
	return steps


## Null if there is no such file.
static func character(id: String) -> StoryCharacter:
	return _load_if_there(CHARACTERS % id) as StoryCharacter


static func species(id: String) -> CreatureSpecies:
	return _load_if_there(SPECIES % id) as CreatureSpecies


static func backdrop(id: String) -> Texture2D:
	return _load_if_there(BACKDROPS % id) as Texture2D


static func _load_if_there(path: String) -> Resource:
	return load(path) if ResourceLoader.exists(path) else null


## Puts names in place of {hero} and {starter}.
static func _fill_in(text: String, starter: CreatureSpecies) -> String:
	text = text.replace("{hero}", character("hero").display_name)
	return text.replace("{starter}", starter.display_name) if starter else text
