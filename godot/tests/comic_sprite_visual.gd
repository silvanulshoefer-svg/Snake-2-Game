extends Node2D

const ComicArt = preload("res://scripts/presentation/snake_comic_art.gd")
const Catalog = preload("res://scripts/data/appearance_catalog.gd")
const Layout = preload("res://scripts/presentation/board_layout.gd")
const SKINS := ["retro_comic", "cyber_comic", "jungle_comic", "volcano_comic", "underwater_comic", "space_comic"]
const WIDTH := 1440.0
const HEIGHT := 1080.0
const CELL := 25.0
const PANEL := Vector2(684, 236)

var skin_index := 1
var phase := 0.0
var effects_enabled := true
var animation_enabled := true
var demonstrations: Array[Dictionary] = []
var _font: Font

func _ready() -> void:
	get_window().size = Vector2i(1440, 1080)
	_font = ThemeDB.fallback_font
	_build_demonstrations()
	set_process(true)

func _process(delta: float) -> void:
	if animation_enabled:
		phase = fposmod(phase + delta, TAU * 10.0)
		queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_Q:
			skin_index = posmod(skin_index - 1, SKINS.size())
			_build_demonstrations()
		KEY_E:
			skin_index = posmod(skin_index + 1, SKINS.size())
			_build_demonstrations()
		KEY_SPACE: animation_enabled = not animation_enabled
		KEY_T: effects_enabled = not effects_enabled
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(WIDTH, HEIGHT)), Color("080d18"))
	var skin_id: String = SKINS[skin_index]
	_draw_text("PNG COMIC SPRITE CHECK  /  " + str(Catalog.skin(skin_id).label).to_upper(), Vector2(32, 49), 26, Color("f3f2ff"))
	_draw_text("SOURCE PNGs 128×128  ·  GRID CELL %d px  ·  Q/E SKIN  ·  T EFFECTS  ·  SPACE PAUSE" % int(CELL), Vector2(34, 76), 12, Color("aebbd2"))
	var preview_index := 0
	for row in range(4):
		for column in range(2):
			var demo: Dictionary = demonstrations[preview_index]
			var rect := Rect2(Vector2(24 + column * 696, 96 + row * 244), PANEL)
			draw_rect(rect, Color("0c1323"))
			draw_rect(rect, Color("53627e"), false, 1.0)
			_draw_text(str(demo.label), rect.position + Vector2(14, 24), 14, Color("d5def1"))
			var art: SnakeComicArt = demo.art
			var positions: PackedVector2Array = demo.positions
			var cells: Array[Vector2i] = demo.cells
			var heading: float = (positions[0] - positions[1]).angle()
			art.draw(self, positions, cells, heading, CELL, phase, effects_enabled)
			preview_index += 1

func _build_demonstrations() -> void:
	demonstrations.clear()
	var start_points: Array[Array] = [
		["Straight · 5", _straight_path(5)],
		["Straight · 20", _straight_path(20)],
		["90° curve", _path_from_tail([Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 1), Vector2i(2, 0), Vector2i(2, -1)])],
		["S form", _path_from_tail([Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(3, 0), Vector2i(2, 0), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, -1), Vector2i(1, -1), Vector2i(2, -1), Vector2i(3, -1)])],
		["U form", _path_from_tail([Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(4, -1), Vector2i(4, -2), Vector2i(3, -2), Vector2i(2, -2), Vector2i(1, -2), Vector2i(0, -2)])],
		["Three consecutive turns", _path_from_tail([Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(2, 2), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(4, 2), Vector2i(4, 3), Vector2i(5, 3)])],
		["Short · live tail taper", _straight_path(5)],
		["Long · live tail taper", _straight_path(20)],
	]
	for index in range(start_points.size()):
		var column: int = index % 2
		var row: int = index / 2
		var rect := Rect2(Vector2(24 + column * 696, 96 + row * 244), PANEL)
		var cells: Array[Vector2i] = start_points[index][1]
		var positions := PackedVector2Array()
		var min_cell := cells[0]
		var max_cell := cells[0]
		for cell in cells:
			min_cell.x = mini(min_cell.x, cell.x)
			min_cell.y = mini(min_cell.y, cell.y)
			max_cell.x = maxi(max_cell.x, cell.x)
			max_cell.y = maxi(max_cell.y, cell.y)
		var grid_size := Vector2(max_cell - min_cell) * CELL
		var origin := rect.get_center() - grid_size * 0.5
		for cell in cells:
			positions.append(origin + Vector2(cell - min_cell) * CELL)
		var art := ComicArt.new()
		art.configure(SKINS[skin_index])
		demonstrations.append({"label": start_points[index][0], "cells": cells,
			"positions": positions, "art": art, "center": rect.get_center()})

func _straight_path(length: int) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	for index in range(length):
		path.append(Vector2i(length - index - 1, 0))
	return path

func _path_from_tail(points: Array[Vector2i]) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	for index in range(points.size() - 1, -1, -1):
		path.append(points[index])
	return path

func _draw_text(text: String, position: Vector2, size: int, color: Color) -> void:
	draw_string(_font, position, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)
