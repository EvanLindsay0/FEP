class_name CreaturePlacement
extends Resource
## A creature's species, level and starting square on a map.

@export var species: CreatureSpecies
@export var level := 1
## Counted from the top left, starting at 0.
@export var cell := Vector2i.ZERO
