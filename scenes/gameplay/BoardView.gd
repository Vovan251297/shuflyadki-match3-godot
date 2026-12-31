class_name BoardView
extends Control
## Визуализация игрового поля: модульная рамка, фишки, препятствия,
## анимации разрешения хода, инструменты и подсказки.

signal board_changed()
signal level_won(result: Dictionary)
signal level_lost()
signal tool_consumed(tool_id: String)
signal tool_mode_cancelled()
signal goal_piece_cleared(goal_type: String, gem_color: int, global_pos: Vector2)

const FRAME_PAD := 16.0
const BOARD_MARGIN := 24.0
const BOARD_MARGIN_BOTTOM := 58.0
const HINT_DELAY := 6.0

var model: BoardModel
var cell_size: float = 100.0
var grid_origin: Vector2 = Vector2.ZERO
var active_tool: String = ""
var _glove_first_cell: Vector2i = Vector2i(-1, -1)
var _selected_cell: Vector2i = Vector2i(-1, -1)
var _drag_active: bool = false
var _drag_start_pos: Vector2 = Vector2.ZERO
var _drag_cell: Vector2i = Vector2i(-1, -1)
var _is_animating: bool = false
var _hint_timer: Timer
var _hint_cells: Array[Vector2i] = []
var _hint_pulse_time: float = 0.0

var _backdrop_layer: BoardBackdrop
var _pieces_layer: Control
var _overlay_layer: BoardOverlay
var _fx_layer: BoardFx
var _piece_nodes: Dictionary = {}
var _shake_tween: Tween
var _active_bees: Array[Control] = []
var _pending_obstacle_changes: Dictionary = {}
var _step_grass_sfx_played: bool = false
var _step_crate_sfx_played: bool = false
var _last_sweep_hit_sfx_ms: int = 0
var _sweep_hit_chain: int = 0


# ---------------------------------------------------------------------------
# Внутренние классы рисования
# ---------------------------------------------------------------------------

class BoardBackdrop extends Control:
	var owner_view: BoardView
	var pending_grass_cells: Dictionary = {}

	func _draw() -> void:
		if owner_view == null or owner_view.model == null:
			return
		var view := owner_view
		var board := owner_view.model
		var cs := view.cell_size
		if cs <= 0.0:
			return
		var origin := view.grid_origin
		var is_jungle := GameManager.selected_biome_id == 2
		var tile_light := UiTheme.load_tex(
			"res://assets/board_frames/jungle_tile_light.webp" if is_jungle
			else "res://assets/board_frames/meadows_tile_light.webp"
		)
		var tile_dark := UiTheme.load_tex(
			"res://assets/board_frames/jungle_tile_dark.webp" if is_jungle
			else "res://assets/board_frames/meadows_tile_dark.webp"
		)
		var frame_outer_color := (
			Color(0.34, 0.24, 0.14, 1.0) if is_jungle
			else Color(0.34, 0.20, 0.09, 1.0)
		)
		var frame_rim_color := (
			Color(0.67, 0.53, 0.34, 1.0) if is_jungle
			else Color(0.66, 0.43, 0.21, 1.0)
		)
		var frame_bed_color := (
			Color(0.53, 0.40, 0.24, 1.0) if is_jungle
			else Color(0.50, 0.31, 0.14, 1.0)
		)
		var min_x := INF
		var max_x := -INF
		var max_bottom_y := -INF

		for row in range(board.rows):
			for col in range(board.cols):
				var cell: CellData = board.get_cell(Vector2i(col, row))
				if cell == null or not cell.is_active:
					continue
				var cell_origin := origin + Vector2(float(col) * cs, float(row) * cs)
				min_x = minf(min_x, cell_origin.x)
				max_x = maxf(max_x, cell_origin.x + cs)
				max_bottom_y = maxf(max_bottom_y, cell_origin.y + cs)
				var rect := Rect2(cell_origin, Vector2(cs, cs))
				var open_left := _is_open(col - 1, row)
				var open_right := _is_open(col + 1, row)
				var open_top := _is_open(col, row - 1)
				var open_bottom := _is_open(col, row + 1)
				if open_left:
					rect.position.x -= FRAME_PAD
					rect.size.x += FRAME_PAD
				if open_right:
					rect.size.x += FRAME_PAD
				if open_top:
					rect.position.y -= FRAME_PAD
					rect.size.y += FRAME_PAD
				if open_bottom:
					rect.size.y += FRAME_PAD

				BoardView._fill_round_rect(
					self, rect, frame_outer_color, 12.0
				)
				var rim := rect.grow(-3.0)
				BoardView._fill_round_rect(
					self, rim, frame_rim_color, 9.0
				)
				var bed := rect.grow(-6.0)
				BoardView._fill_round_rect(
					self, bed, frame_bed_color, 7.0
				)

		for row in range(board.rows):
			for col in range(board.cols):
				var cell: CellData = board.get_cell(Vector2i(col, row))
				if cell == null or not cell.is_active:
					continue
				var cell_origin := origin + Vector2(float(col) * cs, float(row) * cs)
				var tile_rect := Rect2(
					cell_origin + Vector2(2.0, 2.0), Vector2(cs - 4.0, cs - 4.0)
				)
				if tile_rect.size.x <= 0.0 or tile_rect.size.y <= 0.0:
					continue
				var tile_tex: Texture2D = (
					tile_light if (col + row) % 2 == 0 else tile_dark
				)
				if tile_tex != null:
					draw_texture_rect(tile_tex, tile_rect, false)
				else:
					var checker_color := (
						Color(0.95, 0.91, 0.80, 1.0)
						if (col + row) % 2 == 0
						else Color(0.87, 0.82, 0.69, 1.0)
					)
					BoardView._fill_round_rect(self, tile_rect, checker_color, 6.0)

				if cell.floor_hp > 0 or pending_grass_cells.has(Vector2i(col, row)):
					var grass_tex := UiTheme.load_tex(
						"res://assets/obstacles/jungle_moss.webp" if is_jungle
						else "res://assets/obstacles/meadows_grass.webp"
					)
					if grass_tex != null:
						draw_texture_rect(grass_tex, tile_rect, false)
					else:
						var grass := tile_rect.grow(-5.0)
						BoardView._fill_round_rect(
							self, grass, Color(0.40, 0.72, 0.26, 0.92), 10.0
						)
						_draw_grass_blades(grass)

		if min_x > max_x:
			return
		var handle_tex := UiTheme.load_tex(
			"res://assets/board_frames/jungle_drawer_handle.webp" if is_jungle
			else "res://assets/board_frames/meadows_drawer_handle.webp"
		)
		if handle_tex == null:
			return
		var handle_w := clampf(cs * 2.1, 160.0, 260.0)
		var handle_h := handle_w * (
			float(handle_tex.get_height()) / maxf(1.0, float(handle_tex.get_width()))
		)
		draw_texture_rect(
			handle_tex,
			Rect2(
				Vector2(
					(min_x + max_x) * 0.5 - handle_w * 0.5,
					max_bottom_y + FRAME_PAD - 8.0
				),
				Vector2(handle_w, handle_h)
			),
			false
		)

	func _draw_grass_blades(grass: Rect2) -> void:
		var blade_color := Color(0.63, 0.88, 0.38, 0.95)
		var width := maxf(1.2, grass.size.x * 0.018)
		for i in range(4):
			var bx := grass.position.x + grass.size.x * (0.20 + 0.19 * float(i))
			var base_y := grass.position.y + grass.size.y * 0.74
			var tip_y := base_y - grass.size.y * (0.20 + 0.045 * float(i))
			var lean := -3.0 if i % 2 == 0 else 3.0
			draw_line(
				Vector2(bx, base_y), Vector2(bx + lean, tip_y), blade_color, width, true
			)

	func _is_open(col: int, row: int) -> bool:
		var board := owner_view.model
		if board == null or not board.in_bounds(Vector2i(col, row)):
			return true
		var cell := board.get_cell(Vector2i(col, row))
		return cell == null or not cell.is_active


class BoardOverlay extends Control:
	var owner_view: BoardView

	func _draw() -> void:
		if owner_view == null or owner_view.model == null:
			return
		var view := owner_view
		var board := owner_view.model
		var cs := view.cell_size
		var origin := view.grid_origin
		if cs <= 0.0:
			return

		for row in range(board.rows):
			for col in range(board.cols):
				var cell: CellData = board.get_cell(Vector2i(col, row))
				if cell == null or not cell.is_active or cell.overlay_hp <= 0:
					continue
				var cell_origin := origin + Vector2(float(col) * cs, float(row) * cs)
				if cell.overlay_type == "vine":
					_draw_vine(cell_origin, cs)
				elif cell.overlay_type == "ice_crust":
					_draw_ice(cell_origin, cs)

		if view._selected_cell != Vector2i(-1, -1):
			var selected_rect := Rect2(
				origin + Vector2(
					float(view._selected_cell.x) * cs, float(view._selected_cell.y) * cs
				),
				Vector2(cs, cs)
			).grow(-3.0)
			var gold := Color(1.0, 0.84, 0.25, 0.95)
			BoardView._stroke_round_rect(
				self, selected_rect, Color(gold.r, gold.g, gold.b, 0.22), 13.0, 9.0
			)
			BoardView._stroke_round_rect(self, selected_rect, gold, 13.0, 4.0)

		if view._glove_first_cell != Vector2i(-1, -1):
			var glove_rect := Rect2(
				origin + Vector2(
					float(view._glove_first_cell.x) * cs,
					float(view._glove_first_cell.y) * cs
				),
				Vector2(cs, cs)
			).grow(-3.0)
			var turquoise := Color(0.25, 0.92, 0.85, 0.95)
			BoardView._stroke_round_rect(
				self, glove_rect, Color(turquoise.r, turquoise.g, turquoise.b, 0.24), 13.0, 9.0
			)
			BoardView._stroke_round_rect(self, glove_rect, turquoise, 13.0, 4.0)

		if not view._hint_cells.is_empty():
			var pulse := 0.3 + 0.6 * (0.5 + 0.5 * sin(view._hint_pulse_time * 4.5))
			var hint_color := Color(0.55, 1.0, 0.72, pulse)
			for hint_cell in view._hint_cells:
				var hint_rect := Rect2(
					origin + Vector2(float(hint_cell.x) * cs, float(hint_cell.y) * cs),
					Vector2(cs, cs)
				).grow(-4.0)
				BoardView._stroke_round_rect(self, hint_rect, hint_color, 12.0, 3.0)

	func _draw_vine(cell_origin: Vector2, cs: float) -> void:
		var is_jungle := GameManager.selected_biome_id == 2
		var vine_tex := UiTheme.load_tex(
			"res://assets/obstacles/jungle_web.webp" if is_jungle
			else "res://assets/obstacles/meadows_vine.webp"
		)
		if vine_tex != null:
			var pad: float = cs * 0.05
			var vine_rect := Rect2(cell_origin - Vector2(pad, pad), Vector2(cs + pad * 2.0, cs + pad * 2.0))
			if is_jungle:
				draw_texture_rect(vine_tex, vine_rect, false)
				return
			draw_texture_rect(vine_tex, Rect2(vine_rect.position + Vector2(0.0, 2.5), vine_rect.size), false, Color(0.04, 0.12, 0.03, 0.50))
			draw_texture_rect(vine_tex, vine_rect, false)
			return
		var dark := Color(0.18, 0.48, 0.18, 1.0)
		var light := Color(0.32, 0.70, 0.26, 1.0)
		var corners: Array[Vector2] = [
			Vector2(0.12, 0.12),
			Vector2(0.88, 0.12),
			Vector2(0.12, 0.88),
			Vector2(0.88, 0.88),
		]
		for corner in corners:
			var start := cell_origin + Vector2(cs * corner.x, cs * corner.y)
			var end := cell_origin + Vector2(
				cs * (0.5 + (corner.x - 0.5) * 0.24),
				cs * (0.5 + (corner.y - 0.5) * 0.24)
			)
			draw_line(start, end, dark, maxf(2.5, cs * 0.045), true)
			draw_line(start, end, light, maxf(1.0, cs * 0.020), true)

			var leaf_center := cell_origin + Vector2(
				cs * (corner.x + (0.5 - corner.x) * 0.18),
				cs * (corner.y + (0.5 - corner.y) * 0.18)
			)
			var leaf := BoardView._ellipse_points(
				leaf_center, cs * 0.095, cs * 0.055, 18
			)
			draw_colored_polygon(leaf, Color(0.34, 0.72, 0.26, 0.95))

	func _draw_ice(cell_origin: Vector2, cs: float) -> void:
		var ice_rect := Rect2(
			cell_origin + Vector2(5.0, 5.0), Vector2(cs - 10.0, cs - 10.0)
		)
		if ice_rect.size.x <= 0.0 or ice_rect.size.y <= 0.0:
			return
		BoardView._stroke_round_rect(
			self, ice_rect, Color(0.68, 0.90, 1.0, 0.55), 11.0, maxf(3.0, cs * 0.045)
		)
		var p1 := cell_origin + Vector2(cs * 0.26, cs * 0.22)
		var p2 := cell_origin + Vector2(cs * 0.53, cs * 0.48)
		var p3 := cell_origin + Vector2(cs * 0.73, cs * 0.35)
		var crack_color := Color(1.0, 1.0, 1.0, 0.75)
		var crack_width := maxf(1.5, cs * 0.02)
		draw_line(p1, p2, crack_color, crack_width, true)
		draw_line(p2, p3, crack_color, crack_width, true)
		draw_line(
			cell_origin + Vector2(cs * 0.42, cs * 0.80),
			cell_origin + Vector2(cs * 0.58, cs * 0.62),
			Color(1.0, 1.0, 1.0, 0.45),
			crack_width,
			true
		)



class BoardPieceVisual extends Control:
	const GEM_TEXTURE_PATHS := {
		0: "res://assets/gems/gem_0_red_circle.webp",
		1: "res://assets/gems/gem_1_blue_drop.webp",
		2: "res://assets/gems/gem_2_yellow_hex.webp",
		3: "res://assets/gems/gem_3_green_tri.webp",
		4: "res://assets/gems/gem_4_purple_diamond.webp",
		5: "res://assets/gems/gem_5_orange_square.webp",
	}
	const BOOSTER_TEXTURE_PATHS := {
		"rocket_h": "res://assets/gems/booster_rocket_h.webp",
		"rocket_v": "res://assets/gems/booster_rocket_v.webp",
		"bomb": "res://assets/gems/booster_bomb.webp",
		"multiball": "res://assets/gems/booster_multiball_bees.webp",
		"frog": "res://assets/gems/booster_frog.webp",
	}

	var entity_type: String = "empty"
	var gem_color: int = -1
	var booster_type: String = "none"
	var obstacle_type: String = "none"
	var obstacle_hp: int = 0
	var obstacle_max_hp: int = 0

	func setup(cell: CellData) -> void:
		if cell == null:
			return
		entity_type = cell.entity_type
		gem_color = cell.gem_color
		booster_type = cell.booster_type
		obstacle_type = cell.obstacle_type
		obstacle_hp = cell.obstacle_hp
		obstacle_max_hp = cell.obstacle_max_hp
		queue_redraw()

	func _draw() -> void:
		if size.x <= 0.0 or size.y <= 0.0:
			return
		var cs := minf(size.x, size.y)
		var center := size * 0.5
		match entity_type:
			"gem":
				_draw_gem(center, cs)
			"booster":
				_draw_booster(center, cs)
			"obstacle":
				_draw_obstacle(center, cs)

	func _outline_color() -> Color:
		return Color(0.12, 0.10, 0.09, 0.92)

	func _draw_gem(center: Vector2, cs: float) -> void:
		var tex := UiTheme.load_tex(str(GEM_TEXTURE_PATHS.get(gem_color, "")))
		if tex != null:
			var draw_s := cs * 0.88
			draw_texture_rect(tex, Rect2(center - Vector2(draw_s, draw_s) * 0.5, Vector2(draw_s, draw_s)), false)
			return
		var outline := _outline_color()
		var outline_w := maxf(2.0, cs * 0.035)
		var r := cs * 0.32
		match gem_color:
			0:
				draw_circle(center, r, Color(0.88, 0.24, 0.20, 1.0))
				draw_arc(center, r, 0.0, TAU, 40, outline, outline_w, true)
			1:
				var drop := PackedVector2Array([
					center + Vector2(0.0, -r * 1.20),
					center + Vector2(r * 0.55, -r * 0.45),
					center + Vector2(r * 0.95, r * 0.15),
					center + Vector2(r * 0.70, r * 0.75),
					center + Vector2(0.0, r * 1.00),
					center + Vector2(-r * 0.70, r * 0.75),
					center + Vector2(-r * 0.95, r * 0.15),
					center + Vector2(-r * 0.55, -r * 0.45),
				])
				draw_colored_polygon(drop, Color(0.22, 0.48, 0.88, 1.0))
				BoardView._outline_polygon(self, drop, outline, outline_w)
			2:
				var hex := PackedVector2Array()
				for i in range(6):
					var angle := -PI * 0.5 + TAU * float(i) / 6.0
					hex.append(center + Vector2(cos(angle), sin(angle)) * r * 1.05)
				draw_colored_polygon(hex, Color(0.95, 0.76, 0.18, 1.0))
				BoardView._outline_polygon(self, hex, outline, outline_w)
			3:
				var tri := PackedVector2Array([
					center + Vector2(0.0, -r * 1.10),
					center + Vector2(r * 0.98, r * 0.72),
					center + Vector2(-r * 0.98, r * 0.72),
				])
				draw_colored_polygon(tri, outline)
				for point in tri:
					draw_circle(point, r * 0.44, outline)
				var inner := PackedVector2Array()
				for point in tri:
					inner.append(center + (point - center) * 0.82)
				var green := Color(0.30, 0.72, 0.22, 1.0)
				draw_colored_polygon(inner, green)
				for point in inner:
					draw_circle(point, r * 0.34, green)
			4:
				var diamond := PackedVector2Array([
					center + Vector2(0.0, -r * 1.12),
					center + Vector2(r * 0.90, 0.0),
					center + Vector2(0.0, r * 1.12),
					center + Vector2(-r * 0.90, 0.0),
				])
				draw_colored_polygon(diamond, Color(0.64, 0.28, 0.78, 1.0))
				BoardView._outline_polygon(self, diamond, outline, outline_w)
			5:
				var square := Rect2(
					center - Vector2(r * 0.92, r * 0.92), Vector2(r * 1.84, r * 1.84)
				)
				BoardView._fill_round_rect(
					self, square, Color(0.95, 0.48, 0.14, 1.0), r * 0.38
				)
				BoardView._stroke_round_rect(
					self, square, outline, r * 0.38, outline_w
				)
			_:
				draw_circle(center, r, Color(0.75, 0.75, 0.75, 1.0))
		_draw_highlight(center + Vector2(-r * 0.34, -r * 0.40), r * 0.26, r * 0.14)

	func _draw_highlight(center: Vector2, radius_x: float, radius_y: float) -> void:
		var highlight := BoardView._ellipse_points(
			center, radius_x, radius_y, 18
		)
		draw_colored_polygon(highlight, Color(1.0, 1.0, 1.0, 0.55))

	func _draw_booster(center: Vector2, cs: float) -> void:
		var is_jungle := GameManager.selected_biome_id == 2
		var tex_path := ""
		if is_jungle and booster_type == "rocket_h":
			tex_path = "res://assets/gems/booster_lizard_h.webp"
		elif is_jungle and booster_type == "rocket_v":
			tex_path = "res://assets/gems/booster_lizard_v.webp"
		else:
			tex_path = str(BOOSTER_TEXTURE_PATHS.get(booster_type, ""))
		var tex := UiTheme.load_tex(tex_path)
		if tex != null:
			var draw_s := cs * 0.92
			draw_texture_rect(tex, Rect2(center - Vector2(draw_s, draw_s) * 0.5, Vector2(draw_s, draw_s)), false)
			return
		match booster_type:
			"rocket_h", "rocket_v":
				_draw_rocket(center, cs, booster_type == "rocket_h")
			"bomb":
				_draw_bomb(center, cs)
			"multiball":
				_draw_multiball(center, cs)
			_:
				draw_circle(center, cs * 0.30, Color(0.80, 0.68, 0.32, 1.0))

	func _draw_rocket(center: Vector2, cs: float, horizontal: bool) -> void:
		var r := cs * 0.34
		var rx := r * 1.02 if horizontal else r * 0.50
		var ry := r * 0.50 if horizontal else r * 1.02
		var oval := BoardView._ellipse_points(center, rx, ry, 26)
		draw_colored_polygon(oval, Color(0.78, 0.58, 0.24, 1.0))
		BoardView._outline_polygon(
			self, oval, Color(0.25, 0.16, 0.08, 1.0), maxf(2.0, cs * 0.03)
		)
		var axis_color := Color(1.0, 0.88, 0.52, 0.65)
		if horizontal:
			draw_line(
				center + Vector2(-rx * 0.54, 0.0),
				center + Vector2(rx * 0.54, 0.0),
				axis_color,
				maxf(1.5, cs * 0.025),
				true
			)
		else:
			draw_line(
				center + Vector2(0.0, -ry * 0.54),
				center + Vector2(0.0, ry * 0.54),
				axis_color,
				maxf(1.5, cs * 0.025),
				true
			)

		var tip_color := Color(0.84, 0.20, 0.16, 1.0)
		if horizontal:
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(-rx - r * 0.22, 0.0),
				center + Vector2(-rx + r * 0.16, -ry * 0.80),
				center + Vector2(-rx + r * 0.16, ry * 0.80),
			]), tip_color)
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(rx + r * 0.22, 0.0),
				center + Vector2(rx - r * 0.16, -ry * 0.80),
				center + Vector2(rx - r * 0.16, ry * 0.80),
			]), tip_color)
		else:
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(0.0, -ry - r * 0.22),
				center + Vector2(-rx * 0.80, -ry + r * 0.16),
				center + Vector2(rx * 0.80, -ry + r * 0.16),
			]), tip_color)
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(0.0, ry + r * 0.22),
				center + Vector2(-rx * 0.80, ry - r * 0.16),
				center + Vector2(rx * 0.80, ry - r * 0.16),
			]), tip_color)

	func _draw_bomb(center: Vector2, cs: float) -> void:
		var r := cs * 0.32
		draw_circle(center, r * 1.02, Color(0.15, 0.15, 0.17, 1.0))
		draw_circle(
			center + Vector2(-r * 0.24, -r * 0.26),
			r * 0.42,
			Color(0.32, 0.32, 0.36, 0.65)
		)
		draw_arc(
			center, r * 1.02, 0.0, TAU, 36, Color(0.05, 0.05, 0.06, 1.0),
			maxf(2.0, cs * 0.03), true
		)
		var fuse_start := center + Vector2(r * 0.30, -r * 0.82)
		var fuse_end := center + Vector2(r * 0.66, -r * 1.30)
		draw_line(
			fuse_start, fuse_end, Color(0.42, 0.32, 0.20, 1.0),
			maxf(2.0, cs * 0.03), true
		)
		draw_circle(fuse_end, r * 0.18, Color(1.0, 0.62, 0.10, 1.0))
		draw_circle(
			fuse_end + Vector2(-r * 0.08, -r * 0.12),
			r * 0.075,
			Color(1.0, 0.94, 0.58, 1.0)
		)

	func _draw_multiball(center: Vector2, cs: float) -> void:
		var r := cs * 0.31
		draw_circle(center, r * 1.38, Color(1.0, 0.82, 0.25, 0.16))
		draw_circle(center, r * 1.16, Color(1.0, 0.78, 0.20, 0.24))
		draw_circle(center, r * 1.00, Color(0.96, 0.70, 0.16, 1.0))
		draw_arc(
			center, r * 1.00, 0.0, TAU, 36, Color(0.34, 0.20, 0.04, 1.0),
			maxf(2.0, cs * 0.03), true
		)
		var stripe_color := Color(0.36, 0.22, 0.05, 0.85)
		var stripe_width := maxf(2.0, cs * 0.045)
		for offset in [-0.52, 0.0, 0.52]:
			var yy := r * float(offset)
			var half := sqrt(maxf(0.0, r * r - yy * yy)) * 0.94
			draw_line(
				center + Vector2(-half, yy), center + Vector2(half, yy),
				stripe_color, stripe_width, true
			)
		for side in [-1.0, 1.0]:
			var wing_center := center + Vector2(side * r * 0.92, -r * 0.58)
			draw_circle(wing_center, r * 0.23, Color(0.90, 0.96, 1.0, 0.50))
		_draw_highlight(center + Vector2(-r * 0.36, -r * 0.42), r * 0.24, r * 0.12)

	func _draw_obstacle(center: Vector2, cs: float) -> void:
		var tex := UiTheme.load_tex(_obstacle_texture_path())
		if tex != null:
			var draw_s := cs * (0.96 if obstacle_type == "weed" else 0.94)
			draw_texture_rect(tex, Rect2(center - Vector2(draw_s, draw_s) * 0.5, Vector2(draw_s, draw_s)), false)
			return
		match obstacle_type:
			"crate":
				_draw_crate(center, cs)
			"weed":
				_draw_weed(center, cs)
			_:
				draw_circle(center, cs * 0.28, Color(0.45, 0.30, 0.18, 1.0))

	func _obstacle_texture_path() -> String:
		var is_jungle := GameManager.selected_biome_id == 2
		match obstacle_type:
			"crate":
				if is_jungle:
					if obstacle_hp >= 2:
						return "res://assets/obstacles/jungle_tile_2_full.webp"
					if obstacle_hp == 1 and obstacle_max_hp >= 2:
						return "res://assets/obstacles/jungle_tile_2_cracked.webp"
					return "res://assets/obstacles/jungle_tile_1.webp"
				if obstacle_hp >= 2:
					return "res://assets/obstacles/meadows_crate_2_full.webp"
				if obstacle_hp == 1 and obstacle_max_hp >= 2:
					return "res://assets/obstacles/meadows_crate_2_cracked.webp"
				return "res://assets/obstacles/meadows_crate_1.webp"
			"totem":
				if obstacle_hp >= 3:
					return "res://assets/obstacles/jungle_totem_3.webp"
				if obstacle_hp == 2:
					return "res://assets/obstacles/jungle_totem_2.webp"
				return "res://assets/obstacles/jungle_totem_1.webp"
			"weed":
				return "res://assets/obstacles/jungle_ivy.webp" if is_jungle else "res://assets/obstacles/meadows_weed.webp"
		return ""

	func _draw_crate(center: Vector2, cs: float) -> void:
		var half := cs * 0.34
		var crate := Rect2(center - Vector2(half, half), Vector2(half * 2.0, half * 2.0))
		BoardView._fill_round_rect(
			self, crate, Color(0.56, 0.35, 0.16, 1.0), maxf(3.0, cs * 0.05)
		)
		BoardView._stroke_round_rect(
			self, crate, Color(0.24, 0.14, 0.06, 1.0), maxf(3.0, cs * 0.05),
			maxf(2.0, cs * 0.03)
		)
		var plank_color := Color(0.44, 0.26, 0.11, 0.85)
		var plank_width := maxf(1.5, cs * 0.02)
		for i in range(1, 3):
			var t := float(i) / 3.0
			var x := crate.position.x + crate.size.x * t
			var y := crate.position.y + crate.size.y * t
			draw_line(
				Vector2(x, crate.position.y + 3.0),
				Vector2(x, crate.end.y - 3.0),
				plank_color, plank_width, true
			)
			draw_line(
				Vector2(crate.position.x + 3.0, y),
				Vector2(crate.end.x - 3.0, y),
				plank_color, plank_width, true
			)
		var nail_color := Color(0.85, 0.78, 0.60, 0.90)
		for corner in [
			crate.position + Vector2(6.0, 6.0),
			Vector2(crate.end.x - 6.0, crate.position.y + 6.0),
			Vector2(crate.position.x + 6.0, crate.end.y - 6.0),
			crate.end - Vector2(6.0, 6.0),
		]:
			draw_circle(corner, maxf(1.5, cs * 0.018), nail_color)
		if obstacle_hp >= 2:
			var rope_dark := Color(0.46, 0.36, 0.20, 1.0)
			var rope_light := Color(0.88, 0.80, 0.58, 0.95)
			var rope_w := maxf(3.0, cs * 0.05)
			draw_line(
				crate.position + Vector2(7.0, 7.0),
				crate.end - Vector2(7.0, 7.0),
				rope_dark, rope_w, true
			)
			draw_line(
				Vector2(crate.end.x - 7.0, crate.position.y + 7.0),
				Vector2(crate.position.x + 7.0, crate.end.y - 7.0),
				rope_dark, rope_w, true
			)
			draw_line(
				crate.position + Vector2(7.0, 7.0),
				crate.end - Vector2(7.0, 7.0),
				rope_light, rope_w * 0.45, true
			)
			draw_line(
				Vector2(crate.end.x - 7.0, crate.position.y + 7.0),
				Vector2(crate.position.x + 7.0, crate.end.y - 7.0),
				rope_light, rope_w * 0.45, true
			)

	func _draw_weed(center: Vector2, cs: float) -> void:
		var spike := PackedVector2Array()
		for i in range(18):
			var angle := TAU * float(i) / 18.0
			var radius := cs * 0.35 if i % 2 == 0 else cs * 0.21
			spike.append(center + Vector2(cos(angle), sin(angle)) * radius)
		draw_colored_polygon(spike, Color(0.20, 0.46, 0.16, 1.0))
		BoardView._outline_polygon(
			self, spike, Color(0.08, 0.20, 0.07, 1.0), maxf(1.5, cs * 0.022)
		)
		for offset in [Vector2(-0.10, 0.02), Vector2(0.10, -0.06), Vector2(0.0, 0.11)]:
			var leaf := BoardView._ellipse_points(
				center + Vector2(cs * offset.x, cs * offset.y),
				cs * 0.10, cs * 0.055, 16
			)
			draw_colored_polygon(leaf, Color(0.33, 0.64, 0.23, 0.95))
		draw_circle(center + Vector2(cs * 0.02, cs * 0.02), cs * 0.055, Color(0.52, 0.76, 0.30, 0.90))


