class_name MeadowSlot
extends Node2D

const SIGN_SUPERSAMPLE: float = 3.0

var slot_id: String = ""
var slot_title: String = ""
var sign_label: String = ""
var category: String = "building"
var is_rare: bool = false
var base_scale: float = 1.0
var styles: Array = []
var is_unlocked: bool = false
var selected_style: int = -1
var owned_styles: Array = []
var unlock_stars: int = 0
var platform_unlocked: bool = true
var _sign_style_open: StyleBoxFlat = null
var _sign_style_locked: StyleBoxFlat = null
var _highlighted: bool = false
var _sprite: Sprite2D = null
var _sign_root: Node2D = null
var _sign_panel: PanelContainer = null
var _sign_text: Label = null
var _anim_tween: Tween = null
var _highlight_tween: Tween = null
var _pulse_time: float = 0.0


func setup(slot_cfg: Dictionary) -> void:
	slot_id = str(slot_cfg.get("id", ""))
	slot_title = str(slot_cfg.get("title", ""))
	sign_label = str(slot_cfg.get("sign_label", slot_title))
	category = str(slot_cfg.get("category", "building"))
	is_rare = bool(slot_cfg.get("is_rare", false))
	base_scale = float(slot_cfg.get("scale", 1.0))
	unlock_stars = int(slot_cfg.get("unlock_stars", 0))
	var raw_styles: Variant = slot_cfg.get("styles", [])
	if raw_styles is Array:
		styles = raw_styles
	else:
		styles = []
	name = "Slot_%s" % slot_id
	if slot_cfg.has("pos") and slot_cfg["pos"] is Array and (slot_cfg["pos"] as Array).size() >= 2:
		var pos_arr: Array = slot_cfg["pos"]
		position = Vector2(float(pos_arr[0]), float(pos_arr[1]))
	_build_visuals()


func _build_visuals() -> void:
	_sprite = Sprite2D.new()
	_sprite.name = "BuildingSprite"
	_sprite.centered = true
	_sprite.visible = false
	_sprite.scale = Vector2(base_scale, base_scale)
	add_child(_sprite)

	_sign_root = Node2D.new()
	_sign_root.name = "EmptySign"
	add_child(_sign_root)

	var post := Polygon2D.new()
	post.name = "Post"
	post.color = Color(0.45, 0.28, 0.14, 1.0)
	post.polygon = PackedVector2Array([
		Vector2(-5.0, 8.0),
		Vector2(5.0, 8.0),
		Vector2(5.0, 34.0),
		Vector2(-5.0, 34.0),
	])
	_sign_root.add_child(post)

	_sign_panel = PanelContainer.new()
	_sign_panel.name = "SignPanel"
	_sign_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sign_panel.scale = Vector2(1.0 / SIGN_SUPERSAMPLE, 1.0 / SIGN_SUPERSAMPLE)
	_sign_panel.custom_minimum_size = Vector2(390.0, 120.0)
	_sign_panel.position = Vector2(-65.0, -34.0)

	var panel_style := StyleBoxFlat.new()
	if is_rare:
		panel_style.bg_color = Color(0.45, 0.32, 0.56, 0.96)
		panel_style.border_color = UiTheme.COL_GOLD
	else:
		panel_style.bg_color = Color(0.56, 0.36, 0.18, 0.96)
		panel_style.border_color = Color(0.32, 0.19, 0.09, 1.0)
	panel_style.set_corner_radius_all(30)
	panel_style.set_border_width_all(9)
	panel_style.content_margin_left = 36.0
	panel_style.content_margin_right = 36.0
	panel_style.content_margin_top = 18.0
	panel_style.content_margin_bottom = 18.0
	panel_style.shadow_size = 12
	_sign_style_open = panel_style
	_sign_style_locked = _sign_style_open.duplicate() as StyleBoxFlat
	_sign_style_locked.bg_color = Color(0.34, 0.28, 0.23, 0.94)
	_sign_style_locked.border_color = Color(0.20, 0.16, 0.12, 1.0)
	_sign_panel.add_theme_stylebox_override("panel", panel_style)
	_sign_root.add_child(_sign_panel)

	_sign_text = Label.new()
	_sign_text.name = "SignText"
	_sign_text.text = ("★ " if is_rare else "+ ") + sign_label
	_sign_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sign_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var font: Font = UiTheme.get_button_font()
	if font != null:
		_sign_text.add_theme_font_override("font", font)
	_sign_text.add_theme_font_size_override("font_size", 54)
	_sign_text.add_theme_color_override("font_color", UiTheme.COL_TEXT_CREAM)
	_sign_text.add_theme_color_override("font_outline_color", Color(0.18, 0.10, 0.04, 0.9))
	_sign_text.add_theme_constant_override("outline_size", 9)
	_sign_panel.add_child(_sign_text)

	_center_sign_panel()


