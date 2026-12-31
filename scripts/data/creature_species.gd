class_name CreatureSpecies
extends Resource
## What every creature of one species has in common. Each is a file in data/species.

@export var display_name := ""
@export var type: CreatureType
## What it is like in battle. Shown when choosing a starter.
@export_multiline var description := ""
## Holds the pictures: idle.png, and if you have them attack.png, hurt.png,
## down.png and map.png. The README says how to draw them.
@export_dir var art_folder := ""
## Squares it can move in a turn. Set by species; levels never change it.
@export var movement := 4
## Stats at level 1.
@export var base_stats: Stats
## Percent chance for each stat to rise by 1 at a level-up.
@export var growth_chances: Stats
## Up to four.
@export var starting_moves: Array[Move] = []
@export var learnable_moves: Array[LearnableMove] = []


## The picture for a pose, such as "attack". Null if there is no such file.
func picture(pose: String) -> Texture2D:
	var path := art_folder.path_join(pose + ".png")
	return load(path) if ResourceLoader.exists(path) else null
