class_name CreaturePlacement
extends Resource
## A creature's species, level and starting square on a map.

@export var species: CreatureSpecies
@export var level := 1
## Added to every stat. A negative number makes an easier opponent.
@export var stat_bonus := 0
## Counted from the top left, starting at 0.
@export var cell := Vector2i.ZERO
## Enemies only: it may ask to join the player after a victory. Tick this on
## optional maps.
@export var can_join := false
