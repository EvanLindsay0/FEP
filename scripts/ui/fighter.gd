class_name Fighter
extends Node2D
## One large creature in a cutscene, with its shadow. Its position is where its
## feet are.

const SIZE := 520.0

## 1 faces right, -1 faces left.
var facing := 1
var picture := CreaturePicture.new()


func _init() -> void:
	add_child(picture)


func setup(species: CreatureSpecies, direction: int, is_down: bool) -> void:
	facing = direction
	picture.setup(species, SIZE, facing)
	picture.pose = CreaturePicture.Pose.DOWN if is_down else CreaturePicture.Pose.IDLE
	modulate = Color.WHITE


## The middle of the body, where hits land.
func chest() -> Vector2:
	return position + Vector2(0, -SIZE * 0.3)


func _draw() -> void:
	# A soft shadow made of stacked ovals.
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.15))
	for i in 5:
		draw_circle(Vector2.ZERO, 165.0 - i * 14.0, Color(0.05, 0.2, 0.1, 0.1))
