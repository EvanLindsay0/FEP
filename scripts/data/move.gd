class_name Move
extends Resource
## One move a creature can choose as its action. Each move is a file in data/moves.

enum Kind { PHYSICAL, MAGICAL, HEAL, SHIELD, WEAKEN, REVIVE }

@export var display_name := ""
@export var type: CreatureType
@export_multiline var description := ""
@export var kind := Kind.PHYSICAL
## Attacks: added to Strength or Magic. Heal: added to part of Magic.
## Shield: damage absorbed. Weaken: how much the stat drops. Revive: not used.
@export var power := 0
## Attacks and weaken moves only.
@export_range(0, 100) var accuracy := 100
@export_range(0, 100) var critical := 0
## Distance in squares. A minimum of 0 means the creature can use it on itself.
@export var min_range := 1
@export var max_range := 1
## Weaken moves only.
@export_enum("strength", "magic", "defense", "resistance", "dexterity", "speed", "luck")
var weakened_stat := "speed"


func is_attack() -> bool:
	return kind == Kind.PHYSICAL or kind == Kind.MAGICAL


func targets_enemies() -> bool:
	return is_attack() or kind == Kind.WEAKEN


func reaches(distance: int) -> bool:
	return distance >= min_range and distance <= max_range