class BoardFx extends Control:
	var owner_view: BoardView
	var effects: Array[Dictionary] = []

	func _ready() -> void:
		set_process(false)

	func add_effect(data: Dictionary) -> void:
		var kind := str(data.get("kind", ""))
		if kind.is_empty():
			return
		var center := Vector2i(-1, -1)
		if data.has("center"):
			center = data["center"]
		elif data.has("origin"):
			center = data["origin"]
		var targets: Array = data.get("targets", [])
		var radius := int(data.get("radius", 1))
		effects.append({
			"kind": kind,
			"center": center,
			"targets": targets,
			"radius": radius,
			"ttl": 0.48,
			"max_ttl": 0.48,
		})
		set_process(true)
		queue_redraw()

	func _process(delta: float) -> void:
		for i in range(effects.size() - 1, -1, -1):
			var entry := effects[i]
			entry["ttl"] = float(entry["ttl"]) - delta
			if float(entry["ttl"]) <= 0.0:
				effects.remove_at(i)
		queue_redraw()
		if effects.is_empty():
			set_process(false)

	func _draw() -> void:
		if owner_view == null or owner_view.model == null:
			return
		var view := owner_view
		var board := owner_view.model
		var cs := view.cell_size
		if cs <= 0.0:
			return
		var origin := view.grid_origin
		var board_w := cs * float(board.cols)
		var board_h := cs * float(board.rows)
		for entry in effects:
			var kind := str(entry["kind"])
			var center := view._cell_pixel_center(entry["center"])
			var progress := clampf(
				1.0 - float(entry["ttl"]) / maxf(0.001, float(entry["max_ttl"])),
				0.0, 1.0
			)
			var fade := 1.0 - progress
			match kind:
				"rocket_h":
					pass
				"rocket_v":
					pass
				"cross":
					pass
				"mega_cross":
					pass
				"blast":
					pass
				"screen_clear":
					pass
				"multiball":
					pass

	func _draw_beam(
		board_origin: Vector2,
		length: float,
		fixed_axis: float,
		cs: float,
		fade: float,
		vertical: bool
	) -> void:
		var from := board_origin
		var to := board_origin
		if vertical:
			from = Vector2(fixed_axis, board_origin.y)
			to = Vector2(fixed_axis, board_origin.y + length)
		else:
			from = Vector2(board_origin.x, fixed_axis)
			to = Vector2(board_origin.x + length, fixed_axis)
		draw_line(
			from, to, Color(1.0, 0.58, 0.15, 0.88 * fade),
			cs * 0.22, true
		)
		draw_line(
			from, to, Color(1.0, 0.94, 0.55, 0.95 * fade),
			cs * 0.075, true
		)

	func _draw_ring(
		center: Vector2, radius: float, cs: float, fade: float, color: Color
	) -> void:
		draw_arc(
			center, maxf(1.0, radius), 0.0, TAU, 42,
			Color(color.r, color.g, color.b, 0.80 * fade),
			maxf(2.0, cs * 0.07), true
		)

	func _draw_multiball_trails(
		view: BoardView, entry: Dictionary, cs: float, fade: float, progress: float
	) -> void:
		var origin := view._cell_pixel_center(entry["center"])
		var trail_color := Color(1.0, 0.80, 0.22, 0.85 * fade)
		for target in entry.get("targets", []):
			var target_center := view._cell_pixel_center(target)
			draw_line(origin, target_center, trail_color, maxf(2.0, cs * 0.045), true)
			draw_circle(
				target_center, cs * 0.16 * (0.7 + 0.3 * progress),
				Color(1.0, 0.88, 0.35, 0.75 * fade)
			)
			for i in range(1, 5):
				var t := float(i) / 5.0 * (0.4 + 0.6 * progress)
				draw_circle(
					origin.lerp(target_center, t), cs * 0.03,
					Color(1.0, 0.93, 0.58, 0.70 * fade)
				)


class BumblebeeFlyer extends Control:
	var bee_size: float = 100.0
	var buzz_time: float = 0.0
	var buzz_strength: float = 1.0
	var flight_angle: float = 0.0
	var lift_height: float = 0.0
	var is_lizard: bool = false
	var _run_frames: Array[Texture2D] = []
	var _tex: Texture2D
	var _trail: CPUParticles2D

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		is_lizard = (GameManager.selected_biome_id == 2)
		_trail = CPUParticles2D.new()
		_trail.emitting = false
		_trail.spread = 35.0
		_trail.initial_velocity_min = 30.0
		_trail.initial_velocity_max = 80.0
		_trail.gravity = Vector2.ZERO
		if is_lizard:
			for i in range(4):
				var tex := UiTheme.load_tex("res://assets/gems/booster_lizard_run_%d.webp" % i)
				if tex != null:
					_run_frames.append(tex)
			if _run_frames.size() > 0:
				_tex = _run_frames[0]
			else:
				_tex = UiTheme.load_tex("res://assets/gems/booster_lizard_h.webp")
			_trail.amount = 16
			_trail.lifetime = 0.20
			_trail.scale_amount_min = 2.5
			_trail.scale_amount_max = 5.5
			_trail.color = Color(0.62, 0.82, 0.44, 0.65)
		else:
			_tex = UiTheme.load_tex("res://assets/gems/booster_rocket_h.webp")
			_trail.amount = 24
			_trail.lifetime = 0.24
			_trail.scale_amount_min = 3.0
			_trail.scale_amount_max = 7.0
			_trail.color = Color(1.0, 0.88, 0.35, 0.88)
		add_child(_trail)

	func set_trail_emitting(active: bool) -> void:
		if _trail != null and is_instance_valid(_trail):
			_trail.emitting = active

	func _process(delta: float) -> void:
		buzz_time += delta
		if _trail != null and is_instance_valid(_trail):
			var tail_dir := Vector2(-cos(flight_angle), -sin(flight_angle))
			_trail.position = Vector2(0.0, -lift_height * bee_size * 0.18) + tail_dir * (bee_size * 0.32)
			_trail.direction = tail_dir
		queue_redraw()

	func _draw() -> void:
		if is_lizard:
			# Мягкая тень прямо под телом (без lift_height)
			var shadow_y: float = 4.0
			var shadow_alpha: float = 0.26
			var shadow_pts := BoardView._ellipse_points(
				Vector2(0.0, shadow_y),
				bee_size * 0.28,
				bee_size * 0.16,
				18
			)
			draw_colored_polygon(shadow_pts, Color(0.08, 0.06, 0.03, 0.26))

			# Выбери кадр анимации бега
			var frame_idx: int = 0
			if _run_frames.size() > 0:
				frame_idx = int(floor(buzz_time * 12.0)) % _run_frames.size()
			var frame_tex: Texture2D = _run_frames[frame_idx] if _run_frames.size() > 0 else null

			# Живой виляние туловищем из стороны в сторону
			var body_wiggle: float = sin(buzz_time * 16.0) * 0.17 * clampf(buzz_strength, 0.45, 1.2)
			var sx: float = 1.0 + sin(buzz_time * 16.0) * 0.05
			var sy: float = 1.0 - sin(buzz_time * 16.0) * 0.05

			# Важно по углу поворота: исходные кадры нарисованы головой вверх (-PI * 0.5),
			# flight_angle == 0.0 соответствует движению вправо.
			# Добавляем PI * 0.5 дляrotate кадра в нужное направление.
			draw_set_transform(Vector2.ZERO, flight_angle + PI * 0.5 + body_wiggle, Vector2(sx, sy))

			var draw_s: float = bee_size * 1.18
			if frame_tex != null:
				draw_texture_rect(frame_tex, Rect2(-draw_s * 0.5, -draw_s * 0.5, draw_s, draw_s), false)
			else:
				draw_circle(Vector2.ZERO, draw_s * 0.34, Color(0.95, 0.78, 0.16, 1.0))

			# НЕ рисуем крылья в режиме ящерицы
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		else:
			# Прежний код шмеля без изменений
			var shadow_y: float = 6.0 + lift_height * bee_size * 0.24
			var shadow_alpha: float = 0.28 * (1.0 - lift_height * 0.35)
			var shadow_pts := BoardView._ellipse_points(
				Vector2(0.0, shadow_y),
				bee_size * (0.30 - lift_height * 0.06),
				bee_size * (0.14 - lift_height * 0.03),
				18
			)
			draw_colored_polygon(shadow_pts, Color(0.10, 0.07, 0.03, shadow_alpha))

			var ramp: float = clampf(buzz_time / 0.08, 0.0, 1.0)
			var wing_wave: float = sin(buzz_time * 120.0)
			var butt_wiggle: float = sin(buzz_time * 58.0) * 0.17 * buzz_strength * ramp
			var body_pulse: float = sin(buzz_time * 50.0) * 0.055 * buzz_strength * ramp
			var sx: float = 1.0 + body_pulse
			var sy: float = 1.0 - body_pulse + wing_wave * 0.05

			var lift_offset := Vector2(0.0, -lift_height * bee_size * 0.18)
			draw_set_transform(lift_offset, flight_angle + butt_wiggle, Vector2(sx, sy))

			var draw_s: float = bee_size * (0.94 + lift_height * 0.28)
			# Rapidly flapping animated wing blurs behind/above the body.
			var wing_span: float = draw_s * (0.34 + 0.16 * absf(wing_wave))
			var wing_w: float = draw_s * 0.22
			var wing_y_shift: float = wing_wave * draw_s * 0.10
			for side in [-1.0, 1.0]:
				var wing_center := Vector2(-draw_s * 0.06, side * (draw_s * 0.20 + wing_span * 0.40) + wing_y_shift * side)
				var ghost_pts := BoardView._ellipse_points(wing_center, wing_w * 1.15, wing_span * 0.56, 14)
				draw_colored_polygon(ghost_pts, Color(0.85, 0.96, 1.0, 0.28))
				var wing_pts := BoardView._ellipse_points(wing_center, wing_w * 0.85, wing_span * 0.45, 14)
				draw_colored_polygon(wing_pts, Color(0.76, 0.92, 1.0, 0.52))

			if _tex != null:
				draw_texture_rect(_tex, Rect2(-draw_s * 0.5, -draw_s * 0.5, draw_s, draw_s), false)
			else:
				draw_circle(Vector2.ZERO, draw_s * 0.34, Color(0.95, 0.78, 0.16, 1.0))

			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------------------
# Жизненный цикл и слои
# ---------------------------------------------------------------------------

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ensure_layers()
	_ensure_hint_timer()
	set_process(true)
	_recalculate_layout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_recalculate_layout()


func _ensure_layers() -> void:
	if _backdrop_layer != null:
		return
	_backdrop_layer = BoardBackdrop.new()
	_backdrop_layer.name = "BackdropLayer"
	_backdrop_layer.owner_view = self
	_backdrop_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop_layer)
	_backdrop_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_pieces_layer = Control.new()
	_pieces_layer.name = "PiecesLayer"
	_pieces_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pieces_layer.clip_contents = true
	add_child(_pieces_layer)
	_pieces_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_overlay_layer = BoardOverlay.new()
	_overlay_layer.name = "OverlayLayer"
	_overlay_layer.owner_view = self
	_overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_layer)
	_overlay_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_fx_layer = BoardFx.new()
	_fx_layer.name = "FxLayer"
	_fx_layer.owner_view = self
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx_layer)
	_fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ensure_hint_timer() -> void:
	if _hint_timer != null:
		return
	_hint_timer = Timer.new()
	_hint_timer.name = "HintTimer"
	_hint_timer.one_shot = true
	_hint_timer.wait_time = HINT_DELAY
	_hint_timer.timeout.connect(_on_hint_timeout)
	add_child(_hint_timer)


func bind_model(board_model: BoardModel) -> void:
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_reset_layer_offsets()
	_clear_active_bees()
	_ensure_layers()
	_ensure_hint_timer()
	model = board_model
	_glove_first_cell = Vector2i(-1, -1)
	_selected_cell = Vector2i(-1, -1)
	_drag_active = false
	_drag_start_pos = Vector2.ZERO
	_drag_cell = Vector2i(-1, -1)
	_is_animating = false
	_stop_hint()
	_recalculate_layout()
	_rebuild_all_pieces()
	_backdrop_layer.queue_redraw()
	_overlay_layer.queue_redraw()
	_restart_hint_timer()


func _recalculate_layout() -> void:
	if model == null:
		return
	var avail := size - Vector2(
		BOARD_MARGIN * 2.0, BOARD_MARGIN + BOARD_MARGIN_BOTTOM
	)
	if avail.x <= 0.0 or avail.y <= 0.0:
		return
	var max_cell := minf(avail.x / 7.0, avail.y / 7.0)
	cell_size = minf(
		minf(avail.x / float(model.cols), avail.y / float(model.rows)), max_cell
	)
	cell_size = maxf(cell_size, 1.0)
	var board_px := Vector2(
		cell_size * float(model.cols), cell_size * float(model.rows)
	)
	grid_origin = Vector2(
		(size.x - board_px.x) * 0.5,
		BOARD_MARGIN + (avail.y - board_px.y) * 0.5
	)
	for pos in _piece_nodes.keys():
		var node: Control = _piece_nodes[pos]
		if node != null and is_instance_valid(node):
			_place_piece(node, pos)
	if _backdrop_layer != null:
		_backdrop_layer.queue_redraw()
	if _overlay_layer != null:
		_overlay_layer.queue_redraw()


func _reset_layer_offsets() -> void:
	for layer in [_backdrop_layer, _pieces_layer, _overlay_layer, _fx_layer]:
		if layer != null and is_instance_valid(layer):
			layer.position = Vector2.ZERO


func _clear_active_bees() -> void:
	for bee in _active_bees:
		if bee != null and is_instance_valid(bee):
			bee.queue_free()
	_active_bees.clear()


