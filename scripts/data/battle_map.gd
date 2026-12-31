class_name BattleMap
extends Resource
## A battlefield: the terrain, and who starts where. Each is a file in data/maps.

@export var display_name := ""
## Painted under the whole grid.
@export var ground: Texture2D
## Colours the ground and terrain. Leave white for daylight.
@export var ground_tint := Color.WHITE
## The scenery behind the grid and in the cutscenes.
@export var backdrop: Texture2D
## One string per row, one letter per square. The legend says what each letter is.
@export var rows: PackedStringArray = []
@export var legend: Dictionary[String, Terrain] = {}
## The squares the player's team starts on, in order. The species and levels are
## used when there is no saved team.
@export var player_creatures: Array[CreaturePlacement] = []
@export var enemy_creatures: Array[CreaturePlacement] = []
## Bring only as many enemies as the player has creatures fighting. Enemies with
## a type advantage are left out first, then it is random. This keeps a map fair
## while the team is still small.
@export var match_team_size := false
## Shown before the battle starts. Leave empty for none.
@export_multiline var opening_message := ""


func size() -> Vector2i:
	return Vector2i(rows[0].length(), rows.size())


func contains(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size()).has_point(cell)


func terrain_at(cell: Vector2i) -> Terrain:
	return legend[rows[cell.y][cell.x]]
