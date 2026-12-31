class_name CreatureSpecies
extends Resource
## What every creature of one species has in common. Each is a file in data/species.

@export var display_name := ""
@export var sprite: Texture2D
## Squares it can move in a turn. Set by species; levels never change it.
@export var movement := 4
## Stats at level 1.
@export var base_stats: Stats
## Percent chance for each stat to rise by 1 at a level-up.
@export var growth_chances: Stats
## Up to four.
@export var starting_moves: Array[Move] = []
@export var learnable_moves: Array[LearnableMove] = []
