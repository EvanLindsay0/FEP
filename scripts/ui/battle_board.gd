class_name BattleBoard
extends Node2D
## Draws the grid: terrain, coloured squares and the cursor.

const CELL := 32

const MOVE_COLOR := Color(0.3, 0.55, 1.0, 0.45)
const ATTACK_COLOR := Color(1.0, 0.3, 0.25, 0.4)
const HELP_COLOR := Color(0.3, 1.0, 0.5, 0.4)

var map: BattleMap
var cursor := Vector2i.ZERO:
	set(value):
		cursor = value
		queue_redraw()
## Coloured squares: cell -> Color.
var highlights: Dictionary[Vector2i, Color] = {}:
	set(value):
		highlights = value
		queue_redraw()
## Terrain that will hurt creatures this round gets a warning outline.
var round_number := 1:
	set(value):
		round_number = value
		queue_redraw()


func _draw() -> void:
	if map == null:
		return
	var cell_size := Vector2(CELL, CELL)
	for y in map.size().y:
		for x in map.size().x:
			var cell := Vector2i(x, y)
			var corner := Vector2(cell * CELL)
			var terrain := map.terrain_at(cell)
			draw_texture(terrain.texture, corner)
			if highlights.has(cell):
				draw_rect(Rect2(corner, cell_size), highlights[cell])
			draw_rect(Rect2(corner + Vector2(0.5, 0.5), cell_size), Color(0, 0, 0, 0.18), false, 1.0)
			if terrain.other_phase_hit_points < 0 and terrain.acts_on_round(round_number):
				draw_rect(Rect2(corner + Vector2(2, 2), cell_size - Vector2(4, 4)), Color.ORANGE, false, 2.0)
	var cursor_corner := Vector2(cursor * CELL)
	draw_rect(Rect2(cursor_corner + Vector2(1, 1), cell_size - Vector2(2, 2)), Color.WHITE, false, 2.0)


static func center_of(cell: Vector2i) -> Vector2:
	return Vector2(cell * CELL) + Vector2(CELL, CELL) / 2.0


## The square a mouse event points at. It may lie outside the map.
func cell_of(event: InputEventMouse) -> Vector2i:
	var local := make_input_local(event) as InputEventMouse
	return Vector2i((local.position / CELL).floor())
