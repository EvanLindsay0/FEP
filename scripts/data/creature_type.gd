class_name CreatureType
extends Resource
## A type, such as Fire. Every creature and every move has one.
## Each is a file in data/types. Changing the lists below changes the matchups.

@export var display_name := ""
@export var color := Color.WHITE
@export var icon: Texture2D
## Names of the types that moves of this type do extra damage to.
@export var strong_against: PackedStringArray = []
## Names of the types that moves of this type do less damage to.
@export var weak_against: PackedStringArray = []
