class_name HealthBar
extends Control
## A bar with its number, for Hit Points or experience. Also draws the bars on the board.

const FONT := preload("res://assets/ui/bold_font.tres")
const TEAM_COLORS := {
	Creature.Team.PLAYER: Color(0.27, 0.62, 1.0),
	Creature.Team.ENEMY: Color(0.95, 0.27, 0.22),
}

var value := 0.0:
	set(new_value):
		value = new_value
		queue_redraw()
var max_value := 1
var color := Color.WHITE
## Extra words after the number.
var note := ""


func setup(hit_points: int, maximum: int, team: Creature.Team) -> void:
	max_value = maximum
	color = TEAM_COLORS[team]
	value = hit_points


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), value, max_value, color,
			"%d / %d%s" % [roundi(value), max_value, note])


## "at_risk" is the part of the bar an attack would take away.
static func paint(canvas: CanvasItem, area: Rect2, hit_points: float, maximum: int,
		bar_color: Color, text: String, at_risk := 0.0) -> void:
	canvas.draw_rect(area, Color(0.96, 0.94, 0.88))
	var inside := area.grow(-2)
	canvas.draw_rect(inside, Color(0.1, 0.08, 0.1))
	var width := inside.size.x * clampf(hit_points / maximum, 0.0, 1.0)
	canvas.draw_rect(Rect2(inside.position, Vector2(width, inside.size.y)), bar_color)
	# A lighter strip along the top gives the bar some shape.
	canvas.draw_rect(Rect2(inside.position, Vector2(width, inside.size.y * 0.35)), bar_color.lightened(0.3))
	if at_risk > 0.0:
		var lost := inside.size.x * minf(at_risk, hit_points) / maximum
		canvas.draw_rect(Rect2(inside.position + Vector2(width - lost, 0), Vector2(lost, inside.size.y)),
				Color(1.0, 0.86, 0.3))
	var font_size := int(maxf(area.size.y * 1.05, 17.0))
	var text_width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := (area.get_center().y
			+ (FONT.get_ascent(font_size) - FONT.get_descent(font_size)) / 2.0)
	var start := Vector2(area.get_center().x - text_width / 2.0, baseline)
	canvas.draw_string_outline(FONT, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0.08, 0.06, 0.08))
	canvas.draw_string(FONT, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