func _trigger_board_shake(intensity: float, duration: float) -> void:
	if _backdrop_layer == null or not is_inside_tree():
		return
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_reset_layer_offsets()
	_shake_tween = create_tween()
	var shake_step: Callable = func(progress: float) -> void:
		var offset: Vector2 = (
			Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
			* (intensity * progress)
		)
		for layer in [_backdrop_layer, _pieces_layer, _overlay_layer, _fx_layer]:
			if layer != null and is_instance_valid(layer):
				layer.position = offset
	_shake_tween.tween_method(
		shake_step, 1.0, 0.0, duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_shake_tween.tween_callback(_reset_layer_offsets)


func _place_piece(node: Control, pos: Vector2i) -> void:
	node.position = _cell_position(pos)
	node.size = Vector2(cell_size, cell_size)
	node.pivot_offset = node.size * 0.5
	node.queue_redraw()


func _cell_position(pos: Vector2i) -> Vector2:
	return grid_origin + Vector2(float(pos.x) * cell_size, float(pos.y) * cell_size)


func _cell_pixel_center(pos: Vector2i) -> Vector2:
	return grid_origin + Vector2(
		(float(pos.x) + 0.5) * cell_size, (float(pos.y) + 0.5) * cell_size
	)


func set_active_tool(tool_id: String) -> void:
	var previous := active_tool
	active_tool = tool_id
	_glove_first_cell = Vector2i(-1, -1)
	_selected_cell = Vector2i(-1, -1)
	_hide_hint()
	if previous != "" and tool_id == "":
		tool_mode_cancelled.emit()
	if _overlay_layer != null:
		_overlay_layer.queue_redraw()


func cancel_active_tool() -> void:
	set_active_tool("")


# ---------------------------------------------------------------------------
# Ввод
# ---------------------------------------------------------------------------

func _screen_to_cell(local_pos: Vector2) -> Vector2i:
	if model == null or cell_size <= 0.0:
		return Vector2i(-1, -1)
	var relative := local_pos - grid_origin
	if relative.x < 0.0 or relative.y < 0.0:
		return Vector2i(-1, -1)
	var col := int(floor(relative.x / cell_size))
	var row := int(floor(relative.y / cell_size))
	if col < 0 or col >= model.cols or row < 0 or row >= model.rows:
		return Vector2i(-1, -1)
	return Vector2i(col, row)


func _gui_input(event: InputEvent) -> void:
	if _is_animating or model == null or model.state != BoardModel.State.IDLE:
		return

	var event_position := Vector2.ZERO
	var pressed := false
	var released := false

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		event_position = mb.position
		pressed = mb.pressed
		released = not mb.pressed
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		event_position = touch.position
		pressed = touch.pressed
		released = not touch.pressed
	elif event is InputEventMouseMotion:
		_handle_drag_motion((event as InputEventMouseMotion).position)
		return
	elif event is InputEventScreenDrag:
		_handle_drag_motion((event as InputEventScreenDrag).position)
		return
	else:
		return

	if pressed:
		_stop_hint()
		var cell_pos := _screen_to_cell(event_position)
		if active_tool == "hammer":
			if model.in_bounds(cell_pos):
				_perform_hammer(cell_pos)
			else:
				_restart_hint_timer()
			return
		if active_tool == "super_cross" or active_tool == "super_bomb_5x5" or active_tool == "super_swarm":
			if model.in_bounds(cell_pos):
				_perform_super_booster(active_tool, cell_pos)
			else:
				_restart_hint_timer()
			return
		_drag_active = true
		_drag_start_pos = event_position
		_drag_cell = cell_pos
	elif released and _drag_active:
		_drag_active = false
		_handle_release(event_position)


func _handle_drag_motion(local_pos: Vector2) -> void:
	if not _drag_active:
		return
	var delta := local_pos - _drag_start_pos
	var threshold := maxf(18.0, cell_size * 0.30)
	if delta.length() < threshold:
		return
	if not model.in_bounds(_drag_cell):
		_drag_active = false
		_restart_hint_timer()
		return
	_drag_active = false
	var direction := Vector2i.ZERO
	if absf(delta.x) >= absf(delta.y):
		direction = Vector2i(1 if delta.x > 0.0 else -1, 0)
	else:
		direction = Vector2i(0, 1 if delta.y > 0.0 else -1)
	var target := _drag_cell + direction
	if active_tool == "glove":
		_perform_glove(_drag_cell, target)
	else:
		_selected_cell = Vector2i(-1, -1)
		if _overlay_layer != null:
			_overlay_layer.queue_redraw()
		_perform_swap(_drag_cell, target)


func _handle_release(local_pos: Vector2) -> void:
	var tap_cell := _screen_to_cell(local_pos)
	if not model.in_bounds(tap_cell):
		_selected_cell = Vector2i(-1, -1)
		if _overlay_layer != null:
			_overlay_layer.queue_redraw()
		_restart_hint_timer()
		return

	if active_tool == "glove":
		if _glove_first_cell == Vector2i(-1, -1):
			var first_cell := model.get_cell(tap_cell)
			if first_cell != null and first_cell.can_swap():
				_glove_first_cell = tap_cell
				_overlay_layer.queue_redraw()
		elif tap_cell == _glove_first_cell:
			_glove_first_cell = Vector2i(-1, -1)
			_overlay_layer.queue_redraw()
			_restart_hint_timer()
		elif model.are_adjacent(_glove_first_cell, tap_cell):
			_perform_glove(_glove_first_cell, tap_cell)
		else:
			var next_cell := model.get_cell(tap_cell)
			if next_cell != null and next_cell.can_swap():
				_glove_first_cell = tap_cell
				_overlay_layer.queue_redraw()
		return

	var tapped := model.get_cell(tap_cell)
	if _selected_cell == Vector2i(-1, -1):
		if tapped != null and tapped.entity_type == "booster":
			_perform_tap_booster(tap_cell)
		elif tapped != null and tapped.can_swap():
			_selected_cell = tap_cell
			_overlay_layer.queue_redraw()
			_restart_hint_timer()
		else:
			_restart_hint_timer()
	elif tap_cell == _selected_cell:
		_selected_cell = Vector2i(-1, -1)
		_overlay_layer.queue_redraw()
		_restart_hint_timer()
	elif model.are_adjacent(_selected_cell, tap_cell):
		var from := _selected_cell
		_selected_cell = Vector2i(-1, -1)
		_overlay_layer.queue_redraw()
		_perform_swap(from, tap_cell)
	else:
		_selected_cell = Vector2i(-1, -1)
		if (
			tapped != null
			and tapped.entity_type == "booster"
			and tapped.overlay_hp <= 0
		):
			_perform_tap_booster(tap_cell)
		elif tapped != null and tapped.can_swap():
			_selected_cell = tap_cell
		_overlay_layer.queue_redraw()
		_restart_hint_timer()


# ---------------------------------------------------------------------------
# Построение фишек
# ---------------------------------------------------------------------------

func _rebuild_all_pieces() -> void:
	_reconcile_piece_nodes()


func _cell_has_renderable_piece(cell: CellData) -> bool:
	if cell == null or not cell.is_active:
		return false
	return (
		cell.entity_type == "gem"
		or cell.entity_type == "booster"
		or cell.entity_type == "obstacle"
	)


func _assign_dictionary_node(target: Dictionary, cell: Vector2i, new_node: Control) -> void:
	var existing: Control = target.get(cell)
	if existing != null and existing != new_node and is_instance_valid(existing):
		existing.queue_free()
	target[cell] = new_node


func _sync_piece_node(node: BoardPieceVisual, cell: CellData) -> void:
	node.setup(cell)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.scale = Vector2.ONE
	node.modulate = Color.WHITE
	node.queue_redraw()


func _reconcile_piece_nodes() -> void:
	if _pieces_layer == null:
		return

	var original_nodes: Dictionary = _piece_nodes.duplicate()
	var next_nodes := {}
	var kept_nodes: Array[Control] = []
	var pending_free: Array[Control] = []

	for key in original_nodes.keys():
		var pos: Vector2i = key
		var node: Control = original_nodes[key]
		var node_is_valid := node != null and is_instance_valid(node) and not node.is_queued_for_deletion()
		if node_is_valid and kept_nodes.has(node):
			continue
		var cell: CellData = null
		if model != null and model.in_bounds(pos):
			cell = model.get_cell(pos)

		if not node_is_valid or not _cell_has_renderable_piece(cell):
			if node_is_valid:
				pending_free.append(node)
			continue
		if not (node is BoardPieceVisual):
			pending_free.append(node)
			continue

		next_nodes[pos] = node
		kept_nodes.append(node)

	for node in pending_free:
		if node == null or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		if kept_nodes.has(node):
			continue
		node.queue_free()

	if model != null:
		for row in range(model.rows):
			for col in range(model.cols):
				var pos := Vector2i(col, row)
				var cell := model.get_cell(pos)
				if not _cell_has_renderable_piece(cell):
					continue

				var piece: BoardPieceVisual
				if next_nodes.has(pos):
					piece = next_nodes[pos] as BoardPieceVisual
				else:
					piece = BoardPieceVisual.new()
					_pieces_layer.add_child(piece)
					next_nodes[pos] = piece
					kept_nodes.append(piece)

				_sync_piece_node(piece, cell)
				_place_piece(piece, pos)

	_piece_nodes = next_nodes

	for child in _pieces_layer.get_children():
		if child not in kept_nodes:
			child.queue_free()


func _swap_piece_keys(a: Vector2i, b: Vector2i) -> void:
	if a == b:
		return

	var node_a: Control = _piece_nodes.get(a)
	var node_b: Control = _piece_nodes.get(b)
	if node_a != null and not is_instance_valid(node_a):
		node_a = null
	if node_b != null and not is_instance_valid(node_b):
		node_b = null

	var swapped_nodes := {}
	for key in _piece_nodes.keys():
		var key_pos: Vector2i = key
		if key_pos != a and key_pos != b:
			swapped_nodes[key_pos] = _piece_nodes[key_pos]

	if node_a != null:
		swapped_nodes[b] = node_a
	if node_b != null:
		swapped_nodes[a] = node_b

	_piece_nodes = swapped_nodes


# ---------------------------------------------------------------------------
# Статические помощники рисования
# ---------------------------------------------------------------------------

static func _fill_round_rect(
	ci: CanvasItem, rect: Rect2, color: Color, radius: float
) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var r := clampf(radius, 0.0, minf(rect.size.x, rect.size.y) * 0.5)
	if r <= 0.0:
		ci.draw_rect(rect, color)
		return
	ci.draw_rect(
		Rect2(rect.position + Vector2(r, 0.0), Vector2(rect.size.x - r * 2.0, rect.size.y)),
		color
	)
	ci.draw_rect(
		Rect2(rect.position + Vector2(0.0, r), Vector2(rect.size.x, rect.size.y - r * 2.0)),
		color
	)
	ci.draw_circle(rect.position + Vector2(r, r), r, color)
	ci.draw_circle(rect.position + Vector2(rect.size.x - r, r), r, color)
	ci.draw_circle(rect.position + Vector2(r, rect.size.y - r), r, color)
	ci.draw_circle(
		rect.position + Vector2(rect.size.x - r, rect.size.y - r), r, color
	)


static func _stroke_round_rect(
	ci: CanvasItem, rect: Rect2, color: Color, radius: float, width: float
) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var r := clampf(radius, 0.0, minf(rect.size.x, rect.size.y) * 0.5)
	var p := rect.position
	var s := rect.size
	if r <= 0.0:
		ci.draw_rect(rect, color, false, width, true)
		return
	ci.draw_line(p + Vector2(r, 0.0), p + Vector2(s.x - r, 0.0), color, width, true)
	ci.draw_line(p + Vector2(r, s.y), p + Vector2(s.x - r, s.y), color, width, true)
	ci.draw_line(p + Vector2(0.0, r), p + Vector2(0.0, s.y - r), color, width, true)
	ci.draw_line(p + Vector2(s.x, r), p + Vector2(s.x, s.y - r), color, width, true)
	ci.draw_arc(p + Vector2(r, r), r, PI, PI * 1.5, 12, color, width, true)
	ci.draw_arc(p + Vector2(s.x - r, r), r, PI * 1.5, TAU, 12, color, width, true)
	ci.draw_arc(p + Vector2(s.x - r, s.y - r), r, 0.0, PI * 0.5, 12, color, width, true)
	ci.draw_arc(p + Vector2(r, s.y - r), r, PI * 0.5, PI, 12, color, width, true)


static func _ellipse_points(
	center: Vector2, radius_x: float, radius_y: float, segments: int = 24
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(maxi(segments, 3)):
		var angle := TAU * float(i) / float(segments)
		points.append(center + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	return points


static func _outline_polygon(
	ci: CanvasItem, points: PackedVector2Array, color: Color, width: float
) -> void:
	if points.size() < 2:
		return
	var closed := points.duplicate()
	closed.append(points[0])
	ci.draw_polyline(closed, color, width, true)

# ---------------------------------------------------------------------------
# Ходы и разрешение каскадов
# ---------------------------------------------------------------------------

func _perform_swap(a: Vector2i, b: Vector2i) -> void:
	if model == null:
		return
	var cell_a: CellData = model.get_cell(a)
	var cell_b: CellData = model.get_cell(b)
	if cell_a == null or cell_b == null or not cell_a.can_swap() or not cell_b.can_swap():
		_restart_hint_timer()
		return
	_is_animating = true
	_stop_hint()
	await _animate_swap(a, b, 0.13)
	if not is_inside_tree():
		return
	var res := model.try_swap(a, b)
	if not bool(res.get("valid", false)):
		AudioManager.play_sfx_id("invalid_swap")
		await _animate_swap_rollback(a, b, 0.13)
		if not is_inside_tree():
			return
		_is_animating = false
		_restart_hint_timer()
		return
	AudioManager.play_sfx_id("swap")
	SettingsManager.vibrate_light()
	_swap_piece_keys(a, b)
	board_changed.emit()
	await _run_resolution_loop()


func _perform_tap_booster(pos: Vector2i) -> void:
	if model == null:
		return
	var res := model.try_tap_cell(pos)
	if not bool(res.get("valid", false)):
		_restart_hint_timer()
		return
	_is_animating = true
	_stop_hint()
	SettingsManager.vibrate_medium()
	board_changed.emit()
	await _run_resolution_loop()


func _perform_super_booster(tool_id: String, pos: Vector2i) -> void:
	if model == null:
		return
	var res: Dictionary = {}
	match tool_id:
		"super_cross":
			res = model.apply_super_cross(pos)
		"super_bomb_5x5":
			res = model.apply_super_bomb(pos)
		"super_swarm":
			res = model.apply_super_swarm(pos)
		_:
			return
	if not bool(res.get("applied", false)):
		_restart_hint_timer()
		return

	_is_animating = true
	_stop_hint()
	active_tool = ""
	SettingsManager.vibrate_heavy()
	tool_consumed.emit(tool_id)

	var affected: Array = res.get("cells", [])
	match tool_id:
		"super_cross":
			await _play_super_cross_fx(pos, affected)
		"super_bomb_5x5":
			await _play_super_bomb_fx(pos, affected)
		"super_swarm":
			await _play_super_swarm_fx(pos, affected)
	if not is_inside_tree():
		return

	_rebuild_all_pieces()
	_backdrop_layer.queue_redraw()
	_overlay_layer.queue_redraw()
	await _run_resolution_loop()


func _play_super_cross_fx(center: Vector2i, affected: Array) -> void:
	if _fx_layer == null:
		return
	var center_px := _cell_pixel_center(center)
	# Phase 1 (0.00s -> 0.22s, charge-up at center_px)
	AudioManager.play_sfx_id("multiball", 1.15, -4.0)
	_spawn_starburst_fx(center_px, cell_size * 2.4, Color(1.0, 0.96, 0.72, 1.0))
	_spawn_sparkle_burst(center_px, 16)
	var charge_tw := create_tween()
	charge_tw.tween_interval(0.22)
	await charge_tw.finished
	if not is_inside_tree():
		return
	# Phase 2 (0.22s -> 0.72s, 3x3 cross beams + staggered bee/rocket SFX + outward cell pop wave)
	_trigger_board_shake(8.0, 0.30)
	AudioManager.play_sfx_id("rocket", 0.90, -1.5)
	AudioManager.play_sfx_id("bee", 0.92, -2.5)
	var volley_tw := create_tween()
	volley_tw.tween_interval(0.11)
	volley_tw.tween_callback(func() -> void:
		if is_inside_tree():
			AudioManager.play_sfx_id("bee", 1.06, -2.5)
	)
	volley_tw.tween_interval(0.11)
	volley_tw.tween_callback(func() -> void:
		if is_inside_tree():
			AudioManager.play_sfx_id("bee", 1.20, -2.5)
	)
	for dy in range(-1, 2):
		var row: int = center.y + dy
		if row < 0 or model == null or row >= model.rows:
			continue
		var y: float = _cell_pixel_center(Vector2i(0, row)).y
		var beam := ColorRect.new()
		beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		beam.color = Color(1.0, 0.92, 0.55, 0.0)
		beam.size = Vector2(cell_size * float(model.cols) + 24.0, cell_size * 0.55)
		beam.position = Vector2(grid_origin.x - 12.0, y - beam.size.y * 0.5)
		_fx_layer.add_child(beam)
		var delay := 0.07 if dy != 0 else 0.0
		var btw := beam.create_tween()
		btw.tween_interval(delay)
		btw.tween_property(beam, "color:a", 0.85, 0.10)
		btw.tween_interval(0.22)
		btw.tween_property(beam, "color:a", 0.0, 0.30)
		btw.tween_callback(beam.queue_free)
	for dx in range(-1, 2):
		var col: int = center.x + dx
		if col < 0 or model == null or col >= model.cols:
			continue
		var x: float = _cell_pixel_center(Vector2i(col, 0)).x
		var beam := ColorRect.new()
		beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		beam.color = Color(1.0, 0.92, 0.55, 0.0)
		beam.size = Vector2(cell_size * 0.55, cell_size * float(model.rows) + 24.0)
		beam.position = Vector2(x - beam.size.x * 0.5, grid_origin.y - 12.0)
		_fx_layer.add_child(beam)
		var delay := 0.07 if dx != 0 else 0.0
		var btw := beam.create_tween()
		btw.tween_interval(delay)
		btw.tween_property(beam, "color:a", 0.85, 0.10)
		btw.tween_interval(0.22)
		btw.tween_property(beam, "color:a", 0.0, 0.30)
		btw.tween_callback(beam.queue_free)
	for v in affected:
		if not (v is Vector2i):
			continue
		var p: Vector2i = v as Vector2i
		var dist: int = maxi(absi(p.x - center.x), absi(p.y - center.y))
		var pop_tw := create_tween()
		pop_tw.tween_interval(float(dist) * 0.055)
		pop_tw.tween_callback(func() -> void:
			if not is_inside_tree():
				return
			_pop_cleared_piece_at(p)
			_spawn_starburst_fx(_cell_pixel_center(p), cell_size * 0.85, Color(1.0, 0.95, 0.70, 0.88))
		)
	# Phase 3
	var end_tw := create_tween()
	end_tw.tween_interval(0.72)
	await end_tw.finished


func _play_super_bomb_fx(center: Vector2i, affected: Array = []) -> void:
	if _fx_layer == null:
		return
	var center_px := _cell_pixel_center(center)
	# Phase 1 (0.00s -> 0.32s, fuse charge-up at center_px)
	AudioManager.play_sfx_id("multiball", 0.80, -5.0)
	var bomb_tex := UiTheme.load_tex("res://assets/gems/booster_bomb.webp")
	if bomb_tex != null:
		var bomb_visual := TextureRect.new()
		bomb_visual.texture = bomb_tex
		bomb_visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bomb_visual.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bomb_visual.custom_minimum_size = Vector2(cell_size * 1.15, cell_size * 1.15)
		bomb_visual.size = Vector2(cell_size * 1.15, cell_size * 1.15)
		bomb_visual.position = center_px - bomb_visual.size * 0.5
		bomb_visual.pivot_offset = bomb_visual.size * 0.5
		bomb_visual.scale = Vector2(0.65, 0.65)
		bomb_visual.modulate = Color(1.5, 1.15, 0.75, 1.0)
		bomb_visual.z_index = 20
		bomb_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fx_layer.add_child(bomb_visual)
		var bomb_tw := bomb_visual.create_tween()
		bomb_tw.tween_property(bomb_visual, "scale", Vector2(1.48, 1.48), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		bomb_tw.tween_property(bomb_visual, "scale", Vector2(0.85, 0.85), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		bomb_tw.tween_callback(bomb_visual.queue_free)
	else:
		_spawn_starburst_fx(center_px, cell_size * 1.6, Color(1.0, 0.88, 0.45, 1.0))
	var charge_tw := create_tween()
	charge_tw.tween_interval(0.32)
	await charge_tw.finished
	if not is_inside_tree():
		return
	# Phase 2 (0.32s -> 0.78s, detonation + ring-by-ring 5x5 blast wave)
	AudioManager.play_sfx_id("bomb", 0.88, 0.0)
	_spawn_bomb_detonation_fx(center_px, 2)
	_spawn_starburst_fx(center_px, cell_size * 4.0, Color(1.0, 0.88, 0.45, 1.0))
	_spawn_sparkle_burst(center_px, 26)
	var boom_tw := create_tween()
	boom_tw.tween_interval(0.16)
	boom_tw.tween_callback(func() -> void:
		if is_inside_tree():
			AudioManager.play_sfx_id("bomb", 0.76, -3.5)
	)
	_pop_cleared_piece_at(center)
	for v in affected:
		if not (v is Vector2i):
			continue
		var p: Vector2i = v as Vector2i
		if p == center:
			continue
		var ring_dist: int = maxi(absi(p.x - center.x), absi(p.y - center.y))
		var delay: float = float(ring_dist) * 0.09
		var pop_tw := create_tween()
		pop_tw.tween_interval(delay)
		pop_tw.tween_callback(func() -> void:
			if not is_inside_tree():
				return
			_pop_cleared_piece_at(p)
			if ring_dist >= 2:
				_spawn_starburst_fx(_cell_pixel_center(p), cell_size * 0.95, Color(1.0, 0.82, 0.40, 0.85))
		)
	# Phase 3
	var end_tw := create_tween()
	end_tw.tween_interval(0.62)
	await end_tw.finished


func _play_super_swarm_fx(center: Vector2i, affected: Array) -> void:
	if _fx_layer == null:
		return
	var origin := _cell_pixel_center(center)
	_trigger_board_shake(5.0, 0.22)
	AudioManager.play_sfx_id("multiball", 1.05, -3.5)
	_spawn_starburst_fx(origin, cell_size * 1.8, Color(1.0, 0.92, 0.55, 1.0))
	_spawn_sparkle_burst(origin, 14)

	# Limit bees for performance.
	var targets: Array[Vector2i] = []
	for v in affected:
		if v is Vector2i:
			targets.append(v as Vector2i)
	# Prefer non-center targets for flight visuals.
	var flight_targets: Array[Vector2i] = []
	for t in targets:
		if t != center:
			flight_targets.append(t)
	if flight_targets.is_empty():
		flight_targets = targets.duplicate()
	var max_bees := mini(10, flight_targets.size())
	var step := 1
	if flight_targets.size() > max_bees and max_bees > 0:
		step = int(ceil(float(flight_targets.size()) / float(max_bees)))

	var bees: Array[BumblebeeFlyer] = []
	var tw := create_tween()
	tw.set_parallel(true)
	var launched := 0
	for i in range(flight_targets.size()):
		if i % step != 0:
			continue
		if launched >= max_bees:
			break
		var target: Vector2i = flight_targets[i]
		var target_px := _cell_pixel_center(target)
		var bee := BumblebeeFlyer.new()
		bee.bee_size = cell_size * 0.72
		bee.position = origin
		bee.flight_angle = (target_px - origin).angle()
		bee.buzz_strength = 1.0
		bee.lift_height = 0.2
		bee.visible = false
		bee.set_trail_emitting(false)
		_fx_layer.add_child(bee)
		_active_bees.append(bee)
		bees.append(bee)

		var mid := (origin + target_px) * 0.5 + Vector2(randf_range(-40.0, 40.0), randf_range(-70.0, -20.0))
		var delay := 0.14 + float(launched) * 0.075
		var is_jungle := GameManager.selected_biome_id == 2
		var dur := (0.52 if is_jungle else 0.36) + float(launched % 3) * 0.04
		var launch_idx := launched
		tw.tween_callback(func() -> void:
			if not is_inside_tree() or not is_instance_valid(bee):
				return
			bee.visible = true
			bee.set_trail_emitting(true)
			if is_jungle:
				# Играем звук ящерицы только на launch_idx == 0 и каждый 3-й launch_idx % 3 == 0, чтобы не спамить
				if launch_idx == 0 or launch_idx % 3 == 0:
					AudioManager.play_sfx_id("lizard_run", clampf(0.92 + float(launch_idx % 5) * 0.05, 0.92, 1.16), -8.5)
				else:
					# Тиши나 на промежуточных индексах, чтобы звук был реже
					pass
			else:
				AudioManager.play_sfx_id("bee", clampf(0.90 + float(launch_idx) * 0.045, 0.90, 1.32), -2.5)
		).set_delay(delay)
		var fly_step: Callable = func(t: float) -> void:
			if not is_instance_valid(bee):
				return
			var u: float = 1.0 - t
			var pos_now: Vector2 = u * u * origin + 2.0 * u * t * mid + t * t * target_px
			var tangent: Vector2 = 2.0 * u * (mid - origin) + 2.0 * t * (target_px - mid)
			bee.position = pos_now
			if tangent.length_squared() > 0.01:
				bee.flight_angle = tangent.angle()
		tw.tween_method(fly_step, 0.0, 1.0, dur).set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func() -> void:
			if not is_instance_valid(bee):
				return
			bee.set_trail_emitting(false)
			_spawn_starburst_fx(target_px, cell_size * 0.85, Color(1.0, 0.92, 0.60, 0.9))
			_pop_cleared_piece_at(target)
			if is_inside_tree():
				AudioManager.play_sfx_id("match", clampf(1.0 + float(launch_idx) * 0.05, 1.0, 1.45), -4.0)
		).set_delay(delay + dur)
		launched += 1

	var wait_tw := create_tween()
	wait_tw.tween_interval(0.14 + float(maxi(1, launched)) * 0.075 + 0.48)
	await wait_tw.finished
	for bee in bees:
		if bee != null and is_instance_valid(bee):
			bee.queue_free()
	_clear_active_bees()

func _perform_hammer(pos: Vector2i) -> void:
	if model == null:
		return
	var pre_cell: CellData = model.get_cell(pos)
	var had_grass := pre_cell != null and pre_cell.floor_hp > 0
	var had_vine := pre_cell != null and pre_cell.overlay_hp > 0 and pre_cell.overlay_type == "vine"
	var pre_obs_type := pre_cell.obstacle_type if (pre_cell != null and pre_cell.entity_type == "obstacle") else "none"
	var pre_obs_hp := pre_cell.obstacle_hp if pre_cell != null else 0
	var pre_obs_max := pre_cell.obstacle_max_hp if pre_cell != null else 0
	var res := model.apply_hammer(pos)
	if not bool(res.get("applied", false)):
		_restart_hint_timer()
		return
	_is_animating = true
	_stop_hint()
	active_tool = ""
	AudioManager.play_sfx_id("crate_hit")
	SettingsManager.vibrate_medium()
	tool_consumed.emit("hammer")
	_rebuild_all_pieces()
	_backdrop_layer.queue_redraw()
	_overlay_layer.queue_redraw()
	var post_cell: CellData = model.get_cell(pos)
	var played_grass_pop := false
	if had_grass and (post_cell == null or post_cell.floor_hp <= 0):
		_spawn_grass_break_fx(pos, Vector2.ZERO)
		goal_piece_cleared.emit("grass", -1, _cell_global_center(pos))
		AudioManager.play_sfx_id("grass_pop", 1.0, -2.0)
		played_grass_pop = true
	if had_vine and (post_cell == null or post_cell.overlay_hp <= 0 or post_cell.overlay_type != "vine") and not played_grass_pop:
		AudioManager.play_sfx_id("grass_pop", 1.0, -2.0)
		played_grass_pop = true
	if pre_obs_type != "none":
		if post_cell == null or post_cell.entity_type != "obstacle" or post_cell.obstacle_hp <= 0:
			_spawn_obstacle_shatter_fx(pos, pre_obs_type, pre_obs_hp, pre_obs_max, Vector2.ZERO)
			goal_piece_cleared.emit(pre_obs_type, -1, _cell_global_center(pos))
			if pre_obs_type == "weed" and not played_grass_pop:
				AudioManager.play_sfx_id("grass_pop", 1.0, -2.0)
				played_grass_pop = true
		elif post_cell.obstacle_hp < pre_obs_hp:
			_spawn_obstacle_splinters(pos, pre_obs_type, Vector2.ZERO, 12)
	await _run_resolution_loop()


func _perform_glove(a: Vector2i, b: Vector2i) -> void:
	if model == null:
		return
	var res := model.apply_glove(a, b)
	if not bool(res.get("applied", false)):
		_glove_first_cell = Vector2i(-1, -1)
		_overlay_layer.queue_redraw()
		_restart_hint_timer()
		return
	_is_animating = true
	_stop_hint()
	active_tool = ""
	_glove_first_cell = Vector2i(-1, -1)
	_overlay_layer.queue_redraw()
	AudioManager.play_sfx_id("swap")
	await _animate_swap(a, b, 0.14)
	if not is_inside_tree():
		return
	SettingsManager.vibrate_light()
	tool_consumed.emit("glove")
	_swap_piece_keys(a, b)
	board_changed.emit()
	await _run_resolution_loop()


func _snapshot_grass_cells() -> Dictionary:
	var result: Dictionary = {}
	if model == null:
		return result
	for r in range(model.rows):
		for c in range(model.cols):
			var cell: CellData = model.get_cell(Vector2i(c, r))
			if cell != null and cell.is_active and cell.floor_hp > 0:
				result[Vector2i(c, r)] = true
	return result


func _compute_broken_grass(before: Dictionary) -> Dictionary:
	var broken: Dictionary = {}
	if model == null or before.is_empty():
		return broken
	for key in before.keys():
		var pos: Vector2i = key as Vector2i
		var cell: CellData = model.get_cell(pos)
		if cell == null or cell.floor_hp <= 0:
			broken[pos] = true
	return broken


func _snapshot_vine_cells() -> Dictionary:
	var result: Dictionary = {}
	if model == null:
		return result
	for r in range(model.rows):
		for c in range(model.cols):
			var cell: CellData = model.get_cell(Vector2i(c, r))
			if cell != null and cell.is_active and cell.overlay_hp > 0 and cell.overlay_type == "vine":
				result[Vector2i(c, r)] = true
	return result


func _compute_cleared_vines(before: Dictionary) -> Dictionary:
	var cleared_vines: Dictionary = {}
	if model == null or before.is_empty():
		return cleared_vines
	for key in before.keys():
		var pos: Vector2i = key as Vector2i
		var cell: CellData = model.get_cell(pos)
		if cell == null or cell.overlay_hp <= 0 or cell.overlay_type != "vine":
			cleared_vines[pos] = true
	return cleared_vines


func _cell_global_center(pos: Vector2i) -> Vector2:
	return get_global_transform_with_canvas() * _cell_pixel_center(pos)


func _spawn_grass_break_fx(pos: Vector2i, sweep_dir: Vector2) -> void:
	if _fx_layer == null or not is_inside_tree():
		return
	var center := _cell_pixel_center(pos)
	var has_sweep := sweep_dir.length_squared() > 0.01
	var dir := sweep_dir.normalized() if has_sweep else Vector2(0.0, -1.0)

	# 1) Plucked grass turf sprite that pops up, tilts with the sweep, and vanishes
	var grass_tex := UiTheme.load_tex("res://assets/obstacles/meadows_grass.webp")
	if grass_tex != null:
		var turf := TextureRect.new()
		turf.texture = grass_tex
		turf.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		turf.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var sz := maxf(24.0, cell_size - 4.0)
		turf.size = Vector2(sz, sz)
		turf.pivot_offset = Vector2(sz * 0.5, sz * 0.5)
		turf.position = center - turf.pivot_offset
		turf.modulate = Color(1.42, 1.50, 1.22, 1.0)
		turf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fx_layer.add_child(turf)

		var target_offset := (dir * cell_size * 0.44 + Vector2(0.0, -14.0)) if has_sweep else Vector2(randf_range(-10.0, 10.0), -20.0)
		var target_rot := (0.42 if dir.x >= 0.0 else -0.42) if has_sweep else randf_range(-0.28, 0.28)
		var tw: Tween = turf.create_tween()
		tw.tween_property(turf, "scale", Vector2(1.18, 1.18), 0.055).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(turf, "position", turf.position + target_offset * 0.35, 0.055).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(turf, "scale", Vector2(0.22, 0.22), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(turf, "position", turf.position + target_offset, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(turf, "rotation", target_rot, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(turf, "modulate:a", 0.0, 0.18)
		tw.tween_callback(turf.queue_free)

	# 2) Burst of fresh green grass blades / leaf particles
	var particles := CPUParticles2D.new()
	particles.position = center
	particles.one_shot = true
	particles.explosiveness = 0.88
	particles.amount = 18
	particles.lifetime = 0.36
	if has_sweep:
		particles.direction = dir
		particles.spread = 54.0
		particles.initial_velocity_min = 160.0
		particles.initial_velocity_max = 340.0
		particles.gravity = Vector2(0.0, 260.0)
	else:
		particles.direction = Vector2(0.0, -1.0)
		particles.spread = 180.0
		particles.initial_velocity_min = 100.0
		particles.initial_velocity_max = 230.0
		particles.gravity = Vector2(0.0, 340.0)
	particles.scale_amount_min = 5.0
	particles.scale_amount_max = 10.0
	particles.color = Color(0.46, 0.86, 0.26, 1.0)
	_fx_layer.add_child(particles)
	particles.emitting = true
	var cleanup_tw: Tween = particles.create_tween()
	cleanup_tw.tween_interval(0.50)
	cleanup_tw.tween_callback(particles.queue_free)


func _pop_grass_at(pos: Vector2i, sweep_dir: Vector2 = Vector2.ZERO) -> void:
	if _backdrop_layer == null or not _backdrop_layer.pending_grass_cells.has(pos):
		return
	_backdrop_layer.pending_grass_cells.erase(pos)
	_backdrop_layer.queue_redraw()
	if not _step_grass_sfx_played:
		AudioManager.play_sfx_id("grass_pop", 1.0, -2.0)
		_step_grass_sfx_played = true
	_spawn_grass_break_fx(pos, sweep_dir)
	goal_piece_cleared.emit("grass", -1, _cell_global_center(pos))


func _snapshot_obstacles() -> Dictionary:
	var result: Dictionary = {}
	if model == null:
		return result
	for r in range(model.rows):
		for c in range(model.cols):
			var cell: CellData = model.get_cell(Vector2i(c, r))
			if cell != null and cell.is_active and cell.entity_type == "obstacle" and cell.obstacle_type != "none":
				result[Vector2i(c, r)] = {
					"type": cell.obstacle_type,
					"hp": cell.obstacle_hp,
					"max_hp": cell.obstacle_max_hp,
				}
	return result


func _compute_obstacle_changes(before: Dictionary) -> Dictionary:
	var changes: Dictionary = {}
	if model == null or before.is_empty():
		return changes
	for key in before.keys():
		var pos: Vector2i = key as Vector2i
		var prev: Dictionary = before[pos] as Dictionary
		var prev_hp: int = int(prev.get("hp", 1))
		var cell: CellData = model.get_cell(pos)
		if cell == null or cell.entity_type != "obstacle" or cell.obstacle_hp <= 0:
			changes[pos] = {
				"state": "broken",
				"type": str(prev.get("type", "crate")),
				"prev_hp": prev_hp,
				"prev_max_hp": int(prev.get("max_hp", prev_hp)),
			}
		elif cell.obstacle_hp < prev_hp:
			changes[pos] = {
				"state": "cracked",
				"type": str(prev.get("type", "crate")),
				"prev_hp": prev_hp,
				"prev_max_hp": int(prev.get("max_hp", prev_hp)),
			}
	return changes


func _obstacle_tex_path_for(obs_type: String, hp: int, max_hp: int) -> String:
	match obs_type:
		"crate":
			if hp >= 2:
				return "res://assets/obstacles/meadows_crate_2_full.webp"
			if hp == 1 and max_hp >= 2:
				return "res://assets/obstacles/meadows_crate_2_cracked.webp"
			return "res://assets/obstacles/meadows_crate_1.webp"
		"weed":
			return "res://assets/obstacles/meadows_weed.webp"
		_:
			return ""


func _spawn_obstacle_splinters(pos: Vector2i, obs_type: String, sweep_dir: Vector2, amount: int = 18) -> void:
	if _fx_layer == null or not is_inside_tree():
		return
	var center := _cell_pixel_center(pos)
	var has_sweep := sweep_dir.length_squared() > 0.01
	var dir := sweep_dir.normalized() if has_sweep else Vector2(0.0, -1.0)
	var particles := CPUParticles2D.new()
	particles.position = center
	particles.one_shot = true
	particles.explosiveness = 0.90
	particles.amount = amount
	particles.lifetime = 0.40
	if has_sweep:
		particles.direction = dir
		particles.spread = 58.0
		particles.initial_velocity_min = 160.0
		particles.initial_velocity_max = 350.0
	else:
		particles.direction = Vector2(0.0, -1.0)
		particles.spread = 180.0
		particles.initial_velocity_min = 110.0
		particles.initial_velocity_max = 260.0
	particles.gravity = Vector2(0.0, 420.0)
	particles.scale_amount_min = 5.0
	particles.scale_amount_max = 11.0
	particles.color = Color(0.42, 0.78, 0.24, 1.0) if obs_type == "weed" else Color(0.76, 0.52, 0.26, 1.0)
	_fx_layer.add_child(particles)
	particles.emitting = true
	var cleanup_tw: Tween = particles.create_tween()
	cleanup_tw.tween_interval(0.55)
	cleanup_tw.tween_callback(particles.queue_free)


func _spawn_obstacle_shatter_fx(pos: Vector2i, obs_type: String, prev_hp: int, prev_max_hp: int, sweep_dir: Vector2) -> void:
	if _fx_layer == null or not is_inside_tree():
		return
	_spawn_obstacle_splinters(pos, obs_type, sweep_dir, 20)
	var tex_path := _obstacle_tex_path_for(obs_type, prev_hp, prev_max_hp)
	var tex := UiTheme.load_tex(tex_path)
	if tex == null:
		return
	var tex_sz := tex.get_size()
	var hw := tex_sz.x * 0.5
	var hh := tex_sz.y * 0.5
	var center := _cell_pixel_center(pos)
	var shard_sz := maxf(20.0, cell_size * 0.47)
	var has_sweep := sweep_dir.length_squared() > 0.01
	var sweep_vec := sweep_dir.normalized() * cell_size * 0.55 if has_sweep else Vector2.ZERO

	var quadrants := [
		{"region": Rect2(0.0, 0.0, hw, hh), "off": Vector2(-0.25, -0.25), "vel": Vector2(-0.55, -0.75), "rot": -1.3},
		{"region": Rect2(hw, 0.0, hw, hh), "off": Vector2(0.25, -0.25), "vel": Vector2(0.55, -0.75), "rot": 1.3},
		{"region": Rect2(0.0, hh, hw, hh), "off": Vector2(-0.25, 0.25), "vel": Vector2(-0.62, 0.45), "rot": -1.7},
		{"region": Rect2(hw, hh, hw, hh), "off": Vector2(0.25, 0.25), "vel": Vector2(0.62, 0.45), "rot": 1.7},
	]
	for q in quadrants:
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = q["region"]
		var shard := TextureRect.new()
		shard.texture = atlas
		shard.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shard.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		shard.size = Vector2(shard_sz, shard_sz)
		shard.pivot_offset = Vector2(shard_sz * 0.5, shard_sz * 0.5)
		var off_v: Vector2 = q["off"] as Vector2
		var start_p := center + off_v * cell_size - shard.pivot_offset
		shard.position = start_p
		shard.modulate = Color(1.35, 1.30, 1.20, 1.0)
		shard.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fx_layer.add_child(shard)

		var vel_v: Vector2 = q["vel"] as Vector2
		var fly_delta := vel_v * cell_size * randf_range(0.85, 1.15) + sweep_vec
		var rot_end: float = float(q["rot"]) * randf_range(0.8, 1.3)
		var tw: Tween = shard.create_tween()
		tw.set_parallel(true)
		tw.tween_property(shard, "position", start_p + fly_delta, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(shard, "rotation", rot_end, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(shard, "scale", Vector2(0.35, 0.35), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(shard, "modulate:a", 0.0, 0.26).set_delay(0.04)
		tw.chain().tween_callback(shard.queue_free)


func _react_obstacle_at(pos: Vector2i, sweep_dir: Vector2 = Vector2.ZERO) -> bool:
	if not _pending_obstacle_changes.has(pos):
		return false
	var info: Dictionary = _pending_obstacle_changes[pos] as Dictionary
	_pending_obstacle_changes.erase(pos)
	var state_str := str(info.get("state", ""))
	var obs_type := str(info.get("type", "crate"))
	if obs_type == "crate" and not _step_crate_sfx_played:
		AudioManager.play_sfx_id("crate_hit", 1.0, -2.0)
		_step_crate_sfx_played = true
	elif obs_type == "weed" and not _step_grass_sfx_played:
		AudioManager.play_sfx_id("grass_pop", 1.0, -2.0)
		_step_grass_sfx_played = true
	if state_str == "broken":
		var node: Control = _piece_nodes.get(pos, null) as Control
		_piece_nodes.erase(pos)
		if node != null and is_instance_valid(node):
			node.queue_free()
		_spawn_obstacle_shatter_fx(
			pos,
			obs_type,
			int(info.get("prev_hp", 1)),
			int(info.get("prev_max_hp", 1)),
			sweep_dir
		)
		goal_piece_cleared.emit(obs_type, -1, _cell_global_center(pos))
		return true
	if state_str == "cracked":
		_spawn_obstacle_splinters(pos, obs_type, sweep_dir, 12)
		var node: Control = _piece_nodes.get(pos, null) as Control
		if node != null and is_instance_valid(node) and not node.is_queued_for_deletion():
			if model != null and node is BoardPieceVisual:
				var cell: CellData = model.get_cell(pos)
				if cell != null and _cell_has_renderable_piece(cell):
					_sync_piece_node(node as BoardPieceVisual, cell)
			node.pivot_offset = node.size * 0.5
			node.modulate = Color(1.45, 1.38, 1.25, 1.0)
			node.scale = Vector2(1.18, 0.84)
			node.rotation = randf_range(-0.14, 0.14)
			var tw: Tween = node.create_tween()
			tw.tween_property(node, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(node, "rotation", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(node, "modulate", Color.WHITE, 0.18)
		return true
	return false


func _run_resolution_loop() -> void:
	while is_inside_tree():
		_step_grass_sfx_played = false
		_step_crate_sfx_played = false
		var grass_before := _snapshot_grass_cells()
		var vines_before := _snapshot_vine_cells()
		var obstacles_before := _snapshot_obstacles()
		var step := model.resolve_step()
		var had_changes := bool(step.get("had_changes", false))
		var cleared: Array = step.get("cleared", [])
		var damaged: Array = step.get("damaged", [])
		var broken_grass := _compute_broken_grass(grass_before)
		var cleared_vines := _compute_cleared_vines(vines_before)
		_pending_obstacle_changes = _compute_obstacle_changes(obstacles_before)

		if had_changes:
			if _backdrop_layer != null:
				_backdrop_layer.pending_grass_cells = broken_grass.duplicate()
			var fx_list: Array = step.get("fx", [])
			var spawned_boosters: Array = step.get("spawned_boosters", [])
			_play_fx(fx_list)
			_vibrate_for_fx(fx_list)
			_play_step_sfx(fx_list, cleared)
			if _has_animated_fx(fx_list):
				await _animate_fx_step(fx_list, cleared, damaged, spawned_boosters)
			else:
				await _animate_cleared(cleared)
			if not is_inside_tree():
				return
			if not cleared_vines.is_empty() and not _step_grass_sfx_played:
				AudioManager.play_sfx_id("grass_pop", 1.0, -2.0)
				_step_grass_sfx_played = true
			if _backdrop_layer != null and not _backdrop_layer.pending_grass_cells.is_empty():
				for gpos in _backdrop_layer.pending_grass_cells.keys().duplicate():
					_pop_grass_at(gpos as Vector2i, Vector2.ZERO)
				_backdrop_layer.pending_grass_cells.clear()
			if not _pending_obstacle_changes.is_empty():
				for opos in _pending_obstacle_changes.keys().duplicate():
					_react_obstacle_at(opos as Vector2i, Vector2.ZERO)
				_pending_obstacle_changes.clear()
			_rebuild_all_pieces()
			_backdrop_layer.queue_redraw()
			_overlay_layer.queue_redraw()
			board_changed.emit()

		var fall := model.apply_gravity_and_refill()
		var moved: Array = fall.get("moved", [])
		var spawned: Array = fall.get("spawned", [])
		var had_fall := not moved.is_empty() or not spawned.is_empty()
		if had_fall:
			await _animate_falls(moved, spawned)
			if not is_inside_tree():
				return
			_rebuild_all_pieces()
			_backdrop_layer.queue_redraw()
			_overlay_layer.queue_redraw()

		var has_matches := not model.find_match_groups().is_empty()
		if not had_changes and not had_fall and not has_matches:
			break

	if not is_inside_tree():
		return
	var turn := model.finalize_turn_tick()
	if bool(turn.get("shuffled", false)):
		await _animate_shuffle()
		if not is_inside_tree():
			return
	_rebuild_all_pieces()
	_backdrop_layer.queue_redraw()
	_overlay_layer.queue_redraw()
	board_changed.emit()
	_is_animating = false

	var outcome := str(turn.get("outcome", ""))
	if outcome == "won":
		SettingsManager.vibrate_heavy()
		level_won.emit(turn)
	elif outcome == "lost":
		level_lost.emit()
	else:
		_restart_hint_timer()


func _play_step_sfx(fx_list: Array, cleared: Array) -> void:
	if _has_animated_fx(fx_list):
		return
	var played_rocket := false
	var played_bomb := false
	var played_bee := false
	var played_multiball := false
	for fx in fx_list:
		if not (fx is Dictionary):
			continue
		var kind := str(fx.get("kind", ""))
		if not played_multiball and (kind == "multiball" or kind == "screen_clear"):
			AudioManager.play_sfx_id("multiball")
			played_multiball = true
		elif not played_bee and (kind == "rocket_h" or kind == "rocket_v" or kind == "cross"):
			AudioManager.play_sfx_id("bee")
			played_bee = true
		elif not played_rocket and kind == "mega_cross":
			AudioManager.play_sfx_id("rocket")
			played_rocket = true
		elif not played_bomb and (kind == "bomb" or kind == "blast"):
			AudioManager.play_sfx_id("bomb")
			played_bomb = true
	if not played_rocket and not played_bomb and not played_bee and not played_multiball and not cleared.is_empty():
		AudioManager.play_cascade_sfx_id("match", model.cascade_step)


func _play_fx(fx_list: Array) -> void:
	if _fx_layer == null:
		return
	var max_intensity: float = 0.0
	var max_dur: float = 0.0
	for fx in fx_list:
		if fx is Dictionary:
			var kind: String = str(fx.get("kind", ""))
			if kind == "frog":
				continue
			_fx_layer.add_effect(fx)
			if (
				kind == "mega_cross"
				or kind == "screen_clear"
				or kind == "multiball"
			):
				max_intensity = maxf(max_intensity, 9.0)
				max_dur = maxf(max_dur, 0.22)
			elif (
				kind == "blast"
				or kind == "rocket_h"
				or kind == "rocket_v"
				or kind == "cross"
			):
				max_intensity = maxf(max_intensity, 5.5)
				max_dur = maxf(max_dur, 0.15)
	if model != null and model.cascade_step >= 2:
		max_intensity = maxf(max_intensity, 3.5)
		max_dur = maxf(max_dur, 0.12)
	if max_intensity > 0.0:
		_trigger_board_shake(max_intensity, max_dur)


func _vibrate_for_fx(fx_list: Array) -> void:
	var heavy := false
	var medium := false
	for fx in fx_list:
		if not (fx is Dictionary):
			continue
		var kind := str(fx.get("kind", ""))
		if kind == "mega_cross" or kind == "screen_clear" or kind == "multiball":
			heavy = true
		elif (
			kind == "blast"
			or kind == "rocket_h"
			or kind == "rocket_v"
			or kind == "cross"
			or kind == "frog"
		):
			medium = true
	if heavy:
		SettingsManager.vibrate_heavy()
	elif medium:
		SettingsManager.vibrate_medium()
	else:
		SettingsManager.vibrate_light()


# ---------------------------------------------------------------------------
# Анимации
# ---------------------------------------------------------------------------

func _animate_swap(a: Vector2i, b: Vector2i, duration: float) -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	var node_a: Control = _piece_nodes.get(a)
	var node_b: Control = _piece_nodes.get(b)
	var animated := false
	if node_a != null and is_instance_valid(node_a):
		node_a.pivot_offset = node_a.size * 0.5
		tween.tween_property(
			node_a, "position", _cell_position(b), duration
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		var lift_a: Tween = node_a.create_tween()
		lift_a.tween_property(
			node_a, "scale", Vector2(1.07, 1.07), duration * 0.45
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		lift_a.tween_property(
			node_a, "scale", Vector2.ONE, duration * 0.55
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		animated = true
	if node_b != null and is_instance_valid(node_b):
		node_b.pivot_offset = node_b.size * 0.5
		tween.tween_property(
			node_b, "position", _cell_position(a), duration
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		var lift_b: Tween = node_b.create_tween()
		lift_b.tween_property(
			node_b, "scale", Vector2(1.07, 1.07), duration * 0.45
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		lift_b.tween_property(
			node_b, "scale", Vector2.ONE, duration * 0.55
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		animated = true
	if not animated:
		tween.tween_interval(duration)
	await tween.finished


func _animate_swap_rollback(a: Vector2i, b: Vector2i, duration: float) -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	var node_a: Control = _piece_nodes.get(a)
	var node_b: Control = _piece_nodes.get(b)
	var animated := false
	if node_a != null and is_instance_valid(node_a):
		tween.tween_property(
			node_a, "position", _cell_position(a), duration
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(
			node_a, "scale", Vector2.ONE, duration
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		animated = true
	if node_b != null and is_instance_valid(node_b):
		tween.tween_property(
			node_b, "position", _cell_position(b), duration
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(
			node_b, "scale", Vector2.ONE, duration
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		animated = true
	if not animated:
		tween.tween_interval(duration)
	await tween.finished


func _animate_shuffle() -> void:
	if model == null or not is_inside_tree():
		return
	var positions: Array[Vector2i] = []
	for row in range(model.rows):
		for col in range(model.cols):
			var pos := Vector2i(col, row)
			var cell: CellData = model.get_cell(pos)
			if (
				cell != null
				and cell.is_active
				and cell.overlay_hp <= 0
				and cell.entity_type == "gem"
			):
				positions.append(pos)
	if positions.is_empty():
		return
	var board_center: Vector2 = grid_origin + Vector2(
		float(model.cols) * cell_size, float(model.rows) * cell_size
	) * 0.5

	AudioManager.play_sfx_id("swap", 0.90, -4.0)
	SettingsManager.vibrate_light()
	var tw1 := create_tween()
	tw1.set_parallel(true)
	for pos in positions:
		var node: Control = _piece_nodes.get(pos, null) as Control
		if node != null and is_instance_valid(node):
			node.pivot_offset = node.size * 0.5
			tw1.tween_property(
				node, "position", board_center - node.size * 0.5, 0.24
			).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw1.tween_property(
				node, "scale", Vector2(0.74, 0.74), 0.24
			).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw1.tween_property(
				node, "rotation", randf_range(-0.35, 0.35), 0.24
			).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tw1.finished
	if not is_inside_tree():
		return

	_rebuild_all_pieces()
	for pos in positions:
		var node: Control = _piece_nodes.get(pos, null) as Control
		if node != null and is_instance_valid(node):
			node.pivot_offset = node.size * 0.5
			node.position = board_center - node.size * 0.5
			node.scale = Vector2(0.74, 0.74)
			node.rotation = randf_range(-0.35, 0.35)

	AudioManager.play_sfx_id("swap", 1.15, -4.0)
	var tw2 := create_tween()
	tw2.set_parallel(true)
	for pos in positions:
		var node: Control = _piece_nodes.get(pos, null) as Control
		if node != null and is_instance_valid(node):
			tw2.tween_property(
				node, "position", _cell_position(pos), 0.28
			).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw2.tween_property(
				node, "scale", Vector2.ONE, 0.28
			).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw2.tween_property(
				node, "rotation", 0.0, 0.28
			).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw2.finished


func _spawn_clear_sparks(pos: Vector2i, piece_node: Control) -> void:
	if _fx_layer == null:
		return
	var spark_color: Color = Color(0.96, 0.92, 0.80, 1.0)
	if piece_node is BoardPieceVisual:
		var bpv: BoardPieceVisual = piece_node as BoardPieceVisual
		if bpv.entity_type == "booster":
			spark_color = Color(1.0, 0.85, 0.28, 1.0)
		elif bpv.entity_type == "gem":
			match bpv.gem_color:
				0:
					spark_color = Color(0.95, 0.30, 0.26)
				1:
					spark_color = Color(0.28, 0.62, 0.98)
				2:
					spark_color = Color(0.98, 0.80, 0.22)
				3:
					spark_color = Color(0.28, 0.78, 0.36)
				4:
					spark_color = Color(0.72, 0.38, 0.92)
				5:
					spark_color = Color(0.96, 0.54, 0.18)
				_:
					spark_color = Color(0.96, 0.92, 0.80, 1.0)
		else:
			spark_color = Color(0.86, 0.78, 0.60, 1.0)
	var particles := CPUParticles2D.new()
	particles.position = _cell_pixel_center(pos)
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.amount = 14
	particles.lifetime = 0.32
	particles.spread = 180.0
	particles.initial_velocity_min = 90.0
	particles.initial_velocity_max = 220.0
	particles.gravity = Vector2(0.0, 320.0)
	particles.scale_amount_min = 4.0
	particles.scale_amount_max = 8.0
	particles.color = spark_color
	_fx_layer.add_child(particles)
	particles.emitting = true
	var cleanup_tw: Tween = particles.create_tween()
	cleanup_tw.tween_interval(0.45)
	cleanup_tw.tween_callback(particles.queue_free)


func _has_animated_fx(fx_list: Array) -> bool:
	for fx in fx_list:
		if not (fx is Dictionary):
			continue
		var kind: String = str((fx as Dictionary).get("kind", ""))
		if (
			kind == "rocket_h"
			or kind == "rocket_v"
			or kind == "cross"
			or kind == "mega_cross"
			or kind == "blast"
			or kind == "multiball"
			or kind == "screen_clear"
			or kind == "frog"
		):
			return true
	return false


func _spawn_bomb_detonation_fx(center_px: Vector2, radius: int) -> void:
	if _fx_layer == null or not is_inside_tree():
		return
	var is_mega := radius >= 2
	_trigger_board_shake(11.0 if is_mega else 7.0, 0.22 if is_mega else 0.16)
	if is_mega:
		SettingsManager.vibrate_heavy()
	else:
		SettingsManager.vibrate_medium()

	# 1) Outer fiery-gold starburst + inner bright core
	_spawn_starburst_fx(center_px, cell_size * (4.4 if is_mega else 2.8), Color(1.0, 0.80, 0.38, 1.0))
	_spawn_starburst_fx(center_px, cell_size * (2.7 if is_mega else 1.7), Color(1.0, 0.98, 0.88, 1.0))

	# 2) Expanding shockwave aura ring
	var aura_tex := UiTheme.load_tex("res://assets/vfx/vfx_aura_ring.webp")
	if aura_tex != null:
		var ring := TextureRect.new()
		ring.texture = aura_tex
		ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var base_sz: float = cell_size * (2.2 if is_mega else 1.55)
		ring.size = Vector2(base_sz, base_sz)
		ring.pivot_offset = Vector2(base_sz * 0.5, base_sz * 0.5)
		ring.position = center_px - ring.pivot_offset
		ring.scale = Vector2(0.32, 0.32)
		ring.modulate = Color(1.0, 0.78, 0.36, 0.96)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fx_layer.add_child(ring)
		var end_s: float = 2.65 if is_mega else 1.85
		var rtw: Tween = ring.create_tween()
		rtw.set_parallel(true)
		rtw.tween_property(ring, "scale", Vector2(end_s, end_s), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		rtw.tween_property(ring, "rotation", 0.55, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		rtw.tween_property(ring, "modulate:a", 0.0, 0.26).set_delay(0.03)
		rtw.chain().tween_callback(ring.queue_free)

	# 3) Sparkle embers + warm blast smoke burst
	_spawn_sparkle_burst(center_px, 24 if is_mega else 16)
	var smoke := CPUParticles2D.new()
	smoke.position = center_px
	smoke.one_shot = true
	smoke.explosiveness = 0.92
	smoke.amount = 20 if is_mega else 14
	smoke.lifetime = 0.42
	smoke.spread = 180.0
	smoke.initial_velocity_min = 95.0
	smoke.initial_velocity_max = 280.0 if is_mega else 210.0
	smoke.gravity = Vector2(0.0, -40.0)
	smoke.scale_amount_min = 10.0
	smoke.scale_amount_max = 22.0 if is_mega else 16.0
	smoke.color = Color(1.0, 0.72, 0.28, 0.72)
	_fx_layer.add_child(smoke)
	smoke.emitting = true
	var stw: Tween = smoke.create_tween()
	stw.tween_interval(0.55)
	stw.tween_callback(smoke.queue_free)


func _transform_cell_to_booster_visual(pos: Vector2i, booster_type: String) -> void:
	if not is_inside_tree():
		return
	var is_jungle := GameManager.selected_biome_id == 2
	var tex_path := ""
	if is_jungle and booster_type == "rocket_h":
		tex_path = "res://assets/gems/booster_lizard_h.webp"
	elif is_jungle and booster_type == "rocket_v":
		tex_path = "res://assets/gems/booster_lizard_v.webp"
	else:
		match booster_type:
			"bomb":
				tex_path = "res://assets/gems/booster_bomb.webp"
			"rocket_h":
				tex_path = "res://assets/gems/booster_rocket_h.webp"
			"rocket_v":
				tex_path = "res://assets/gems/booster_rocket_v.webp"
			"multiball":
				tex_path = "res://assets/gems/booster_multiball_bees.webp"
			"frog":
				tex_path = "res://assets/gems/booster_frog.webp"
			_:
				return
	var old_node: Control = _piece_nodes.get(pos, null) as Control
	_piece_nodes.erase(pos)
	if old_node != null and is_instance_valid(old_node):
		old_node.queue_free()
	var tex := UiTheme.load_tex(tex_path)
	if tex == null or _pieces_layer == null:
		return
	var vis := TextureRect.new()
	vis.texture = tex
	vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vis.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vis.size = Vector2(cell_size, cell_size)
	vis.position = _cell_position(pos)
	vis.pivot_offset = Vector2(cell_size * 0.5, cell_size * 0.5)
	vis.scale = Vector2(0.35, 0.35)
	vis.modulate = Color(1.4, 1.35, 1.15, 1.0)
	vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pieces_layer.add_child(vis)
	_piece_nodes[pos] = vis
	var tw: Tween = vis.create_tween()
	tw.tween_property(vis, "scale", Vector2(1.14, 1.14), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(vis, "modulate", Color.WHITE, 0.12)
	tw.tween_property(vis, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _sweep_apply_cell(
	pos: Vector2i,
	cleared_set: Dictionary,
	damaged_set: Dictionary,
	spawned_map: Dictionary,
	sweep_dir: Vector2 = Vector2.ZERO
) -> void:
	if not is_inside_tree():
		return
	var spawned_type: String = str(spawned_map.get(pos, ""))
	if spawned_type != "":
		_transform_cell_to_booster_visual(pos, spawned_type)
		return
	_pop_grass_at(pos, sweep_dir)
	if _react_obstacle_at(pos, sweep_dir):
		return
	if cleared_set.has(pos):
		_pop_cleared_piece_at(pos)
	elif damaged_set.has(pos):
		_hit_damaged_piece_at(pos)


func _spawn_frog_jump_fx(
	origin_cell: Vector2i,
	target_cell: Vector2i,
	delay: float,
	on_land: Callable
) -> Dictionary:
	var crouch_dur: float = 0.14
	var jump_dur: float = 0.48
	var land_dur: float = 0.18
	var exit_dur: float = 0.42
	if _fx_layer == null or not is_inside_tree():
		return {
			"land_time": delay + crouch_dur + jump_dur,
			"end_time": delay + crouch_dur + jump_dur + land_dur + exit_dur,
		}
	var origin_px: Vector2 = _cell_pixel_center(origin_cell)
	var target_px: Vector2 = _cell_pixel_center(target_cell)
	var fallback_tex := UiTheme.load_tex("res://assets/gems/booster_frog.webp")
	var crouch_tex := UiTheme.load_tex("res://assets/gems/booster_frog_crouch.webp")
	var jump_tex := UiTheme.load_tex("res://assets/gems/booster_frog_jump.webp")
	var land_tex := UiTheme.load_tex("res://assets/gems/booster_frog_land.webp")
	if crouch_tex == null:
		crouch_tex = fallback_tex
	if jump_tex == null:
		jump_tex = fallback_tex
	if land_tex == null:
		land_tex = fallback_tex

	var frog := TextureRect.new()
	frog.texture = fallback_tex
	frog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frog.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frog.size = Vector2(cell_size * 1.16, cell_size * 1.16)
	frog.pivot_offset = frog.size * 0.5
	frog.position = origin_px - frog.pivot_offset
	frog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frog.visible = delay <= 0.0
	_fx_layer.add_child(frog)

	var arc_h: float = clampf(
		origin_px.distance_to(target_px) * 0.42,
		cell_size * 1.15,
		cell_size * 2.5
	)
	var delta: Vector2 = target_px - origin_px
	var dir: Vector2 = delta.normalized() if delta.length_squared() > 0.01 else Vector2.UP
	var base_rot: float = dir.angle() + PI * 0.5
	var side_sign: float = -1.0 if target_px.x < size.x * 0.5 else 1.0
	var exit_px: Vector2 = target_px + Vector2(
		side_sign * cell_size * 4.5, -cell_size * 6.5
	)
	var exit_arc_h: float = cell_size * 1.4

	var launch_cb: Callable = func() -> void:
		if not is_instance_valid(frog):
			return
		frog.visible = true
		var origin_node: Control = _piece_nodes.get(origin_cell, null) as Control
		_piece_nodes.erase(origin_cell)
		if origin_node != null and is_instance_valid(origin_node):
			origin_node.queue_free()
		if is_inside_tree():
			_pop_grass_at(origin_cell, Vector2.ZERO)

	var tween: Tween = frog.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
		tween.tween_callback(launch_cb)
	else:
		launch_cb.call()

	# 1) Windup crouch
	tween.tween_callback(func() -> void:
		if is_instance_valid(frog):
			frog.texture = crouch_tex
			if is_inside_tree():
				AudioManager.play_sfx_id("frog_croak", randf_range(0.94, 1.06), -7.5)
	)
	tween.tween_property(frog, "scale", Vector2(1.14, 0.84), crouch_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(frog, "rotation", base_rot, crouch_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# 2) Parabolic jump arc with tangent rotation
	tween.tween_callback(func() -> void:
		if is_instance_valid(frog):
			frog.texture = jump_tex
		if is_inside_tree():
			AudioManager.play_sfx_id("swap", 1.28, 1.5)
	)
	var jump_step: Callable = func(t: float) -> void:
		if not is_instance_valid(frog):
			return
		var pos_px: Vector2 = origin_px.lerp(target_px, t) + Vector2(0.0, -sin(t * PI) * arc_h)
		frog.position = pos_px - frog.pivot_offset
		frog.scale = Vector2.ONE * (1.0 + sin(t * PI) * 0.35)
		var vel: Vector2 = delta + Vector2(0.0, -cos(t * PI) * PI * arc_h)
		if vel.length_squared() > 1.0:
			frog.rotation = vel.angle() + PI * 0.5
	tween.tween_method(jump_step, 0.0, 1.0, jump_dur)

	# 3) Splash landing
	tween.tween_callback(func() -> void:
		if is_instance_valid(frog):
			frog.texture = land_tex
			frog.rotation = 0.0
			frog.position = target_px - frog.pivot_offset
			frog.scale = Vector2(1.22, 0.82)
		if is_inside_tree():
			AudioManager.play_sfx_id("grass_pop", 1.12, 2.0)
			_spawn_starburst_fx(target_px, cell_size * 1.35, Color(0.56, 0.95, 0.74, 0.90))
			_spawn_sparkle_burst(target_px, 8)
		if on_land.is_valid():
			on_land.call()
	)
	tween.tween_property(frog, "scale", Vector2.ONE, land_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# 4) Exit leap off the nearest side of the screen
	tween.tween_callback(func() -> void:
		if is_instance_valid(frog):
			frog.texture = jump_tex
	)
	var exit_step: Callable = func(t: float) -> void:
		if not is_instance_valid(frog):
			return
		var pos_px: Vector2 = target_px.lerp(exit_px, t) + Vector2(0.0, -sin(t * PI) * exit_arc_h)
		frog.position = pos_px - frog.pivot_offset
		frog.scale = Vector2.ONE * (1.0 + sin(t * PI) * 0.18)
		var vel: Vector2 = (exit_px - target_px) + Vector2(0.0, -cos(t * PI) * PI * exit_arc_h)
		if vel.length_squared() > 1.0:
			frog.rotation = vel.angle() + PI * 0.5
		if t > 0.55:
			frog.modulate.a = clampf(1.0 - (t - 0.55) / 0.45, 0.0, 1.0)
	tween.tween_method(exit_step, 0.0, 1.0, exit_dur)
	tween.tween_callback(func() -> void:
		if is_instance_valid(frog):
			frog.queue_free()
	)

	return {
		"land_time": delay + crouch_dur + jump_dur,
		"end_time": delay + crouch_dur + jump_dur + land_dur + exit_dur,
	}


func _animate_fx_step(fx_list: Array, cleared: Array, damaged: Array, spawned_boosters: Array) -> void:
	_sweep_hit_chain = 0
	if model == null or _fx_layer == null:
		await _animate_cleared(cleared)
		return

	var takeoff_dur: float = 0.26
	var swoop_dur: float = 0.22
	var turn_dur: float = 0.12
	var dash_per_cell: float = 0.050
	var dash_start_offset: float = takeoff_dur + swoop_dur + turn_dur
	var bomb_fuse_dur: float = 0.15
	var bomb_ring_step: float = 0.055
	var mb_charge_dur: float = 0.22
	var mb_stagger: float = 0.026
	var frog_stagger: float = 0.08
	var frog_crouch_dur: float = 0.14
	var frog_jump_dur: float = 0.48

	var cleared_set: Dictionary = {}
	for c in cleared:
		if c is Vector2i:
			cleared_set[c] = true
	var damaged_set: Dictionary = {}
	for d in damaged:
		if d is Vector2i:
			damaged_set[d] = true
	var spawned_map: Dictionary = {}
	for sb in spawned_boosters:
		if sb is Dictionary and sb.get("pos") is Vector2i:
			spawned_map[sb["pos"] as Vector2i] = str(sb.get("booster_type", ""))

	# 1) Normalize fx_list into concrete timeline events
	var events: Array[Dictionary] = []
	for fx in fx_list:
		if not (fx is Dictionary):
			continue
		var fx_dict: Dictionary = fx as Dictionary
		var kind: String = str(fx_dict.get("kind", ""))
		if kind == "rocket_h" or kind == "rocket_v" or kind == "cross" or kind == "mega_cross":
			var center_val: Variant = fx_dict.get("center", Vector2i(-1, -1))
			if not (center_val is Vector2i):
				continue
			var center: Vector2i = center_val as Vector2i
			var lanes: Array[Dictionary] = []
			if kind == "rocket_h":
				lanes.append({"lane": center.y, "vertical": false})
			elif kind == "rocket_v":
				lanes.append({"lane": center.x, "vertical": true})
			elif kind == "cross":
				lanes.append({"lane": center.y, "vertical": false})
				lanes.append({"lane": center.x, "vertical": true})
			elif kind == "mega_cross":
				for dy in [-1, 0, 1]:
					if center.y + dy >= 0 and center.y + dy < model.rows:
						lanes.append({"lane": center.y + dy, "vertical": false})
				for dx in [-1, 0, 1]:
					if center.x + dx >= 0 and center.x + dx < model.cols:
						lanes.append({"lane": center.x + dx, "vertical": true})
			var lane_idx: int = 0
			for lspec in lanes:
				var lane: int = int(lspec["lane"])
				var vertical: bool = bool(lspec["vertical"])
				var edge_start: Vector2 = Vector2.ZERO
				var edge_end: Vector2 = Vector2.ZERO
				var swoop_angle: float = 0.0
				var dash_angle: float = 0.0
				var lane_cells: Array[Vector2i] = []
				var initial_angle: float = -PI * 0.5 if vertical else 0.0
				if not vertical:
					var row_y: float = _cell_pixel_center(Vector2i(0, lane)).y
					var left_x: float = grid_origin.x - cell_size * 0.45
					var right_x: float = grid_origin.x + float(model.cols) * cell_size + cell_size * 0.45
					if center.x <= (model.cols - 1 - center.x):
						edge_start = Vector2(left_x, row_y)
						edge_end = Vector2(grid_origin.x + float(model.cols) * cell_size + cell_size * 0.65, row_y)
						swoop_angle = PI
						dash_angle = 0.0
						for c_idx in range(model.cols):
							lane_cells.append(Vector2i(c_idx, lane))
					else:
						edge_start = Vector2(right_x, row_y)
						edge_end = Vector2(grid_origin.x - cell_size * 0.65, row_y)
						swoop_angle = 0.0
						dash_angle = PI
						for c_idx in range(model.cols - 1, -1, -1):
							lane_cells.append(Vector2i(c_idx, lane))
				else:
					var col_x: float = _cell_pixel_center(Vector2i(lane, 0)).x
					var top_y: float = grid_origin.y - cell_size * 0.45
					var bot_y: float = grid_origin.y + float(model.rows) * cell_size + cell_size * 0.45
					if center.y <= (model.rows - 1 - center.y):
						edge_start = Vector2(col_x, top_y)
						edge_end = Vector2(col_x, grid_origin.y + float(model.rows) * cell_size + cell_size * 0.65)
						swoop_angle = -PI * 0.5
						dash_angle = PI * 0.5
						for r_idx in range(model.rows):
							lane_cells.append(Vector2i(lane, r_idx))
					else:
						edge_start = Vector2(col_x, bot_y)
						edge_end = Vector2(col_x, grid_origin.y - cell_size * 0.65)
						swoop_angle = PI * 0.5
						dash_angle = -PI * 0.5
						for r_idx in range(model.rows - 1, -1, -1):
							lane_cells.append(Vector2i(lane, r_idx))
				events.append({
					"type": "bee",
					"center": center,
					"edge_start": edge_start,
					"edge_end": edge_end,
					"swoop_angle": swoop_angle,
					"dash_angle": dash_angle,
					"initial_angle": initial_angle,
					"lane_cells": lane_cells,
					"dash_dur": dash_per_cell * float(lane_cells.size() + 1),
					"start_delay": 0.0,
					"source_kind": kind,
					"lane_index": lane_idx,
				})
				lane_idx += 1
		elif kind == "blast":
			var center_val: Variant = fx_dict.get("center", Vector2i(-1, -1))
			if center_val is Vector2i:
				events.append({
					"type": "blast",
					"center": center_val as Vector2i,
					"radius": int(fx_dict.get("radius", 1)),
					"start_delay": 0.0,
				})
		elif kind == "multiball":
			var origin_val: Variant = fx_dict.get("origin", fx_dict.get("center", Vector2i(-1, -1)))
			if origin_val is Vector2i:
				events.append({
					"type": "multiball",
					"center": origin_val as Vector2i,
					"targets": fx_dict.get("targets", []),
					"arrivals": {},
					"start_delay": 0.0,
				})
		elif kind == "screen_clear":
			var center_val: Variant = fx_dict.get("center", Vector2i(model.cols / 2, model.rows / 2))
			if center_val is Vector2i:
				events.append({
					"type": "screen_clear",
					"center": center_val as Vector2i,
					"start_delay": 0.0,
				})

	# 1b) Collect frog jump events and payload landing delays
	var frog_events: Array[Dictionary] = []
	for fx in fx_list:
		if not (fx is Dictionary):
			continue
		var fx_dict: Dictionary = fx as Dictionary
		if str(fx_dict.get("kind", "")) != "frog":
			continue
		var origin_val: Variant = fx_dict.get("origin", Vector2i(-1, -1))
		var target_val: Variant = fx_dict.get("target", Vector2i(-1, -1))
		if not (origin_val is Vector2i) or not (target_val is Vector2i):
			continue
		frog_events.append({
			"origin": origin_val as Vector2i,
			"target": target_val as Vector2i,
			"payload": str(fx_dict.get("payload", "")),
		})
	var payload_delays: Dictionary = {}
	for f_idx in range(frog_events.size()):
		var fe: Dictionary = frog_events[f_idx]
		if str(fe["payload"]) == "":
			continue
		var f_delay: float = float(f_idx) * frog_stagger
		payload_delays[fe["target"] as Vector2i] = f_delay + frog_crouch_dur + frog_jump_dur

	# 2) Compute chain-reaction start_delay across ALL event types
	var center_delay: Dictionary = {}
	var event_centers: Dictionary = {}
	for ev in events:
		event_centers[ev["center"] as Vector2i] = true

	for idx in range(events.size()):
		var ev: Dictionary = events[idx]
		var center: Vector2i = ev["center"] as Vector2i
		if center_delay.has(center):
			ev["start_delay"] = float(center_delay[center])
		else:
			var best_hit: float = INF
			var center_px: Vector2 = _cell_pixel_center(center)
			for prev_idx in range(idx):
				var prev: Dictionary = events[prev_idx]
				var ptype: String = str(prev["type"])
				var pdelay: float = float(prev["start_delay"])
				if ptype == "bee":
					var pcells: Array = prev["lane_cells"]
					if pcells.has(center):
						var ps: Vector2 = prev["edge_start"]
						var pe: Vector2 = prev["edge_end"]
						var plen: float = maxf(1.0, (pe - ps).length())
						var frac: float = clampf((center_px - ps).length() / plen, 0.0, 1.0)
						var eased_t: float = acos(clampf(1.0 - 2.0 * frac, -1.0, 1.0)) / PI
						best_hit = minf(best_hit, pdelay + dash_start_offset + float(prev["dash_dur"]) * eased_t)
				elif ptype == "blast":
					var pcenter: Vector2i = prev["center"]
					var pradius: int = int(prev["radius"])
					var d_cheb: int = maxi(absi(center.x - pcenter.x), absi(center.y - pcenter.y))
					if d_cheb <= pradius:
						best_hit = minf(best_hit, pdelay + bomb_fuse_dur + float(d_cheb) * bomb_ring_step)
				elif ptype == "multiball":
					var arrivals: Dictionary = prev["arrivals"]
					if arrivals.has(center):
						best_hit = minf(best_hit, float(arrivals[center]) + 0.12)
				elif ptype == "screen_clear":
					var pcenter: Vector2i = prev["center"]
					var dist_c: float = Vector2(center - pcenter).length()
					best_hit = minf(best_hit, pdelay + 0.26 + dist_c * 0.045)
			var d_val: float = best_hit if best_hit < INF else 0.0
			ev["start_delay"] = d_val
			center_delay[center] = d_val

		var ev_type_name: String = str(ev["type"])
		var is_frog_payload_event: bool = (
			ev_type_name == "blast"
			or (
				ev_type_name == "bee"
				and (
					str(ev.get("source_kind", "")) == "rocket_h"
					or str(ev.get("source_kind", "")) == "rocket_v"
				)
			)
		)
		if is_frog_payload_event and payload_delays.has(center):
			var land_delay: float = float(payload_delays[center])
			if land_delay > float(ev["start_delay"]):
				ev["start_delay"] = land_delay
			center_delay[center] = float(ev["start_delay"])

		# Precompute multiball comet arrival times for downstream chained bombs/bees
		if str(ev["type"]) == "multiball":
			var origin_px: Vector2 = _cell_pixel_center(center)
			var targets: Array = ev["targets"]
			var arrivals: Dictionary = {}
			for t_idx in range(targets.size()):
				var t_val: Variant = targets[t_idx]
				if not (t_val is Vector2i):
					continue
				var t_cell: Vector2i = t_val as Vector2i
				var dist: float = (_cell_pixel_center(t_cell) - origin_px).length()
				var flight_dur: float = clampf(0.22 + dist / 2100.0, 0.22, 0.36)
				arrivals[t_cell] = float(ev["start_delay"]) + mb_charge_dur + float(t_idx) * mb_stagger + flight_dur
			ev["arrivals"] = arrivals

	# 3) Schedule all animations on the shared timeline
	var handled_cells: Dictionary = {}
	for c_pos in event_centers.keys():
		handled_cells[c_pos] = true
	var removed_boosters: Dictionary = {}
	var max_end_time: float = 0.20

	var comet_tex := UiTheme.load_tex("res://assets/vfx/vfx_comet.webp")
	var aura_tex := UiTheme.load_tex("res://assets/vfx/vfx_aura_ring.webp")
	var sparkle_tex := UiTheme.load_tex("res://assets/vfx/vfx_sparkle.webp")

	# 3a) Frog parabolic jump-and-exit animations
	var frog_idx: int = 0
	for fe in frog_events:
		var f_origin: Vector2i = fe["origin"] as Vector2i
		var f_target: Vector2i = fe["target"] as Vector2i
		var f_payload: String = str(fe["payload"])
		var f_delay: float = float(frog_idx) * frog_stagger
		frog_idx += 1
		handled_cells[f_origin] = true
		var apply_target_hit: bool = f_payload == "" and not handled_cells.has(f_target)
		if apply_target_hit:
			handled_cells[f_target] = true
		var on_land_cb: Callable = func() -> void:
			if not is_inside_tree():
				return
			if apply_target_hit:
				_sweep_apply_cell(f_target, cleared_set, damaged_set, spawned_map, Vector2.ZERO)
		var frog_res: Dictionary = _spawn_frog_jump_fx(f_origin, f_target, f_delay, on_land_cb)
		var frog_land: float = float(frog_res.get("land_time", 0.0))
		max_end_time = maxf(max_end_time, frog_land + 0.16)

	var played_mega_cross_centers: Dictionary = {}
	var bee_swarm_index: int = 0
	var is_jungle := (GameManager.selected_biome_id == 2)
	for ev in events:
		var ev_type: String = str(ev["type"])
		var center: Vector2i = ev["center"] as Vector2i
		var center_px: Vector2 = _cell_pixel_center(center)
		var start_delay: float = float(ev["start_delay"])

		if ev_type == "bee":
			var edge_start: Vector2 = ev["edge_start"]
			var edge_end: Vector2 = ev["edge_end"]
			var swoop_angle: float = float(ev["swoop_angle"])
			var dash_angle: float = float(ev["dash_angle"])
			var initial_angle: float = float(ev["initial_angle"])
			var lane_cells: Array = ev["lane_cells"]
			var dash_dur: float = float(ev["dash_dur"])
			var source_kind: String = str(ev.get("source_kind", ""))
			var lane_idx: int = int(ev.get("lane_index", 0))
			if source_kind == "mega_cross":
				if not played_mega_cross_centers.has(center):
					played_mega_cross_centers[center] = true
					var mega_tw: Tween = create_tween()
					if is_jungle:
						if start_delay > 0.001:
							mega_tw.tween_interval(start_delay)
						mega_tw.tween_callback(func() -> void:
							if not is_inside_tree():
								return
							AudioManager.play_sfx_id("lizard_run", 0.96, -6.5)
						)
						mega_tw.tween_interval(0.14)
						mega_tw.tween_callback(func() -> void:
							if is_inside_tree():
								AudioManager.play_sfx_id("lizard_run", 1.08, -7.5)
						)
					else:
						if start_delay > 0.001:
							mega_tw.tween_interval(start_delay)
						mega_tw.tween_callback(func() -> void:
							if not is_inside_tree():
								return
							AudioManager.play_sfx_id("rocket", 0.92, -3.5)
						)
						mega_tw.tween_interval(0.065)
						mega_tw.tween_callback(func() -> void:
							if is_inside_tree():
								AudioManager.play_sfx_id("bee", 1.02, -2.5)
						)
						mega_tw.tween_interval(0.065)
						mega_tw.tween_callback(func() -> void:
							if is_inside_tree():
								AudioManager.play_sfx_id("bee", 1.14, -2.5)
						)
						mega_tw.tween_interval(0.065)
						mega_tw.tween_callback(func() -> void:
							if is_inside_tree():
								AudioManager.play_sfx_id("bee", 1.26, -2.5)
						)
			else:
				var swarm_pitch: float = clampf(0.92 + float(bee_swarm_index % 6) * 0.06, 0.90, 1.32)
				bee_swarm_index += 1
				var sfx_extra_delay: float = 0.07 if (source_kind == "cross" and lane_idx > 0) else 0.0
				if is_jungle:
					if start_delay <= 0.001 and sfx_extra_delay <= 0.001:
						AudioManager.play_sfx_id("lizard_run", clampf(0.94 + float(bee_swarm_index % 4) * 0.06, 0.94, 1.14), -5.5)
					else:
						var bee_sfx_tw: Tween = create_tween()
						bee_sfx_tw.tween_interval(start_delay + sfx_extra_delay)
						bee_sfx_tw.tween_callback(func() -> void:
							if is_inside_tree():
								AudioManager.play_sfx_id("lizard_run", clampf(0.94 + float(bee_swarm_index % 4) * 0.06, 0.94, 1.14), -7.0)
						)
				else:
					if start_delay <= 0.001 and sfx_extra_delay <= 0.001:
						AudioManager.play_sfx_id("bee", swarm_pitch, -1.5)
					else:
						var bee_sfx_tw: Tween = create_tween()
						bee_sfx_tw.tween_interval(start_delay + sfx_extra_delay)
						bee_sfx_tw.tween_callback(func() -> void:
							if is_inside_tree():
								AudioManager.play_sfx_id("bee", swarm_pitch, -2.0)
						)

			var bee := BumblebeeFlyer.new()
			bee.bee_size = cell_size
			bee.position = center_px
			bee.flight_angle = initial_angle
			bee.buzz_strength = 1.15
			bee.lift_height = 0.0
			bee.visible = (start_delay <= 0.001)
			_fx_layer.add_child(bee)
			_active_bees.append(bee)

			var btw: Tween = bee.create_tween()
			if start_delay <= 0.001:
				if not removed_boosters.has(center):
					removed_boosters[center] = true
					var bnode: Control = _piece_nodes.get(center, null) as Control
					_piece_nodes.erase(center)
					if bnode != null and is_instance_valid(bnode):
						bnode.queue_free()
					_pop_grass_at(center, Vector2.ZERO)
			else:
				btw.tween_interval(start_delay)
				btw.tween_callback(func() -> void:
					if not is_inside_tree():
						return
					if not removed_boosters.has(center):
						removed_boosters[center] = true
						var bnode: Control = _piece_nodes.get(center, null) as Control
						_piece_nodes.erase(center)
						if bnode != null and is_instance_valid(bnode):
							_spawn_clear_sparks(center, bnode)
							bnode.queue_free()
						_pop_grass_at(center, Vector2.ZERO)
					if is_instance_valid(bee):
						bee.visible = true
				)

			if is_jungle:
				var liz_start_dur: float = 0.04
				var liz_turn_dur: float = 0.11
				var first_leg_dur: float = 0.06 if center_px.distance_to(edge_start) < cell_size * 0.6 else maxf(0.16, swoop_dur * 1.4)
				var liz_dash_dur: float = dash_dur * 1.45
				var exit_end: Vector2 = edge_end + (edge_end - edge_start).normalized() * (cell_size * 0.55)
				btw.tween_property(bee, "flight_angle", swoop_angle, liz_start_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				btw.tween_callback(func() -> void:
					if is_instance_valid(bee):
						bee.set_trail_emitting(true)
				)
				btw.tween_property(bee, "position", edge_start, first_leg_dur).set_trans(Tween.TRANS_LINEAR)
				btw.tween_property(bee, "flight_angle", dash_angle, liz_turn_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				btw.tween_property(bee, "position", exit_end, liz_dash_dur).set_trans(Tween.TRANS_LINEAR)
				btw.tween_callback(func() -> void:
					if is_instance_valid(bee):
						bee.set_trail_emitting(false)
				)
				btw.tween_property(bee, "modulate:a", 0.0, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				btw.tween_callback(func() -> void:
					if is_instance_valid(bee):
						bee.queue_free()
				)

				var leg1_vec: Vector2 = edge_start - center_px
				var leg1_len: float = leg1_vec.length()
				for pos_val in lane_cells:
					var pos: Vector2i = pos_val as Vector2i
					var has_grass_here: bool = _backdrop_layer != null and _backdrop_layer.pending_grass_cells.has(pos)
					var has_obs_here: bool = _pending_obstacle_changes.has(pos)
					if not cleared_set.has(pos) and not damaged_set.has(pos) and not has_grass_here and not has_obs_here:
						continue
					if handled_cells.has(pos):
						continue
					handled_cells[pos] = true
					var cpos: Vector2 = _cell_pixel_center(pos)
					var is_clear: bool = cleared_set.has(pos)
					var on_first_leg: bool = leg1_len > 1.0 and (cpos - center_px).dot(leg1_vec) > 0.0
					if on_first_leg:
						var frac1: float = clampf((cpos - center_px).length() / leg1_len, 0.0, 1.0)
						var trigger_time: float = start_delay + liz_start_dur + first_leg_dur * frac1
						var hit_dir: Vector2 = leg1_vec.normalized()
						var ptw: Tween = create_tween()
						ptw.tween_interval(trigger_time)
						ptw.tween_callback(_on_bee_hit_cell.bind(pos, is_clear, hit_dir))
					else:
						var full_len: float = maxf(1.0, (exit_end - edge_start).length())
						var frac2: float = clampf((cpos - edge_start).length() / full_len, 0.0, 1.0)
						var trigger_time: float = start_delay + liz_start_dur + first_leg_dur + liz_turn_dur + liz_dash_dur * frac2
						var hit_dir: Vector2 = (exit_end - edge_start).normalized()
						var ptw: Tween = create_tween()
						ptw.tween_interval(trigger_time)
						ptw.tween_callback(_on_bee_hit_cell.bind(pos, is_clear, hit_dir))
				max_end_time = maxf(max_end_time, start_delay + liz_start_dur + first_leg_dur + liz_turn_dur + liz_dash_dur + 0.18)
			else:
				btw.tween_property(bee, "lift_height", 1.0, takeoff_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				btw.parallel().tween_property(bee, "flight_angle", swoop_angle, takeoff_dur * 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				btw.tween_callback(func() -> void:
					if is_instance_valid(bee):
						bee.set_trail_emitting(true)
				)
				btw.tween_property(bee, "position", edge_start, swoop_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				btw.tween_property(bee, "flight_angle", dash_angle, turn_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				btw.parallel().tween_property(bee, "buzz_strength", 0.30, turn_dur)
				btw.tween_property(bee, "position", edge_end, dash_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				btw.tween_callback(func() -> void:
					if is_instance_valid(bee):
						bee.set_trail_emitting(false)
				)
				btw.tween_property(bee, "modulate:a", 0.0, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				btw.tween_callback(func() -> void:
					if is_instance_valid(bee):
						bee.queue_free()
				)

				var dash_start_time: float = start_delay + dash_start_offset
				var sweep_dir: Vector2 = (edge_end - edge_start).normalized()
				for pos_val in lane_cells:
					var pos: Vector2i = pos_val as Vector2i
					var has_grass_here: bool = _backdrop_layer != null and _backdrop_layer.pending_grass_cells.has(pos)
					var has_obs_here: bool = _pending_obstacle_changes.has(pos)
					if not cleared_set.has(pos) and not damaged_set.has(pos) and not has_grass_here and not has_obs_here:
						continue
					if handled_cells.has(pos):
						continue
					handled_cells[pos] = true
					var cpos: Vector2 = _cell_pixel_center(pos)
					var total_len: float = maxf(1.0, (edge_end - edge_start).length())
					var frac: float = clampf((cpos - edge_start).length() / total_len, 0.0, 1.0)
					var eased_t: float = acos(clampf(1.0 - 2.0 * frac, -1.0, 1.0)) / PI
					var trigger_time: float = dash_start_time + dash_dur * eased_t
					var is_clear: bool = cleared_set.has(pos)
					var ptw: Tween = create_tween()
					ptw.tween_interval(trigger_time)
					ptw.tween_callback(_on_bee_hit_cell.bind(pos, is_clear, sweep_dir))

				max_end_time = maxf(max_end_time, dash_start_time + dash_dur + 0.18)

		elif ev_type == "blast":
			var radius: int = int(ev["radius"])
			var detonate_time: float = start_delay + bomb_fuse_dur

			# Fuse swell on bomb sprite before detonation
			var fuse_tw: Tween = create_tween()
			if start_delay > 0.001:
				fuse_tw.tween_interval(start_delay)
			fuse_tw.tween_callback(func() -> void:
				if not is_inside_tree():
					return
				var bnode: Control = _piece_nodes.get(center, null) as Control
				if bnode != null and is_instance_valid(bnode):
					bnode.pivot_offset = bnode.size * 0.5
					var swell: Tween = bnode.create_tween()
					swell.tween_property(bnode, "scale", Vector2(1.32, 1.32), bomb_fuse_dur * 0.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					swell.parallel().tween_property(bnode, "modulate", Color(1.65, 1.15, 0.72, 1.0), bomb_fuse_dur * 0.65)
					swell.tween_property(bnode, "scale", Vector2(0.86, 0.86), bomb_fuse_dur * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			)
			fuse_tw.tween_interval(bomb_fuse_dur)
			fuse_tw.tween_callback(func() -> void:
				if not is_inside_tree():
					return
				if not removed_boosters.has(center):
					removed_boosters[center] = true
					var bnode: Control = _piece_nodes.get(center, null) as Control
					_piece_nodes.erase(center)
					if bnode != null and is_instance_valid(bnode):
						bnode.queue_free()
				_pop_grass_at(center, Vector2.ZERO)
				_spawn_bomb_detonation_fx(center_px, radius)
				AudioManager.play_sfx_id("bomb", randf_range(0.95, 1.06), 0.0)
			)

			# Ring-by-ring blast wave hits cells radially outward
			for dy in range(-radius, radius + 1):
				for dx in range(-radius, radius + 1):
					var pos := Vector2i(center.x + dx, center.y + dy)
					if not model.in_bounds(pos) or pos == center:
						continue
					var has_grass_here: bool = _backdrop_layer != null and _backdrop_layer.pending_grass_cells.has(pos)
					var has_obs_here: bool = _pending_obstacle_changes.has(pos)
					if not cleared_set.has(pos) and not damaged_set.has(pos) and not has_grass_here and not has_obs_here:
						continue
					if handled_cells.has(pos):
						continue
					handled_cells[pos] = true
					var ring_dist: int = maxi(absi(dx), absi(dy))
					var hit_delay: float = detonate_time + float(ring_dist) * bomb_ring_step
					var radial_dir: Vector2 = Vector2(float(dx), float(dy)).normalized()
					var is_clear: bool = cleared_set.has(pos)
					var htw: Tween = create_tween()
					htw.tween_interval(hit_delay)
					htw.tween_callback(_on_bee_hit_cell.bind(pos, is_clear, radial_dir))

			max_end_time = maxf(max_end_time, detonate_time + float(radius) * bomb_ring_step + 0.24)

		elif ev_type == "multiball":
			var targets: Array = ev["targets"]
			var charge_tw: Tween = create_tween()
			if start_delay > 0.001:
				charge_tw.tween_interval(start_delay)
			charge_tw.tween_callback(func() -> void:
				if not is_inside_tree():
					return
				AudioManager.play_sfx_id("multiball", 1.0, 0.0)
				var onode: Control = _piece_nodes.get(center, null) as Control
				_piece_nodes.erase(center)
				if onode != null and is_instance_valid(onode):
					onode.pivot_offset = onode.size * 0.5
					var spin_tw: Tween = onode.create_tween()
					spin_tw.tween_property(onode, "scale", Vector2(1.26, 1.26), mb_charge_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					spin_tw.parallel().tween_property(onode, "rotation", TAU * 0.75, mb_charge_dur + 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					spin_tw.parallel().tween_property(onode, "modulate", Color(1.45, 1.38, 1.15, 1.0), mb_charge_dur)
					spin_tw.tween_interval(maxf(0.08, float(targets.size()) * mb_stagger))
					spin_tw.tween_property(onode, "scale", Vector2.ZERO, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
					spin_tw.parallel().tween_property(onode, "modulate:a", 0.0, 0.12)
					spin_tw.tween_callback(func() -> void:
						_pop_grass_at(center, Vector2.ZERO)
						_spawn_starburst_fx(center_px, cell_size * 1.85)
						_spawn_sparkle_burst(center_px, 16)
						if is_instance_valid(onode):
							onode.queue_free()
					)
				else:
					_pop_grass_at(center, Vector2.ZERO)

				if aura_tex != null:
					var aura := TextureRect.new()
					aura.texture = aura_tex
					aura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					aura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					var aura_sz: float = cell_size * 1.75
					aura.size = Vector2(aura_sz, aura_sz)
					aura.pivot_offset = Vector2(aura_sz * 0.5, aura_sz * 0.5)
					aura.position = center_px - aura.pivot_offset
					aura.scale = Vector2(0.32, 0.32)
					aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
					_fx_layer.add_child(aura)
					var atw: Tween = aura.create_tween()
					atw.tween_property(aura, "scale", Vector2(1.22, 1.22), mb_charge_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					atw.parallel().tween_property(aura, "rotation", -TAU * 0.5, mb_charge_dur + 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
					atw.tween_property(aura, "scale", Vector2(1.55, 1.55), 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					atw.parallel().tween_property(aura, "modulate:a", 0.0, 0.20)
					atw.tween_callback(aura.queue_free)
				_spawn_sparkle_burst(center_px, 10)
			)

			for i in range(targets.size()):
				var t_val: Variant = targets[i]
				if not (t_val is Vector2i):
					continue
				var target_cell: Vector2i = t_val as Vector2i
				var spawned_type: String = str(spawned_map.get(target_cell, ""))
				if spawned_type == "":
					handled_cells[target_cell] = true
				var target_px: Vector2 = _cell_pixel_center(target_cell)
				var delta: Vector2 = target_px - center_px
				var dist: float = delta.length()
				var dir: Vector2 = delta.normalized() if dist > 1.0 else Vector2.RIGHT
				var perp: Vector2 = Vector2(-dir.y, dir.x)
				var arc_sign: float = 1.0 if (i % 2 == 0) else -1.0
				var ctrl_px: Vector2 = (center_px + target_px) * 0.5 + perp * clampf(dist * 0.28, 48.0, 145.0) * arc_sign
				var launch_delay: float = start_delay + mb_charge_dur + float(i) * mb_stagger
				var flight_dur: float = clampf(0.22 + dist / 2100.0, 0.22, 0.36)
				var is_clear: bool = cleared_set.has(target_cell)
				var is_damaged: bool = damaged_set.has(target_cell)

				var comet_holder := Control.new()
				comet_holder.position = center_px
				comet_holder.visible = false
				comet_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_fx_layer.add_child(comet_holder)

				var comet_sz: float = cell_size * 0.96
				if comet_tex != null:
					var comet_rect := TextureRect.new()
					comet_rect.texture = comet_tex
					comet_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					comet_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					comet_rect.size = Vector2(comet_sz, comet_sz)
					comet_rect.position = Vector2(-comet_sz * 0.38, -comet_sz * 0.62)
					comet_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
					comet_holder.add_child(comet_rect)

				var trail := CPUParticles2D.new()
				trail.emitting = false
				trail.amount = 14
				trail.lifetime = 0.24
				trail.spread = 28.0
				trail.initial_velocity_min = 15.0
				trail.initial_velocity_max = 50.0
				trail.gravity = Vector2.ZERO
				if sparkle_tex != null:
					trail.texture = sparkle_tex
					trail.scale_amount_min = 0.032
					trail.scale_amount_max = 0.072
				else:
					trail.scale_amount_min = 3.0
					trail.scale_amount_max = 6.0
				trail.color = Color(1.0, 0.94, 0.68, 0.92)
				comet_holder.add_child(trail)

				var ctw: Tween = comet_holder.create_tween()
				ctw.tween_interval(launch_delay)
				ctw.tween_callback(func() -> void:
					if is_instance_valid(comet_holder):
						comet_holder.visible = true
						trail.emitting = true
				)
				var fly_step: Callable = func(t: float) -> void:
					if not is_instance_valid(comet_holder):
						return
					var u: float = 1.0 - t
					var pos_now: Vector2 = u * u * center_px + 2.0 * u * t * ctrl_px + t * t * target_px
					var tangent: Vector2 = 2.0 * u * (ctrl_px - center_px) + 2.0 * t * (target_px - ctrl_px)
					comet_holder.position = pos_now
					if tangent.length_squared() > 0.01:
						comet_holder.rotation = tangent.angle() - 2.356
				ctw.tween_method(fly_step, 0.0, 1.0, flight_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				ctw.tween_callback(func() -> void:
					if not is_inside_tree():
						return
					_spawn_starburst_fx(target_px, cell_size * 1.48)
					if spawned_type != "":
						_transform_cell_to_booster_visual(target_cell, spawned_type)
					else:
						_pop_grass_at(target_cell, dir)
						if not _react_obstacle_at(target_cell, dir):
							if is_clear:
								_pop_cleared_piece_at(target_cell)
							elif is_damaged:
								_hit_damaged_piece_at(target_cell)
					if is_instance_valid(trail):
						trail.emitting = false
					if is_instance_valid(comet_holder):
						for child in comet_holder.get_children():
							if child is TextureRect:
								child.visible = false
				)
				ctw.tween_interval(0.26)
				ctw.tween_callback(comet_holder.queue_free)

				max_end_time = maxf(max_end_time, launch_delay + flight_dur + 0.16)

		elif ev_type == "screen_clear":
			var wave_delay: float = start_delay + 0.24
			var sctw: Tween = create_tween()
			if start_delay > 0.001:
				sctw.tween_interval(start_delay)
			sctw.tween_callback(func() -> void:
				if not is_inside_tree():
					return
				AudioManager.play_sfx_id("multiball", 0.92, 0.0)
				_spawn_sparkle_burst(center_px, 28)
				if aura_tex != null:
					var big_ring := TextureRect.new()
					big_ring.texture = aura_tex
					big_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					big_ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					var rsz: float = cell_size * 2.2
					big_ring.size = Vector2(rsz, rsz)
					big_ring.pivot_offset = Vector2(rsz * 0.5, rsz * 0.5)
					big_ring.position = center_px - big_ring.pivot_offset
					big_ring.scale = Vector2(0.35, 0.35)
					big_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
					_fx_layer.add_child(big_ring)
					var btw: Tween = big_ring.create_tween()
					btw.set_parallel(true)
					btw.tween_property(big_ring, "scale", Vector2(5.2, 5.2), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					btw.tween_property(big_ring, "rotation", TAU * 0.5, 0.55)
					btw.tween_property(big_ring, "modulate:a", 0.0, 0.45).set_delay(0.10)
					btw.chain().tween_callback(big_ring.queue_free)
			)
			sctw.tween_interval(0.24)
			sctw.tween_callback(func() -> void:
				if not is_inside_tree():
					return
				AudioManager.play_sfx_id("bomb", 0.85, -1.0)
				_trigger_board_shake(12.0, 0.28)
				SettingsManager.vibrate_heavy()
				_spawn_starburst_fx(center_px, cell_size * 4.6, Color(1.0, 0.94, 0.65, 1.0))
			)

			for r in range(model.rows):
				for c in range(model.cols):
					var pos := Vector2i(c, r)
					if handled_cells.has(pos):
						continue
					var has_grass_here: bool = _backdrop_layer != null and _backdrop_layer.pending_grass_cells.has(pos)
					var has_obs_here: bool = _pending_obstacle_changes.has(pos)
					if not cleared_set.has(pos) and not damaged_set.has(pos) and not has_grass_here and not has_obs_here:
						continue
					handled_cells[pos] = true
					var dist_c: float = Vector2(pos - center).length()
					var hit_t: float = wave_delay + dist_c * 0.045
					var radial_dir: Vector2 = Vector2(pos - center).normalized() if dist_c > 0.1 else Vector2.ZERO
					var is_clear: bool = cleared_set.has(pos)
					var wtw: Tween = create_tween()
					wtw.tween_interval(hit_t)
					wtw.tween_callback(_on_bee_hit_cell.bind(pos, is_clear, radial_dir))
					max_end_time = maxf(max_end_time, hit_t + 0.22)

	# 4) Fallback for any remaining cleared/damaged cells not covered by a specific event
	for key in cleared_set.keys():
		var pos: Vector2i = key as Vector2i
		if not handled_cells.has(pos):
			_pop_grass_at(pos, Vector2.ZERO)
			if not _react_obstacle_at(pos, Vector2.ZERO):
				_pop_cleared_piece_at(pos)

	var wait_tw: Tween = create_tween()
	wait_tw.tween_interval(maxf(0.22, max_end_time))
	await wait_tw.finished
	_clear_active_bees()


func _has_bumblebee_fx(fx_list: Array) -> bool:
	for fx in fx_list:
		if not (fx is Dictionary):
			continue
		var kind: String = str((fx as Dictionary).get("kind", ""))
		if kind == "rocket_h" or kind == "rocket_v" or kind == "cross" or kind == "mega_cross":
			return true
	return false


func _has_multiball_fx(fx_list: Array) -> bool:
	for fx in fx_list:
		if not (fx is Dictionary):
			continue
		if str((fx as Dictionary).get("kind", "")) == "multiball":
			return true
	return false


func _spawn_starburst_fx(center: Vector2, size_px: float, tint: Color = Color.WHITE) -> void:
	if _fx_layer == null or not is_inside_tree():
		return
	var burst_tex := UiTheme.load_tex("res://assets/vfx/vfx_starburst.webp")
	if burst_tex == null:
		return
	var burst := TextureRect.new()
	burst.texture = burst_tex
	burst.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	burst.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	burst.size = Vector2(size_px, size_px)
	burst.pivot_offset = Vector2(size_px * 0.5, size_px * 0.5)
	burst.position = center - burst.pivot_offset
	burst.scale = Vector2(0.22, 0.22)
	burst.rotation = randf_range(-0.35, 0.35)
	burst.modulate = tint
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_layer.add_child(burst)

	var tw: Tween = burst.create_tween()
	tw.tween_property(burst, "scale", Vector2(1.18, 1.18), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(burst, "rotation", burst.rotation + 0.35, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(burst, "scale", Vector2(1.38, 1.38), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(burst, "modulate:a", 0.0, 0.16)
	tw.tween_callback(burst.queue_free)


func _spawn_sparkle_burst(center: Vector2, amount: int = 12) -> void:
	if _fx_layer == null or not is_inside_tree():
		return
	var sparkle_tex := UiTheme.load_tex("res://assets/vfx/vfx_sparkle.webp")
	var particles := CPUParticles2D.new()
	particles.position = center
	particles.one_shot = true
	particles.explosiveness = 0.85
	particles.amount = amount
	particles.lifetime = 0.42
	particles.spread = 180.0
	particles.initial_velocity_min = 75.0
	particles.initial_velocity_max = 210.0
	particles.gravity = Vector2(0.0, 80.0)
	if sparkle_tex != null:
		particles.texture = sparkle_tex
		particles.scale_amount_min = 0.045
		particles.scale_amount_max = 0.095
	else:
		particles.scale_amount_min = 4.0
		particles.scale_amount_max = 8.0
	particles.color = Color(1.0, 0.96, 0.78, 1.0)
	_fx_layer.add_child(particles)
	particles.emitting = true
	var cleanup_tw: Tween = particles.create_tween()
	cleanup_tw.tween_interval(0.55)
	cleanup_tw.tween_callback(particles.queue_free)


func _animate_multiball_step(fx_list: Array, cleared: Array, damaged: Array) -> void:
	if model == null or _fx_layer == null:
		await _animate_cleared(cleared)
		return

	var cleared_set: Dictionary = {}
	for c in cleared:
		if c is Vector2i:
			cleared_set[c] = true
	var damaged_set: Dictionary = {}
	for d in damaged:
		if d is Vector2i:
			damaged_set[d] = true
	var handled_cells: Dictionary = {}

	var comet_tex := UiTheme.load_tex("res://assets/vfx/vfx_comet.webp")
	var aura_tex := UiTheme.load_tex("res://assets/vfx/vfx_aura_ring.webp")
	var sparkle_tex := UiTheme.load_tex("res://assets/vfx/vfx_sparkle.webp")

	var charge_dur: float = 0.22
	var stagger: float = 0.026
	var max_end_time: float = charge_dur + 0.16

	for fx in fx_list:
		if not (fx is Dictionary):
			continue
		var fx_dict: Dictionary = fx as Dictionary
		if str(fx_dict.get("kind", "")) != "multiball":
			continue

		var origin_val: Variant = fx_dict.get("origin", fx_dict.get("center", Vector2i(-1, -1)))
		if not (origin_val is Vector2i):
			continue
		var origin_cell: Vector2i = origin_val as Vector2i
		var origin_px: Vector2 = _cell_pixel_center(origin_cell)
		var targets: Array = fx_dict.get("targets", [])
		handled_cells[origin_cell] = true

		# Phase 1: Charge-up spin on the multiball piece + expanding golden aura ring
		var origin_node: Control = _piece_nodes.get(origin_cell, null) as Control
		_piece_nodes.erase(origin_cell)
		if origin_node != null and is_instance_valid(origin_node):
			origin_node.pivot_offset = origin_node.size * 0.5
			var spin_tw: Tween = origin_node.create_tween()
			spin_tw.tween_property(origin_node, "scale", Vector2(1.26, 1.26), charge_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			spin_tw.parallel().tween_property(origin_node, "rotation", TAU * 0.75, charge_dur + 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			spin_tw.parallel().tween_property(origin_node, "modulate", Color(1.45, 1.38, 1.15, 1.0), charge_dur)
			var pop_delay: float = maxf(0.08, float(targets.size()) * stagger)
			spin_tw.tween_interval(pop_delay)
			spin_tw.tween_property(origin_node, "scale", Vector2.ZERO, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			spin_tw.parallel().tween_property(origin_node, "modulate:a", 0.0, 0.12)
			spin_tw.tween_callback(func() -> void:
				_pop_grass_at(origin_cell, Vector2.ZERO)
				_spawn_starburst_fx(origin_px, cell_size * 1.85)
				_spawn_sparkle_burst(origin_px, 16)
				if is_instance_valid(origin_node):
					origin_node.queue_free()
			)
		else:
			_pop_grass_at(origin_cell, Vector2.ZERO)

		if aura_tex != null:
			var aura := TextureRect.new()
			aura.texture = aura_tex
			aura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			aura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var aura_sz: float = cell_size * 1.75
			aura.size = Vector2(aura_sz, aura_sz)
			aura.pivot_offset = Vector2(aura_sz * 0.5, aura_sz * 0.5)
			aura.position = origin_px - aura.pivot_offset
			aura.scale = Vector2(0.32, 0.32)
			aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_fx_layer.add_child(aura)
			var aura_tw: Tween = aura.create_tween()
			aura_tw.tween_property(aura, "scale", Vector2(1.22, 1.22), charge_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			aura_tw.parallel().tween_property(aura, "rotation", -TAU * 0.5, charge_dur + 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			aura_tw.tween_property(aura, "scale", Vector2(1.55, 1.55), 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			aura_tw.parallel().tween_property(aura, "modulate:a", 0.0, 0.20)
			aura_tw.tween_callback(aura.queue_free)

		_spawn_sparkle_burst(origin_px, 10)

		# Phase 2: Curved Bezier volley of watercolor golden comets to every target
		for i in range(targets.size()):
			var target_val: Variant = targets[i]
			if not (target_val is Vector2i):
				continue
			var target_cell: Vector2i = target_val as Vector2i
			handled_cells[target_cell] = true
			var target_px: Vector2 = _cell_pixel_center(target_cell)
			var delta: Vector2 = target_px - origin_px
			var dist: float = delta.length()
			var dir: Vector2 = delta.normalized() if dist > 1.0 else Vector2.RIGHT
			var perp: Vector2 = Vector2(-dir.y, dir.x)
			var arc_sign: float = 1.0 if (i % 2 == 0) else -1.0
			var arc_mag: float = clampf(dist * 0.28, 48.0, 145.0) * arc_sign
			var ctrl_px: Vector2 = (origin_px + target_px) * 0.5 + perp * arc_mag

			var launch_delay: float = charge_dur + float(i) * stagger
			var flight_dur: float = clampf(0.22 + dist / 2100.0, 0.22, 0.36)
			var is_clear: bool = cleared_set.has(target_cell)
			var is_damaged: bool = damaged_set.has(target_cell)

			var comet_holder := Control.new()
			comet_holder.position = origin_px
			comet_holder.visible = false
			comet_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_fx_layer.add_child(comet_holder)

			var comet_sz: float = cell_size * 0.96
			if comet_tex != null:
				var comet_rect := TextureRect.new()
				comet_rect.texture = comet_tex
				comet_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				comet_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				comet_rect.size = Vector2(comet_sz, comet_sz)
				comet_rect.position = Vector2(-comet_sz * 0.38, -comet_sz * 0.62)
				comet_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				comet_holder.add_child(comet_rect)

			var trail := CPUParticles2D.new()
			trail.emitting = false
			trail.amount = 14
			trail.lifetime = 0.24
			trail.spread = 28.0
			trail.initial_velocity_min = 15.0
			trail.initial_velocity_max = 50.0
			trail.gravity = Vector2.ZERO
			if sparkle_tex != null:
				trail.texture = sparkle_tex
				trail.scale_amount_min = 0.032
				trail.scale_amount_max = 0.072
			else:
				trail.scale_amount_min = 3.0
				trail.scale_amount_max = 6.0
			trail.color = Color(1.0, 0.94, 0.68, 0.92)
			comet_holder.add_child(trail)

			var ctw: Tween = comet_holder.create_tween()
			ctw.tween_interval(launch_delay)
			ctw.tween_callback(func() -> void:
				if is_instance_valid(comet_holder):
					comet_holder.visible = true
					trail.emitting = true
			)
			var fly_step: Callable = func(t: float) -> void:
				if not is_instance_valid(comet_holder):
					return
				var u: float = 1.0 - t
				var pos_now: Vector2 = u * u * origin_px + 2.0 * u * t * ctrl_px + t * t * target_px
				var tangent: Vector2 = 2.0 * u * (ctrl_px - origin_px) + 2.0 * t * (target_px - ctrl_px)
				comet_holder.position = pos_now
				if tangent.length_squared() > 0.01:
					# vfx_comet.webp head points down-left (~135 deg = 2.356 rad)
					comet_holder.rotation = tangent.angle() - 2.356
			ctw.tween_method(fly_step, 0.0, 1.0, flight_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			ctw.tween_callback(func() -> void:
				if not is_inside_tree():
					return
				_spawn_starburst_fx(target_px, cell_size * 1.48)
				_pop_grass_at(target_cell, dir)
				if not _react_obstacle_at(target_cell, dir):
					if is_clear:
						_pop_cleared_piece_at(target_cell)
					elif is_damaged:
						_hit_damaged_piece_at(target_cell)
				if is_instance_valid(trail):
					trail.emitting = false
				if is_instance_valid(comet_holder):
					for child in comet_holder.get_children():
						if child is TextureRect:
							child.visible = false
			)
			ctw.tween_interval(0.26)
			ctw.tween_callback(comet_holder.queue_free)

			max_end_time = maxf(max_end_time, launch_delay + flight_dur + 0.14)

	for key in cleared_set.keys():
		var pos: Vector2i = key as Vector2i
		if not handled_cells.has(pos):
			_pop_grass_at(pos, Vector2.ZERO)
			_pop_cleared_piece_at(pos)

	var wait_tw: Tween = create_tween()
	wait_tw.tween_interval(maxf(0.22, max_end_time))
	await wait_tw.finished


func _pop_cleared_piece_at(pos: Vector2i) -> void:
	var node: Control = _piece_nodes.get(pos, null) as Control
	_piece_nodes.erase(pos)
	if node != null and is_instance_valid(node):
		if node is BoardPieceVisual:
			var bpv: BoardPieceVisual = node as BoardPieceVisual
			var g_center: Vector2 = node.get_global_rect().get_center()
			if bpv.entity_type == "gem" and bpv.gem_color >= 0:
				goal_piece_cleared.emit("gem", bpv.gem_color, g_center)
			elif bpv.entity_type == "obstacle" and bpv.obstacle_type != "none":
				goal_piece_cleared.emit(bpv.obstacle_type, -1, g_center)
		node.pivot_offset = node.size * 0.5
		_spawn_clear_sparks(pos, node)
		var tween: Tween = node.create_tween()
		tween.tween_property(
			node, "scale", Vector2(1.18, 1.18), 0.05
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(
			node, "modulate", Color(1.6, 1.6, 1.6, 1.0), 0.05
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(
			node, "scale", Vector2.ZERO, 0.11
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(node, "modulate:a", 0.0, 0.11)
		tween.tween_callback(node.queue_free)


func _hit_damaged_piece_at(pos: Vector2i) -> void:
	if _backdrop_layer != null:
		_backdrop_layer.queue_redraw()
	if _overlay_layer != null:
		_overlay_layer.queue_redraw()
	var node: Control = _piece_nodes.get(pos, null) as Control
	_spawn_clear_sparks(pos, node)
	if node != null and is_instance_valid(node) and not node.is_queued_for_deletion():
		if model != null and node is BoardPieceVisual:
			var cell: CellData = model.get_cell(pos)
			if cell != null and _cell_has_renderable_piece(cell):
				_sync_piece_node(node as BoardPieceVisual, cell)
		node.pivot_offset = node.size * 0.5
		node.modulate = Color(1.5, 1.5, 1.5, 1.0)
		node.scale = Vector2(1.16, 0.86)
		var tween: Tween = node.create_tween()
		tween.tween_property(
			node, "scale", Vector2.ONE, 0.16
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(node, "modulate", Color.WHITE, 0.16)


func _on_bee_hit_cell(pos: Vector2i, is_clear: bool, sweep_dir: Vector2 = Vector2.ZERO) -> void:
	if not is_inside_tree():
		return
	var had_pending_grass: bool = _backdrop_layer != null and _backdrop_layer.pending_grass_cells.has(pos)
	var had_pending_crate: bool = false
	var had_pending_weed: bool = false
	if _pending_obstacle_changes.has(pos):
		var obs_info: Dictionary = _pending_obstacle_changes[pos] as Dictionary
		var obs_type: String = str(obs_info.get("type", ""))
		had_pending_crate = obs_type == "crate"
		had_pending_weed = obs_type == "weed"
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_sweep_hit_sfx_ms >= 55:
		if had_pending_crate:
			AudioManager.play_sfx_id("crate_hit", randf_range(0.95, 1.15), -3.0)
			_step_crate_sfx_played = true
			_last_sweep_hit_sfx_ms = now_ms
		elif had_pending_grass or had_pending_weed:
			AudioManager.play_sfx_id("grass_pop", randf_range(0.95, 1.15), -3.5)
			_step_grass_sfx_played = true
			_last_sweep_hit_sfx_ms = now_ms
		elif is_clear:
			AudioManager.play_sfx_id("match", clampf(1.0 + float(_sweep_hit_chain) * 0.06, 1.0, 1.55), -4.0)
			_sweep_hit_chain += 1
			_last_sweep_hit_sfx_ms = now_ms
	_pop_grass_at(pos, sweep_dir)
	if _react_obstacle_at(pos, sweep_dir):
		return
	if is_clear:
		_pop_cleared_piece_at(pos)
	else:
		_hit_damaged_piece_at(pos)


func _animate_bumblebee_step(fx_list: Array, cleared: Array, damaged: Array) -> void:
	if model == null or _fx_layer == null:
		await _animate_cleared(cleared)
		return
	var is_jungle := (GameManager.selected_biome_id == 2)
	var takeoff_dur: float = 0.28
	var swoop_dur: float = 0.24
	var turn_dur: float = 0.13
	var dash_per_cell: float = 0.052

	var cleared_set: Dictionary = {}
	for c in cleared:
		if c is Vector2i:
			cleared_set[c] = true
	var damaged_set: Dictionary = {}
	for d in damaged:
		if d is Vector2i:
			damaged_set[d] = true
	var handled_cells: Dictionary = {}

	var flight_specs: Array[Dictionary] = []
	for fx in fx_list:
		if not (fx is Dictionary):
			continue
		var fx_dict: Dictionary = fx as Dictionary
		var kind: String = str(fx_dict.get("kind", ""))
		var center_val: Variant = fx_dict.get("center", Vector2i(-1, -1))
		if not (center_val is Vector2i):
			continue
		var center: Vector2i = center_val as Vector2i
		var spec_kind: String = kind  # store kind for later use in bee sounds
		if kind == "rocket_h":
			flight_specs.append({"center": center, "lane": center.y, "vertical": false, "source_kind": spec_kind})
		elif kind == "rocket_v":
			flight_specs.append({"center": center, "lane": center.x, "vertical": true, "source_kind": spec_kind})
		elif kind == "cross":
			flight_specs.append({"center": center, "lane": center.y, "vertical": false, "source_kind": spec_kind})
			flight_specs.append({"center": center, "lane": center.x, "vertical": true, "source_kind": spec_kind})
		elif kind == "mega_cross":
			for dy in [-1, 0, 1]:
				var lane_y: int = center.y + dy
				if lane_y >= 0 and lane_y < model.rows:
					flight_specs.append({"center": center, "lane": lane_y, "vertical": false, "source_kind": spec_kind})
			for dx in [-1, 0, 1]:
				var lane_x: int = center.x + dx
				if lane_x >= 0 and lane_x < model.cols:
					flight_specs.append({"center": center, "lane": lane_x, "vertical": true, "source_kind": spec_kind})

	var removed_boosters: Dictionary = {}
	for spec in flight_specs:
		var c_pos: Vector2i = spec.get("center", Vector2i(-1, -1)) as Vector2i
		handled_cells[c_pos] = true

	var dash_start_offset: float = takeoff_dur + swoop_dur + turn_dur

	# 1) Precompute trajectory geometry for every bumblebee flight
	for spec in flight_specs:
		var center: Vector2i = spec.get("center", Vector2i(-1, -1)) as Vector2i
		var lane: int = int(spec.get("lane", 0))
		var vertical: bool = bool(spec.get("vertical", false))

		var edge_start: Vector2 = Vector2.ZERO
		var edge_end: Vector2 = Vector2.ZERO
		var swoop_angle: float = 0.0
		var dash_angle: float = 0.0
		var lane_cells: Array[Vector2i] = []
		var initial_angle: float = -PI * 0.5 if vertical else 0.0

		if not vertical:
			var row_y: float = _cell_pixel_center(Vector2i(0, lane)).y
			var left_edge_x: float = grid_origin.x - cell_size * 0.45
			var right_edge_x: float = grid_origin.x + float(model.cols) * cell_size + cell_size * 0.45
			var go_left_first: bool = center.x <= (model.cols - 1 - center.x)
			if go_left_first:
				edge_start = Vector2(left_edge_x, row_y)
				edge_end = Vector2(grid_origin.x + float(model.cols) * cell_size + cell_size * 0.65, row_y)
				swoop_angle = PI
				dash_angle = 0.0
				for c_idx in range(model.cols):
					lane_cells.append(Vector2i(c_idx, lane))
			else:
				edge_start = Vector2(right_edge_x, row_y)
				edge_end = Vector2(grid_origin.x - cell_size * 0.65, row_y)
				swoop_angle = 0.0
				dash_angle = PI
				for c_idx in range(model.cols - 1, -1, -1):
					lane_cells.append(Vector2i(c_idx, lane))
		else:
			var col_x: float = _cell_pixel_center(Vector2i(lane, 0)).x
			var top_edge_y: float = grid_origin.y - cell_size * 0.45
			var bot_edge_y: float = grid_origin.y + float(model.rows) * cell_size + cell_size * 0.45
			var go_top_first: bool = center.y <= (model.rows - 1 - center.y)
			if go_top_first:
				edge_start = Vector2(col_x, top_edge_y)
				edge_end = Vector2(col_x, grid_origin.y + float(model.rows) * cell_size + cell_size * 0.65)
				swoop_angle = -PI * 0.5
				dash_angle = PI * 0.5
				for r_idx in range(model.rows):
					lane_cells.append(Vector2i(lane, r_idx))
			else:
				edge_start = Vector2(col_x, bot_edge_y)
				edge_end = Vector2(col_x, grid_origin.y - cell_size * 0.65)
				swoop_angle = PI * 0.5
				dash_angle = -PI * 0.5
				for r_idx in range(model.rows - 1, -1, -1):
					lane_cells.append(Vector2i(lane, r_idx))

		spec["edge_start"] = edge_start
		spec["edge_end"] = edge_end
		spec["swoop_angle"] = swoop_angle
		spec["dash_angle"] = dash_angle
		spec["initial_angle"] = initial_angle
		spec["lane_cells"] = lane_cells
		spec["dash_dur"] = dash_per_cell * float(lane_cells.size() + 1)
		spec["start_delay"] = 0.0

	# 2) Compute chain-reaction start_delay: a secondary bee only takes off when an earlier bee passes over its cell
	var center_delay: Dictionary = {}
	for spec_idx in range(flight_specs.size()):
		var spec: Dictionary = flight_specs[spec_idx]
		var center: Vector2i = spec.get("center", Vector2i(-1, -1)) as Vector2i
		if center_delay.has(center):
			spec["start_delay"] = float(center_delay[center])
			continue
		var best_hit: float = INF
		var center_px: Vector2 = _cell_pixel_center(center)
		for prev_idx in range(spec_idx):
			var prev: Dictionary = flight_specs[prev_idx]
			var prev_cells: Array = prev.get("lane_cells", [])
			if not prev_cells.has(center):
				continue
			var p_start: Vector2 = prev.get("edge_start", Vector2.ZERO) as Vector2
			var p_end: Vector2 = prev.get("edge_end", Vector2.ZERO) as Vector2
			var p_len: float = maxf(1.0, (p_end - p_start).length())
			var frac: float = clampf((center_px - p_start).length() / p_len, 0.0, 1.0)
			var eased_t: float = acos(clampf(1.0 - 2.0 * frac, -1.0, 1.0)) / PI
			var hit_t: float = float(prev.get("start_delay", 0.0)) + dash_start_offset + float(prev.get("dash_dur", 0.0)) * eased_t
			if hit_t < best_hit:
				best_hit = hit_t
		var delay_val: float = best_hit if best_hit < INF else 0.0
		spec["start_delay"] = delay_val
		center_delay[center] = delay_val

	var max_end_time: float = 0.0
	for spec in flight_specs:
		var center: Vector2i = spec.get("center", Vector2i(-1, -1)) as Vector2i
		var edge_start: Vector2 = spec.get("edge_start", Vector2.ZERO) as Vector2
		var edge_end: Vector2 = spec.get("edge_end", Vector2.ZERO) as Vector2
		var swoop_angle: float = float(spec.get("swoop_angle", 0.0))
		var dash_angle: float = float(spec.get("dash_angle", 0.0))
		var initial_angle: float = float(spec.get("initial_angle", 0.0))
		var lane_cells: Array = spec.get("lane_cells", [])
		var dash_dur: float = float(spec.get("dash_dur", 0.2))
		var start_delay: float = float(spec.get("start_delay", 0.0))

		var center_px: Vector2 = _cell_pixel_center(center)
		var bee := BumblebeeFlyer.new()
		bee.bee_size = cell_size
		bee.position = center_px
		bee.flight_angle = initial_angle
		bee.buzz_strength = 1.15
		bee.lift_height = 0.0
		bee.visible = (start_delay <= 0.001)
		_fx_layer.add_child(bee)
		_active_bees.append(bee)

		var btw: Tween = bee.create_tween()
		if start_delay <= 0.001:
			if not removed_boosters.has(center):
				removed_boosters[center] = true
				var booster_node: Control = _piece_nodes.get(center, null) as Control
				_piece_nodes.erase(center)
				if booster_node != null and is_instance_valid(booster_node):
					booster_node.queue_free()
				_pop_grass_at(center, Vector2.ZERO)
		else:
			btw.tween_interval(start_delay)
			btw.tween_callback(func() -> void:
				if not is_inside_tree():
					return
				if not removed_boosters.has(center):
					removed_boosters[center] = true
					var booster_node: Control = _piece_nodes.get(center, null) as Control
					_piece_nodes.erase(center)
					if booster_node != null and is_instance_valid(booster_node):
						_spawn_clear_sparks(center, booster_node)
						booster_node.queue_free()
					_pop_grass_at(center, Vector2.ZERO)
				if is_instance_valid(bee):
					bee.visible = true
			)

		if is_jungle:
			var liz_start_dur: float = 0.04
			var liz_turn_dur: float = 0.11
			var first_leg_dur: float = 0.06 if center_px.distance_to(edge_start) < cell_size * 0.6 else maxf(0.16, swoop_dur * 1.4)
			var liz_dash_dur: float = dash_dur * 1.45
			var exit_end: Vector2 = edge_end + (edge_end - edge_start).normalized() * (cell_size * 0.55)
			btw.tween_property(bee, "flight_angle", swoop_angle, liz_start_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			btw.tween_callback(func() -> void:
				if is_instance_valid(bee):
					bee.set_trail_emitting(true)
			)
			btw.tween_property(bee, "position", edge_start, first_leg_dur).set_trans(Tween.TRANS_LINEAR)
			btw.tween_property(bee, "flight_angle", dash_angle, liz_turn_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			btw.tween_property(bee, "position", exit_end, liz_dash_dur).set_trans(Tween.TRANS_LINEAR)
			btw.tween_callback(func() -> void:
				if is_instance_valid(bee):
					bee.set_trail_emitting(false)
			)
			btw.tween_property(bee, "modulate:a", 0.0, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			btw.tween_callback(func() -> void:
				if is_instance_valid(bee):
					bee.queue_free()
			)

			var leg1_vec: Vector2 = edge_start - center_px
			var leg1_len: float = leg1_vec.length()
			for i in range(lane_cells.size()):
				var pos: Vector2i = lane_cells[i] as Vector2i
				var has_grass_here: bool = _backdrop_layer != null and _backdrop_layer.pending_grass_cells.has(pos)
				var has_obs_here: bool = _pending_obstacle_changes.has(pos)
				if not cleared_set.has(pos) and not damaged_set.has(pos) and not has_grass_here and not has_obs_here:
					continue
				if handled_cells.has(pos):
					continue
				handled_cells[pos] = true
				var cpos: Vector2 = _cell_pixel_center(pos)
				var is_clear: bool = cleared_set.has(pos)
				var on_first_leg: bool = leg1_len > 1.0 and (cpos - center_px).dot(leg1_vec) > 0.0
				if on_first_leg:
					var frac1: float = clampf((cpos - center_px).length() / leg1_len, 0.0, 1.0)
					var trigger_time: float = start_delay + liz_start_dur + first_leg_dur * frac1
					var hit_dir: Vector2 = leg1_vec.normalized()
					var ptw: Tween = create_tween()
					ptw.tween_interval(trigger_time)
					ptw.tween_callback(_on_bee_hit_cell.bind(pos, is_clear, hit_dir))
				else:
					var full_len: float = maxf(1.0, (exit_end - edge_start).length())
					var frac2: float = clampf((cpos - edge_start).length() / full_len, 0.0, 1.0)
					var trigger_time: float = start_delay + liz_start_dur + first_leg_dur + liz_turn_dur + liz_dash_dur * frac2
					var hit_dir: Vector2 = (exit_end - edge_start).normalized()
					var ptw: Tween = create_tween()
					ptw.tween_interval(trigger_time)
					ptw.tween_callback(_on_bee_hit_cell.bind(pos, is_clear, hit_dir))
			max_end_time = maxf(max_end_time, start_delay + liz_start_dur + first_leg_dur + liz_turn_dur + liz_dash_dur + 0.18)
		else:
			btw.tween_property(bee, "lift_height", 1.0, takeoff_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			btw.parallel().tween_property(bee, "flight_angle", swoop_angle, takeoff_dur * 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			btw.tween_callback(func() -> void:
				if is_instance_valid(bee):
					bee.set_trail_emitting(true)
			)
			btw.tween_property(bee, "position", edge_start, swoop_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			btw.tween_property(bee, "flight_angle", dash_angle, turn_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			btw.parallel().tween_property(bee, "buzz_strength", 0.30, turn_dur)
			btw.tween_property(bee, "position", edge_end, dash_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			btw.tween_callback(func() -> void:
				if is_instance_valid(bee):
					bee.set_trail_emitting(false)
			)
			btw.tween_property(bee, "modulate:a", 0.0, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			btw.tween_callback(func() -> void:
				if is_instance_valid(bee):
					bee.queue_free()
			)

			var dash_start_time: float = start_delay + dash_start_offset
			var sweep_dir: Vector2 = (edge_end - edge_start).normalized()
			for i in range(lane_cells.size()):
				var pos: Vector2i = lane_cells[i] as Vector2i
				var has_grass_here: bool = _backdrop_layer != null and _backdrop_layer.pending_grass_cells.has(pos)
				var has_obs_here: bool = _pending_obstacle_changes.has(pos)
				if not cleared_set.has(pos) and not damaged_set.has(pos) and not has_grass_here and not has_obs_here:
					continue
				if handled_cells.has(pos):
					continue
				handled_cells[pos] = true
				var cpos: Vector2 = _cell_pixel_center(pos)
				var total_len: float = maxf(1.0, (edge_end - edge_start).length())
				var frac: float = clampf((cpos - edge_start).length() / total_len, 0.0, 1.0)
				var eased_t: float = acos(clampf(1.0 - 2.0 * frac, -1.0, 1.0)) / PI
				var trigger_time: float = dash_start_time + dash_dur * eased_t
				var is_clear: bool = cleared_set.has(pos)
				var ptw: Tween = create_tween()
				ptw.tween_interval(trigger_time)
				ptw.tween_callback(_on_bee_hit_cell.bind(pos, is_clear, sweep_dir))

			max_end_time = maxf(max_end_time, dash_start_time + dash_dur + 0.18)

	for key in cleared_set.keys():
		var pos: Vector2i = key as Vector2i
		if not handled_cells.has(pos):
			_pop_grass_at(pos, Vector2.ZERO)
			_pop_cleared_piece_at(pos)

	var wait_tw: Tween = create_tween()
	wait_tw.tween_interval(maxf(0.18, max_end_time + 0.04))
	await wait_tw.finished
	_clear_active_bees()


func _animate_cleared(cleared: Array) -> void:
	var animated := false
	var dying_nodes: Array[Control] = []

	for opos in _pending_obstacle_changes.keys().duplicate():
		if _react_obstacle_at(opos as Vector2i, Vector2.ZERO):
			animated = true

	for entry in cleared:
		if not (entry is Vector2i):
			continue
		var pos: Vector2i = entry
		_pop_grass_at(pos, Vector2.ZERO)
		var node: Control = _piece_nodes.get(pos)
		if node != null and is_instance_valid(node):
			if node is BoardPieceVisual:
				var bpv: BoardPieceVisual = node as BoardPieceVisual
				var g_center: Vector2 = node.get_global_rect().get_center()
				if bpv.entity_type == "gem" and bpv.gem_color >= 0:
					goal_piece_cleared.emit("gem", bpv.gem_color, g_center)
				elif bpv.entity_type == "obstacle" and bpv.obstacle_type != "none":
					goal_piece_cleared.emit(bpv.obstacle_type, -1, g_center)
			node.pivot_offset = node.size * 0.5
			_spawn_clear_sparks(pos, node)
			var sub: Tween = node.create_tween()
			sub.tween_property(
				node, "scale", Vector2(1.18, 1.18), 0.05
			).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			sub.parallel().tween_property(
				node, "modulate", Color(1.6, 1.6, 1.6, 1.0), 0.05
			).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			sub.chain().tween_property(
				node, "scale", Vector2.ZERO, 0.11
			).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			sub.parallel().tween_property(node, "modulate:a", 0.0, 0.11)
			dying_nodes.append(node)
			_piece_nodes.erase(pos)
			animated = true
		else:
			_piece_nodes.erase(pos)

	var wait_time: float = 0.17 if animated else 0.10
	var wait_tw: Tween = create_tween()
	wait_tw.tween_interval(wait_time)
	await wait_tw.finished

	for node in dying_nodes:
		if is_instance_valid(node):
			node.queue_free()


func _animate_falls(moved: Array, spawned: Array) -> void:
	var animated := false
	var max_total: float = 0.0
	var source_nodes: Dictionary = _piece_nodes.duplicate()
	var next_nodes: Dictionary = _piece_nodes.duplicate()
	var moves: Array[Dictionary] = []
	var moving_nodes: Array[Control] = []

	for entry in moved:
		if not (entry is Dictionary):
			continue
		if not entry.has("from") or not entry.has("to"):
			continue
		var from_pos: Vector2i = entry["from"]
		var to_pos: Vector2i = entry["to"]
		if from_pos == to_pos:
			continue
		if not source_nodes.has(from_pos):
			continue
		var node: Control = source_nodes[from_pos]
		if node == null or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		if moving_nodes.has(node):
			continue
		moves.append({"node": node, "from": from_pos, "to": to_pos})
		moving_nodes.append(node)

	for move_entry in moves:
		var from_pos: Vector2i = move_entry["from"]
		var node: Control = move_entry["node"]
		var current_at_from: Control = next_nodes.get(from_pos)
		if current_at_from == node:
			next_nodes.erase(from_pos)

	for move_entry in moves:
		var from_pos: Vector2i = move_entry["from"]
		var to_pos: Vector2i = move_entry["to"]
		var node: Control = move_entry["node"]
		var existing: Control = next_nodes.get(to_pos)
		if existing != null and existing != node and is_instance_valid(existing) and not existing.is_queued_for_deletion():
			if not moving_nodes.has(existing):
				existing.queue_free()
		next_nodes[to_pos] = node
		node.pivot_offset = node.size * 0.5
		var col_delay: float = float(to_pos.x) * 0.014
		var row_dist: int = maxi(1, absi(to_pos.y - from_pos.y))
		var fall_dur: float = minf(0.24, 0.12 + 0.02 * float(row_dist))
		var sub: Tween = node.create_tween()
		if col_delay > 0.0:
			sub.tween_interval(col_delay)
		sub.tween_property(
			node, "position", _cell_position(to_pos), fall_dur
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		sub.parallel().tween_property(
			node, "scale", Vector2(0.92, 1.09), fall_dur * 0.65
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		sub.tween_property(
			node, "scale", Vector2(1.13, 0.87), 0.05
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		sub.tween_property(
			node, "scale", Vector2.ONE, 0.14
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		max_total = maxf(max_total, col_delay + fall_dur + 0.19)
		animated = true

	for entry in spawned:
		if not (entry is Dictionary):
			continue
		if not entry.has("pos"):
			continue
		var pos: Vector2i = entry["pos"]
		var from_row := int(entry.get("from_row", -1))
		var cell: CellData = null
		if model != null:
			cell = model.get_cell(pos)
		if cell == null:
			continue

		var node := BoardPieceVisual.new()
		_sync_piece_node(node, cell)
		_pieces_layer.add_child(node)
		_place_piece(node, pos)
		node.position = Vector2(
			_cell_position(pos).x, grid_origin.y + float(from_row) * cell_size
		)
		node.pivot_offset = node.size * 0.5
		var col_delay: float = float(pos.x) * 0.014
		var row_dist: int = maxi(1, absi(pos.y - from_row))
		var fall_dur: float = minf(0.24, 0.12 + 0.02 * float(row_dist))
		var sub: Tween = node.create_tween()
		if col_delay > 0.0:
			sub.tween_interval(col_delay)
		sub.tween_property(
			node, "position", _cell_position(pos), fall_dur
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		sub.parallel().tween_property(
			node, "scale", Vector2(0.92, 1.09), fall_dur * 0.65
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		sub.tween_property(
			node, "scale", Vector2(1.13, 0.87), 0.05
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		sub.tween_property(
			node, "scale", Vector2.ONE, 0.14
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		max_total = maxf(max_total, col_delay + fall_dur + 0.19)
		var existing_spawn: Control = next_nodes.get(pos)
		if existing_spawn != null and existing_spawn != node and is_instance_valid(existing_spawn) and not existing_spawn.is_queued_for_deletion():
			if not moving_nodes.has(existing_spawn):
				existing_spawn.queue_free()
		next_nodes[pos] = node
		animated = true

	_piece_nodes = next_nodes

	if animated:
		var master_tw: Tween = create_tween()
		master_tw.tween_interval(max_total)
		await master_tw.finished
	else:
		var idle_tw: Tween = create_tween()
		idle_tw.tween_interval(0.12)
		await idle_tw.finished


# ---------------------------------------------------------------------------
# Подсказки
# ---------------------------------------------------------------------------

func _restart_hint_timer() -> void:
	_hide_hint()
	if _hint_timer == null:
		return
	_hint_timer.start()


func _stop_hint() -> void:
	if _hint_timer != null:
		_hint_timer.stop()
	_hide_hint()


func _hide_hint() -> void:
	_hint_cells.clear()
	_hint_pulse_time = 0.0
	if _overlay_layer != null:
		_overlay_layer.queue_redraw()


func _on_hint_timeout() -> void:
	if (
		model == null
		or model.state != BoardModel.State.IDLE
		or _is_animating
		or not active_tool.is_empty()
		or not SettingsManager.hints_enabled
	):
		return
	var move := model.get_hint_move()
	if move.size() != 2:
		return
	var first: Vector2i = move[0]
	var second: Vector2i = move[1]
	_hint_cells.clear()
	_hint_cells.append(first)
	if second != first:
		_hint_cells.append(second)
	_hint_pulse_time = 0.0
	if _overlay_layer != null:
		_overlay_layer.queue_redraw()


func _process(delta: float) -> void:
	if _hint_cells.is_empty():
		return
	if not SettingsManager.hints_enabled:
		_hide_hint()
		return
	_hint_pulse_time += delta
	if _overlay_layer != null:
		_overlay_layer.queue_redraw()
