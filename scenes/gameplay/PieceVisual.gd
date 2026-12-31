class_name PieceVisual
extends Control
## Отрисовка одной фишки, бонуса или препятствия: текстуры с процедурным фолбэком.

const OUTLINE_ALPHA := 0.42
const HIGHLIGHT := Color(1.0, 1.0, 1.0, 0.35)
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

var entity_type: String = "gem"
var gem_color: int = 0
var booster_type: String = "none"
var obstacle_type: String = "none"
var obstacle_hp: int = 0
var obstacle_max_hp: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func configure_from_cell(cell: CellData) -> void:
	entity_type = cell.entity_type
	gem_color = cell.gem_color
	booster_type = cell.booster_type
	obstacle_type = cell.obstacle_type
	obstacle_hp = cell.obstacle_hp
	obstacle_max_hp = cell.obstacle_max_hp
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.36
	if r <= 0.0:
		return
	match entity_type:
		"gem":
			_draw_gem(c, r)
		"booster":
			_draw_booster(c, r)
		"obstacle":
			_draw_obstacle(c, r)


# --- Фишки -------------------------------------------------------------------

func _draw_gem(c: Vector2, r: float) -> void:
	var cs := minf(size.x, size.y)
	var tex := UiTheme.load_tex(str(GEM_TEXTURE_PATHS.get(gem_color, "")))
	if tex != null:
		var draw_s := cs * 0.88
		draw_texture_rect(tex, Rect2(c - Vector2(draw_s, draw_s) * 0.5, Vector2(draw_s, draw_s)), false)
		return
	match gem_color:
		0:
			_draw_filled_shape(_circle_points(c, r, 40), Color(0.88, 0.24, 0.20))
			_add_highlight(c, r)
		1:
			_draw_filled_shape(_drop_points(c, r), Color(0.22, 0.48, 0.88))
			_add_highlight(c, r)
		2:
			_draw_filled_shape(_regular_polygon(c, r, 6, -PI * 0.5), Color(0.95, 0.76, 0.18))
			_add_highlight(c, r)
		3:
			var triangle := PackedVector2Array([
				c + Vector2(0.0, -r * 1.02),
				c + Vector2(r * 0.92, r * 0.72),
				c + Vector2(-r * 0.92, r * 0.72),
			])
			_draw_filled_shape(triangle, Color(0.30, 0.72, 0.22))
			_add_highlight(c, r * 0.92)
		4:
			var rhombus := PackedVector2Array([
				c + Vector2(0.0, -r * 1.02),
				c + Vector2(r * 0.82, 0.0),
				c + Vector2(0.0, r * 1.02),
				c + Vector2(-r * 0.82, 0.0),
			])
			_draw_filled_shape(rhombus, Color(0.64, 0.28, 0.78))
			_add_highlight(c, r)
		5:
			_draw_filled_shape(_rounded_square_points(c, r * 0.92), Color(0.95, 0.48, 0.14))
			_add_highlight(c, r * 0.92)
		_:
			_draw_filled_shape(_circle_points(c, r, 32), Color(0.88, 0.24, 0.20))
			_add_highlight(c, r)


