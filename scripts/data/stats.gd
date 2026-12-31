class_name Stats
extends Resource
## The eight creature stats. Used for starting values and for level-up chances.

const NAMES: Array[StringName] = [
	&"hit_points", &"strength", &"magic", &"defense",
	&"resistance", &"dexterity", &"speed", &"luck",
]
const LABELS := {
	&"hit_points": "HP", &"strength": "Str", &"magic": "Mag", &"defense": "Def",
	&"resistance": "Res", &"dexterity": "Dex", &"speed": "Spd", &"luck": "Lck",
}

@export var hit_points := 0
@export var strength := 0
@export var magic := 0
@export var defense := 0
@export var resistance := 0
@export var dexterity := 0
@export var speed := 0
@export var luck := 0