func _ready() -> void:
	_center_sign_panel()


func _center_sign_panel() -> void:
	if _sign_panel == null:
		return
	var scaled_w: float = _sign_panel.size.x * _sign_panel.scale.x
	var scaled_h: float = _sign_panel.size.y * _sign_panel.scale.y
	_sign_panel.position = Vector2(-scaled_w * 0.5, -scaled_h + 10.0)


func set_platform_unlocked(unlocked: bool) -> void:
	platform_unlocked = unlocked
	if _sign_panel == null or _sign_text == null:
		return
	if platform_unlocked:
		_sign_panel.add_theme_stylebox_override("panel", _sign_style_open)
		_sign_text.text = ("★ " if is_rare else "+ ") + sign_label
	else:
		_sign_panel.add_theme_stylebox_override("panel", _sign_style_locked)
		if is_rare and unlock_stars <= 0:
			_sign_text.text = "🔒 Редкий трофей"
		else:
			_sign_text.text = "🔒 %d ★" % unlock_stars
	_center_sign_panel()


func apply_state(slot_state: Dictionary, animate: bool = false) -> void:
	var new_unlocked: bool = bool(slot_state.get("unlocked", false))
	var new_style: int = int(slot_state.get("selected_style", -1))
	var new_owned: Variant = slot_state.get("owned_styles", [])
	var changed_visual: bool = (new_unlocked != is_unlocked) or (new_style != selected_style)
	is_unlocked = new_unlocked
	selected_style = new_style
	if new_owned is Array:
		owned_styles = (new_owned as Array).duplicate()
	else:
		owned_styles = []

	if is_unlocked and selected_style >= 0 and selected_style < styles.size():
		_sign_root.visible = false
		_sprite.visible = true
		var style_dict: Dictionary = styles[selected_style]
		var tex_path: String = str(style_dict.get("sprite", ""))
		_sprite.texture = UiTheme.load_tex(tex_path)
		_sprite.scale = Vector2(base_scale, base_scale)
		if animate and changed_visual:
			_play_pop_animation()
	else:
		_sprite.visible = false
		_sign_root.visible = true


func _play_pop_animation() -> void:
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	_sprite.scale = Vector2(base_scale * 0.72, base_scale * 0.72)
	_anim_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_property(_sprite, "scale", Vector2(base_scale, base_scale), 0.34)


func set_highlighted(active: bool) -> void:
	_highlighted = active
	if _highlight_tween != null and _highlight_tween.is_valid():
		_highlight_tween.kill()
	if active:
		_highlight_tween = create_tween().set_loops()
		_highlight_tween.tween_property(self, "modulate", Color(1.16, 1.13, 1.02, 1.0), 0.45).set_trans(Tween.TRANS_SINE)
		_highlight_tween.tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.45).set_trans(Tween.TRANS_SINE)
	else:
		modulate = Color(1.0, 1.0, 1.0, 1.0)


func _process(delta: float) -> void:
	if _sign_root != null and _sign_root.visible:
		_pulse_time += delta
		_sign_root.position.y = sin(_pulse_time * 2.4 + position.x * 0.01) * 3.0
		if _sign_panel != null and _sign_panel.size.x > 0.0:
			_center_sign_panel()


func contains_world_point(world_pos: Vector2) -> bool:
	var local_pos: Vector2 = to_local(world_pos)
	if is_unlocked and _sprite != null and _sprite.visible and _sprite.texture != null:
		var sz: Vector2 = _sprite.texture.get_size() * base_scale * 0.86
		var rect := Rect2(-sz * 0.5, sz)
		return rect.has_point(local_pos)
	else:
		var sign_rect := Rect2(-82.0, -56.0, 164.0, 108.0)
		return sign_rect.has_point(local_pos)


func get_tap_distance(world_pos: Vector2) -> float:
	return position.distance_to(world_pos)