func _circle_points(c: Vector2, r: float, points: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(points):
		var angle := TAU * float(i) / float(points)
		pts.append(c + Vector2(cos(angle), sin(angle)) * r)
	return pts


func _regular_polygon(c: Vector2, r: float, points: int, rotation: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(points):
		var angle := rotation + TAU * float(i) / float(points)
		pts.append(c + Vector2(cos(angle), sin(angle)) * r)
	return pts


func _drop_points(c: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([
		c + Vector2(0.0, -r * 1.08),
		c + Vector2(r * 0.50, -r * 0.42),
		c + Vector2(r * 0.74, r * 0.16),
		c + Vector2(r * 0.48, r * 0.72),
		c + Vector2(0.0, r * 0.94),
		c + Vector2(-r * 0.48, r * 0.72),
		c + Vector2(-r * 0.74, r * 0.16),
		c + Vector2(-r * 0.50, -r * 0.42),
	])


func _rounded_square_points(c: Vector2, half: float) -> PackedVector2Array:
	var cut := half * 0.34
	return PackedVector2Array([
		c + Vector2(-half + cut, -half),
		c + Vector2(half - cut, -half),
		c + Vector2(half, -half + cut),
		c + Vector2(half, half - cut),
		c + Vector2(half - cut, half),
		c + Vector2(-half + cut, half),
		c + Vector2(-half, half - cut),
		c + Vector2(-half, -half + cut),
	])


func _draw_filled_shape(points: PackedVector2Array, fill: Color) -> void:
	draw_colored_polygon(points, fill)
	var closed := points.duplicate()
	if not closed.is_empty():
		closed.append(points[0])
	draw_polyline(closed, fill.darkened(OUTLINE_ALPHA), 3.0, true)


func _add_highlight(c: Vector2, r: float) -> void:
	draw_circle(c + Vector2(-r * 0.28, -r * 0.34), r * 0.17, HIGHLIGHT)
	draw_circle(c + Vector2(-r * 0.40, -r * 0.20), r * 0.07, Color(1.0, 1.0, 1.0, 0.25))


# --- Бонусы ------------------------------------------------------------------

func _draw_booster(c: Vector2, r: float) -> void:
	var cs := minf(size.x, size.y)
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
		draw_texture_rect(tex, Rect2(c - Vector2(draw_s, draw_s) * 0.5, Vector2(draw_s, draw_s)), false)
		return
	match booster_type:
		"rocket_h":
			_draw_rocket(c, r, true)
		"rocket_v":
			_draw_rocket(c, r, false)
		"bomb":
			_draw_bomb(c, r)
		"multiball":
			_draw_multiball(c, r)
		_:
			draw_circle(c, r * 0.7, Color(0.85, 0.85, 0.88))
			draw_arc(c, r * 0.7, 0.0, TAU, 32, Color(0.45, 0.45, 0.50), 3.0, true)


func _draw_rocket(c: Vector2, r: float, horizontal: bool) -> void:
	var dir := Vector2.RIGHT if horizontal else Vector2.DOWN
	var side := Vector2.DOWN if horizontal else Vector2.RIGHT
	var half_len := r * 0.60
	var half_w := r * 0.36
	var nose_len := r * 0.44
	var nose_half := r * 0.34
	var gold := Color(0.92, 0.72, 0.28)
	var red := Color(0.82, 0.22, 0.18)

	var body := PackedVector2Array([
		c - dir * half_len + side * half_w,
		c + dir * half_len + side * half_w,
		c + dir * half_len - side * half_w,
		c - dir * half_len - side * half_w,
	])
	draw_colored_polygon(body, gold)
	var body_outline := body.duplicate()
	body_outline.append(body[0])
	draw_polyline(body_outline, gold.darkened(OUTLINE_ALPHA), 3.0, true)

	for sign_dir in [-1.0, 1.0]:
		var base_center := c + dir * half_len * float(sign_dir)
		var tip := base_center + dir * nose_len * float(sign_dir)
		var nose := PackedVector2Array([
			base_center + side * nose_half,
			tip,
			base_center - side * nose_half,
		])
		draw_colored_polygon(nose, red)
		var nose_outline := nose.duplicate()
		nose_outline.append(nose[0])
		draw_polyline(nose_outline, red.darkened(0.38), 2.5, true)

	draw_line(
		c - dir * half_len * 0.62 + side * half_w * 0.50,
		c + dir * half_len * 0.62 + side * half_w * 0.50,
		gold.lightened(0.34),
		2.0,
		true
	)
	draw_circle(c, r * 0.17, Color(0.42, 0.72, 0.92))
	draw_arc(c, r * 0.17, 0.0, TAU, 24, Color(0.20, 0.42, 0.62), 2.0, true)
	_add_highlight(c, r * 0.92)


func _draw_bomb(c: Vector2, r: float) -> void:
	var body := Color(0.22, 0.22, 0.25)
	draw_circle(c + Vector2(r * 0.06, r * 0.12), r * 0.82, Color(0.10, 0.10, 0.12, 0.35))
	draw_circle(c, r * 0.80, body)
	draw_arc(c, r * 0.80, 0.0, TAU, 48, Color(0.86, 0.58, 0.24), 4.0, true)
	draw_arc(
		c,
		r * 0.68,
		PI * 0.72,
		PI * 1.38,
		20,
		Color(1.0, 0.82, 0.48, 0.45),
		2.5,
		true
	)

	var fuse_start := c + Vector2(r * 0.22, -r * 0.58)
	var fuse_end := c + Vector2(r * 0.46, -r * 0.96)
	draw_line(fuse_start, fuse_end, Color(0.55, 0.38, 0.18), 3.0, true)
	draw_circle(fuse_end, r * 0.18, Color(0.98, 0.52, 0.12, 0.55))
	draw_circle(fuse_end, r * 0.10, Color(1.0, 0.88, 0.32))
	draw_line(
		fuse_end + Vector2(-r * 0.16, 0.0),
		fuse_end + Vector2(r * 0.16, 0.0),
		Color(1.0, 0.92, 0.48),
		2.0,
		true
	)
	draw_line(
		fuse_end + Vector2(0.0, -r * 0.16),
		fuse_end + Vector2(0.0, r * 0.16),
		Color(1.0, 0.92, 0.48),
		2.0,
		true
	)
	_add_highlight(c, r * 0.86)


func _draw_multiball(c: Vector2, r: float) -> void:
	var honey := Color(0.98, 0.80, 0.20)
	var stripe := Color(0.34, 0.22, 0.08)
	var radius := r * 0.84
	draw_circle(c, radius, honey)
	for offset in [-0.38, 0.02, 0.42]:
		var y := radius * float(offset)
		var half := sqrt(maxf(0.0, radius * radius - y * y))
		draw_line(
			c + Vector2(-half, y),
			c + Vector2(half, y),
			stripe,
			radius * 0.16,
			true
		)
	draw_arc(c, radius, 0.0, TAU, 48, Color(1.0, 0.94, 0.64, 0.90), 3.0, true)
	draw_arc(
		c,
		radius + 2.0,
		PI * 1.05,
		PI * 1.70,
		16,
		Color(1.0, 0.98, 0.78, 0.55),
		2.0,
		true
	)
	_add_highlight(c, r * 0.90)


# --- Препятствия -------------------------------------------------------------

func _draw_obstacle(c: Vector2, r: float) -> void:
	var cs := minf(size.x, size.y)
	var tex := UiTheme.load_tex(_obstacle_texture_path())
	if tex != null:
		var draw_s := cs * (0.96 if obstacle_type == "weed" else 0.94)
		draw_texture_rect(tex, Rect2(c - Vector2(draw_s, draw_s) * 0.5, Vector2(draw_s, draw_s)), false)
		return
	match obstacle_type:
		"crate":
			_draw_crate(c, r)
		"weed":
			_draw_weed(c, r)
		_:
			draw_rect(Rect2(c - Vector2(r * 0.7, r * 0.7), Vector2(r * 1.4, r * 1.4)), Color(0.55, 0.45, 0.32))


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


func _draw_crate(c: Vector2, r: float) -> void:
	var half := r * 0.82
	var wood := Color(0.66, 0.43, 0.22)
	var rect := Rect2(c - Vector2(half, half), Vector2(half * 2.0, half * 2.0))
	draw_rect(rect, wood)
	draw_rect(rect.grow(-4.0), wood.darkened(0.16), false, 2.0)
	draw_line(
		Vector2(rect.position.x + 4.0, c.y),
		Vector2(rect.end.x - 4.0, c.y),
		wood.darkened(0.28),
		4.0,
		true
	)
	draw_line(
		Vector2(c.x, rect.position.y + 4.0),
		Vector2(c.x, rect.end.y - 4.0),
		wood.lightened(0.12),
		3.0,
		true
	)
	draw_rect(rect, wood.darkened(OUTLINE_ALPHA), false, 3.0)

	for i in range(4):
		var yy := rect.position.y + rect.size.y * (0.22 + 0.19 * float(i))
		draw_line(
			Vector2(rect.position.x + 6.0, yy),
			Vector2(rect.end.x - 6.0, yy),
			wood.darkened(0.22 + 0.05 * float(i)),
			1.5,
			true
		)

	if obstacle_hp >= 2:
		var rope := Color(0.90, 0.80, 0.56)
		draw_line(rect.position + Vector2(6.0, 6.0), rect.end - Vector2(6.0, 6.0), rope, 5.0, true)
		draw_line(
			Vector2(rect.end.x - 6.0, rect.position.y + 6.0),
			Vector2(rect.position.x + 6.0, rect.end.y - 6.0),
			rope,
			5.0,
			true
		)
		draw_line(rect.position + Vector2(6.0, 6.0), rect.end - Vector2(6.0, 6.0), rope.darkened(0.25), 2.0, true)
		draw_line(
			Vector2(rect.end.x - 6.0, rect.position.y + 6.0),
			Vector2(rect.position.x + 6.0, rect.end.y - 6.0),
			rope.darkened(0.25),
			2.0,
			true
		)
	_add_highlight(c, r * 0.9)


func _draw_weed(c: Vector2, r: float) -> void:
	var dark := Color(0.18, 0.48, 0.16)
	var light := Color(0.32, 0.68, 0.22)
	var thorn := Color(0.12, 0.32, 0.10)

	draw_circle(c + Vector2(-r * 0.34, r * 0.30), r * 0.46, dark)
	draw_circle(c + Vector2(r * 0.32, r * 0.32), r * 0.44, dark)
	draw_circle(c + Vector2(0.0, r * 0.42), r * 0.50, dark)
	draw_circle(c + Vector2(0.0, -r * 0.10), r * 0.56, light)
	draw_circle(c + Vector2(-r * 0.42, -r * 0.02), r * 0.38, light)
	draw_circle(c + Vector2(r * 0.40, -r * 0.04), r * 0.36, dark.lightened(0.08))

	draw_arc(c, r * 0.82, PI * 0.12, PI * 0.88, 20, Color(0.10, 0.28, 0.09, 0.55), 3.0, true)

	for angle in [-2.45, -1.95, -1.30, -0.55, 0.10, 0.75, 1.40, 2.05, 2.55]:
		var start := c + Vector2(cos(angle), sin(angle)) * r * 0.52
		var tip := c + Vector2(cos(angle), sin(angle)) * r * 1.05
		var side := Vector2(-sin(angle), cos(angle)) * r * 0.10
		draw_colored_polygon(PackedVector2Array([
			start + side,
			tip,
			start - side,
		]), thorn)

	draw_circle(c + Vector2(-r * 0.20, -r * 0.34), r * 0.10, Color(0.58, 0.82, 0.38, 0.75))
