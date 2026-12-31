class_name UiTheme
extends RefCounted

const COL_WOOD_BG := Color(0.68, 0.44, 0.22, 1.0)
const COL_WOOD_DARK := Color(0.49, 0.30, 0.14, 1.0)
const COL_WOOD_BORDER := Color(0.35, 0.20, 0.09, 1.0)
const COL_PARCHMENT := Color(0.97, 0.92, 0.81, 1.0)
const COL_PARCHMENT_HOVER := Color(1.0, 0.96, 0.88, 1.0)
const COL_PARCHMENT_PRESSED := Color(0.91, 0.84, 0.70, 1.0)
const COL_GREEN_BTN := Color(0.22, 0.56, 0.16, 1.0)
const COL_GREEN_BTN_HOVER := Color(0.28, 0.65, 0.20, 1.0)
const COL_GREEN_BTN_PRESSED := Color(0.16, 0.44, 0.12, 1.0)
const COL_TEXT_DARK := Color(0.24, 0.15, 0.08, 1.0)
const COL_TEXT_CREAM := Color(0.99, 0.96, 0.88, 1.0)
const COL_GOLD := Color(0.96, 0.76, 0.20, 1.0)
const COL_OVERLAY := Color(0.08, 0.06, 0.04, 0.65)

const PATH_PANEL_PARCHMENT := "res://assets/ui/kit/panel_parchment.webp"
const PATH_PANEL_MODAL_WOOD := "res://assets/ui/kit/panel_modal_wood.webp"
const PATH_BTN_GREEN := "res://assets/ui/kit/btn_green.webp"
const PATH_BTN_GREEN_WIDE := "res://assets/ui/kit/btn_green_wide.webp"
const PATH_BTN_CREAM := "res://assets/ui/kit/btn_cream.webp"
const PATH_BTN_SHORT := "res://assets/ui/kit/btn_wood_short.webp"
const PATH_PANEL_MODAL_JUNGLE := "res://assets/reward_track/jungle/modal_panel.webp"
const PATH_MODAL_RIBBON_JUNGLE := "res://assets/ui/jungle/modal_ribbon.webp"
const PATH_BTN_JUNGLE_PRIMARY := "res://assets/ui/jungle/btn_stone.webp"
const PATH_BTN_JUNGLE_SECONDARY := "res://assets/ui/jungle/btn_stone.webp"
const PATH_BTN_CIRCLE := "res://assets/ui/kit/btn_circle.webp"
const PATH_BTN_BACK := "res://assets/biome_select/btn_back_floral.webp"
const PATH_TOGGLE_TRACK_ON := "res://assets/ui/kit/toggle_track_on.webp"
const PATH_TOGGLE_TRACK_OFF := "res://assets/ui/kit/toggle_track_off.webp"
const PATH_TOGGLE_KNOB_ON := "res://assets/ui/kit/toggle_knob_on.webp"
const PATH_TOGGLE_KNOB_OFF := "res://assets/ui/kit/toggle_knob_off.webp"
const PATH_FONT_UI := "res://assets/fonts/Nunito-Variable.ttf"

const ICON_PATHS := {
	"star_full": "res://assets/ui/kit/icon_star_full.webp",
	"star_empty": "res://assets/ui/kit/icon_star_empty.webp",
	"lock": "res://assets/ui/kit/icon_lock.webp",
	"silver": "res://assets/ui/kit/icon_silver.webp",
	"hammer": "res://assets/ui/kit/icon_hammer.webp",
	"glove": "res://assets/ui/kit/icon_glove.webp",
	"meadow": "res://assets/ui/kit/icon_meadow.webp",
	"super_cross": "res://assets/ui/kit/icon_super_cross.webp",
	"super_bomb_5x5": "res://assets/ui/kit/icon_super_bomb.webp",
	"super_swarm": "res://assets/ui/kit/icon_super_swarm.webp",
}

static var _tex_cache: Dictionary = {}
static var _transition_in_progress: bool = false
static var _base_ui_font: Font = null
static var _ui_font: FontVariation = null
static var _button_font: FontVariation = null
static var _title_font: FontVariation = null


static func _load_base_ui_font() -> Font:
	if _base_ui_font != null:
		return _base_ui_font
	if ResourceLoader.exists(PATH_FONT_UI):
		var loaded := ResourceLoader.load(PATH_FONT_UI) as Font
		if loaded != null:
			_base_ui_font = loaded
			return _base_ui_font
	_base_ui_font = ThemeDB.fallback_font
	return _base_ui_font


static func _make_font_variation(weight: int, fallback_embolden: float) -> FontVariation:
	var base_font: Font = _load_base_ui_font()
	if base_font == null:
		return null
	var fv := FontVariation.new()
	fv.base_font = base_font
	if base_font != ThemeDB.fallback_font:
		var ts := TextServerManager.get_primary_interface()
		var wght_tag: int = ts.name_to_tag("wght") if ts != null else 0x77676874
		fv.variation_opentype = { wght_tag: weight }
	else:
		fv.variation_embolden = fallback_embolden
	return fv


static func get_ui_font() -> Font:
	if _ui_font == null:
		_ui_font = _make_font_variation(700, 0.12)
	return _ui_font


static func get_button_font() -> Font:
	if _button_font == null:
		_button_font = _make_font_variation(800, 0.28)
	return _button_font


static func get_title_font() -> Font:
	if _title_font == null:
		_title_font = _make_font_variation(900, 0.36)
	return _title_font


static func load_tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var tex := ResourceLoader.load(path) as Texture2D
		_tex_cache[path] = tex
		return tex
	return null


static func get_icon(icon_id: String) -> Texture2D:
	return load_tex(str(ICON_PATHS.get(icon_id, "")))


static func make_icon_rect(icon_id: String, size_px: int = 36) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = get_icon(icon_id)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(size_px, size_px)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


static func make_box(bg: Color, border: Color, corner_radius: int = 22, border_w: int = 6, shadow_size: int = 8, pad_h: int = 24, pad_v: int = 16) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_w)
	box.set_corner_radius_all(corner_radius)
	box.shadow_color = Color(0.15, 0.09, 0.04, 0.35)
	box.shadow_size = shadow_size
	box.shadow_offset = Vector2(0, 5)
	box.content_margin_left = float(pad_h)
	box.content_margin_right = float(pad_h)
	box.content_margin_top = float(pad_v)
	box.content_margin_bottom = float(pad_v)
	return box


static func _make_tex_box(tex: Texture2D, m_left: float, m_top: float, m_right: float, m_bot: float, p_left: float, p_top: float, p_right: float, p_bot: float, modulate: Color = Color.WHITE, region: Rect2 = Rect2()) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = tex
	if region.size.x > 0.0 and region.size.y > 0.0:
		box.region_rect = region
	box.texture_margin_left = m_left
	box.texture_margin_top = m_top
	box.texture_margin_right = m_right
	box.texture_margin_bottom = m_bot
	box.content_margin_left = p_left
	box.content_margin_top = p_top
	box.content_margin_right = p_right
	box.content_margin_bottom = p_bot
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	box.modulate_color = modulate
	return box


static func make_framed_parchment_panel(pad_h: int = 28, pad_v: int = 24) -> StyleBox:
	if GameManager.selected_biome_id == 2:
		var jungle_tex := load_tex(PATH_PANEL_MODAL_JUNGLE)
		if jungle_tex != null:
			return _make_tex_box(jungle_tex, 92.0, 102.0, 92.0, 92.0, maxf(54.0, float(pad_h) + 22.0), maxf(56.0, float(pad_v) + 24.0), maxf(54.0, float(pad_h) + 22.0), maxf(58.0, float(pad_v) + 26.0))
	var modal_tex := load_tex(PATH_PANEL_MODAL_WOOD)
	if modal_tex != null:
		return _make_tex_box(modal_tex, 136.0, 152.0, 136.0, 86.0, maxf(46.0, float(pad_h)), maxf(42.0, float(pad_v)), maxf(46.0, float(pad_h)), maxf(76.0, float(pad_v) + 46.0))
	var tex := load_tex(PATH_PANEL_PARCHMENT)
	if tex != null:
		return _make_tex_box(tex, 36.0, 36.0, 36.0, 40.0, float(pad_h), float(pad_v), float(pad_h), float(pad_v) + 2.0)
	return make_box(COL_PARCHMENT, COL_WOOD_DARK, 24, 5, 6, pad_h, pad_v)


static func make_parchment_panel(corner_radius: int = 22) -> StyleBox:
	var tex := load_tex(PATH_PANEL_PARCHMENT)
	if tex != null:
		return _make_tex_box(tex, 16.0, 16.0, 16.0, 16.0, 26.0, 20.0, 26.0, 20.0, Color.WHITE, Rect2(33.0, 33.0, 190.0, 185.0))
	return make_box(COL_PARCHMENT, COL_WOOD_DARK, corner_radius, 5, 4, 28, 24)


static func make_badge_box(bg: Color, corner_radius: int = 18) -> StyleBoxFlat:
	return make_box(bg, COL_WOOD_BORDER, corner_radius, 4, 4, 18, 10)


static func _make_storybook_capsule(bg: Color, border: Color, corner_radius: int, border_left: int, border_top: int, border_right: int, border_bottom: int, shadow_color: Color, shadow_size: int, shadow_offset: Vector2, margin_left: float, margin_top: float, margin_right: float, margin_bottom: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.border_width_left = border_left
	box.border_width_top = border_top
	box.border_width_right = border_right
	box.border_width_bottom = border_bottom
	box.set_corner_radius_all(corner_radius)
	box.shadow_color = shadow_color
	box.shadow_size = shadow_size
	box.shadow_offset = shadow_offset
	box.content_margin_left = margin_left
	box.content_margin_top = margin_top
	box.content_margin_right = margin_right
	box.content_margin_bottom = margin_bottom
	return box


static func _make_frameless_capsule(bg: Color, corner_radius: int, shadow_color: Color, shadow_size: int, shadow_offset: Vector2, pad_h: float, pad_v: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_border_width_all(0)
	box.set_corner_radius_all(corner_radius)
	box.shadow_color = shadow_color
	box.shadow_size = shadow_size
	box.shadow_offset = shadow_offset
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box


static func attach_press_juice(btn: Button) -> void:
	if btn == null or btn.has_meta("_press_juice_attached"):
		return
	btn.set_meta("_press_juice_attached", true)
	btn.pivot_offset = btn.size * 0.5
	btn.resized.connect(func() -> void:
		if is_instance_valid(btn):
			btn.pivot_offset = btn.size * 0.5
	)
	Callable(func() -> void:
		if is_instance_valid(btn):
			btn.pivot_offset = btn.size * 0.5
	).call_deferred()
	btn.button_down.connect(func() -> void:
		if not is_instance_valid(btn) or btn.disabled:
			return
		AudioManager.play_sfx_id("ui_click", 1.0, -4.0)
		btn.pivot_offset = btn.size * 0.5
		var prev_var: Variant = btn.get_meta("_press_tween", null)
		if prev_var is Tween:
			var prev_tw := prev_var as Tween
			if prev_tw != null and prev_tw.is_valid():
				prev_tw.kill()
		var tw := btn.create_tween()
		tw.set_trans(Tween.TRANS_QUAD)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(0.93, 0.93), 0.06)
		btn.set_meta("_press_tween", tw)
	)
	btn.button_up.connect(func() -> void:
		if not is_instance_valid(btn):
			return
		btn.pivot_offset = btn.size * 0.5
		var prev_var: Variant = btn.get_meta("_press_tween", null)
		if prev_var is Tween:
			var prev_tw := prev_var as Tween
			if prev_tw != null and prev_tw.is_valid():
				prev_tw.kill()
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(1.04, 0.97), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		btn.set_meta("_press_tween", tw)
	)


# Carved rounded wooden plaque 9-slice button.
static func style_button(btn: Button, is_primary: bool = false, font_size: int = 40, force_biome_id: int = -1) -> void:
	var use_jungle: bool = (force_biome_id == 2) or (force_biome_id < 0 and GameManager.selected_biome_id == 2)
	if use_jungle:
		var j_tex_path: String = PATH_BTN_JUNGLE_PRIMARY if is_primary else PATH_BTN_JUNGLE_SECONDARY
		var j_m_side: float = 108.0
		var j_m_vert: float = 26.0
		var j_pad_h: float = 64.0
		var j_pad_top: float = 16.0
		var j_pad_bottom: float = 18.0
		var j_tex: Texture2D = load_tex(j_tex_path)
		if j_tex != null:
			var base_mod: Color = Color(1.06, 1.03, 0.95, 1.0) if is_primary else Color(0.95, 0.94, 0.92, 1.0)
			var normal := _make_tex_box(j_tex, j_m_side, j_m_vert, j_m_side, j_m_vert, j_pad_h, j_pad_top, j_pad_h, j_pad_bottom, base_mod)
			var hover := _make_tex_box(j_tex, j_m_side, j_m_vert, j_m_side, j_m_vert, j_pad_h, j_pad_top, j_pad_h, j_pad_bottom, Color(1.10, 1.07, 1.00, 1.0))
			var pressed := _make_tex_box(j_tex, j_m_side, j_m_vert, j_m_side, j_m_vert, j_pad_h, j_pad_top + 3.0, j_pad_h, j_pad_bottom - 3.0, Color(0.88, 0.85, 0.80, 1.0))
			var disabled := _make_tex_box(j_tex, j_m_side, j_m_vert, j_m_side, j_m_vert, j_pad_h, j_pad_top, j_pad_h, j_pad_bottom, Color(0.68, 0.66, 0.62, 0.85))
			btn.add_theme_stylebox_override("normal", normal)
			btn.add_theme_stylebox_override("hover", hover)
			btn.add_theme_stylebox_override("pressed", pressed)
			btn.add_theme_stylebox_override("disabled", disabled)

			var bf: Font = get_button_font()
			if bf != null:
				btn.add_theme_font_override("font", bf)

			var text_color: Color = Color(0.22, 0.11, 0.04, 1.0)
			var font_outline_color: Color = Color(0.99, 0.92, 0.76, 0.45)
			var outline_size: int = 2
			btn.add_theme_color_override("font_color", text_color)
			btn.add_theme_color_override("font_hover_color", text_color)
			btn.add_theme_color_override("font_pressed_color", text_color)
			btn.add_theme_color_override("font_focus_color", text_color)
			btn.add_theme_color_override("font_outline_color", font_outline_color)
			btn.add_theme_constant_override("outline_size", outline_size)
			btn.add_theme_color_override("font_disabled_color", Color(0.40, 0.37, 0.33, 0.90))
			btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			btn.add_theme_font_size_override("font_size", font_size)
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			attach_press_juice(btn)
			return

	var tex_path: String = PATH_BTN_CREAM
	var m_side: float = 0.0
	var m_vert: float = 0.0
	var pad: float = 44.0
	if is_primary:
		if btn.custom_minimum_size.y > 0.0 and (btn.custom_minimum_size.x / btn.custom_minimum_size.y) >= 3.7:
			tex_path = PATH_BTN_GREEN_WIDE
			pad = 56.0
		else:
			tex_path = PATH_BTN_GREEN
			pad = 46.0
	elif btn.custom_minimum_size.x > 0.0 and btn.custom_minimum_size.x <= 240.0:
		tex_path = PATH_BTN_SHORT
		pad = 30.0
	else:
		tex_path = PATH_BTN_CREAM
		pad = 44.0

	m_side = 0.0
	m_vert = 0.0

	var tex: Texture2D = load_tex(tex_path)
	if tex != null:
		var pad_top: float = 14.0
		var pad_bottom: float = 16.0
		var normal := _make_tex_box(tex, m_side, m_vert, m_side, m_vert, pad, pad_top, pad, pad_bottom, Color(1.0, 1.0, 1.0, 1.0))
		var hover := _make_tex_box(tex, m_side, m_vert, m_side, m_vert, pad, pad_top, pad, pad_bottom, Color(1.06, 1.05, 1.02, 1.0))
		var pressed := _make_tex_box(tex, m_side, m_vert, m_side, m_vert, pad, pad_top + 3.0, pad, pad_bottom - 3.0, Color(0.88, 0.85, 0.80, 1.0))
		var disabled := _make_tex_box(tex, m_side, m_vert, m_side, m_vert, pad, pad_top, pad, pad_bottom, Color(0.68, 0.66, 0.62, 0.85))
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", pressed)
		btn.add_theme_stylebox_override("disabled", disabled)

		var bf: Font = get_button_font()
		if bf != null:
			btn.add_theme_font_override("font", bf)

		var text_color: Color = COL_TEXT_DARK
		var font_outline_color: Color = Color(0.99, 0.91, 0.74, 0.38)
		var outline_size: int = 1
		if is_primary:
			text_color = Color(0.99, 0.92, 0.67, 1.0)
			font_outline_color = Color(0.24, 0.14, 0.05, 0.96)
			outline_size = 6
		else:
			text_color = Color(0.26, 0.14, 0.06, 1.0)
			font_outline_color = Color(0.99, 0.91, 0.74, 0.38)
			outline_size = 1
		btn.add_theme_color_override("font_color", text_color)
		btn.add_theme_color_override("font_hover_color", text_color)
		btn.add_theme_color_override("font_pressed_color", text_color)
		btn.add_theme_color_override("font_focus_color", text_color)
		btn.add_theme_color_override("font_outline_color", font_outline_color)
		btn.add_theme_constant_override("outline_size", outline_size)
		btn.add_theme_color_override("font_disabled_color", Color(0.40, 0.37, 0.33, 0.90))
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		btn.add_theme_font_size_override("font_size", font_size)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		attach_press_juice(btn)
		return

	var radius: int = 28 if is_primary else 26
	var border: Color = Color(0.14, 0.38, 0.12, 1.0) if is_primary else Color(0.52, 0.36, 0.20, 1.0)
	var shadow: Color = Color(0.08, 0.05, 0.02, 0.28) if is_primary else Color(0.10, 0.06, 0.03, 0.22)
	var shadow_size: int = 8 if is_primary else 6
	var shadow_offset: Vector2 = Vector2(0, 4) if is_primary else Vector2(0, 3)
	var border_side: int = 3 if is_primary else 2
	var border_bottom_normal: int = 7 if is_primary else 6
	var border_bottom_pressed: int = 3 if is_primary else 2
	var pressed_shadow_size: int = 3 if is_primary else 2
	var m_left: float = 28.0 if is_primary else 24.0
	var m_right: float = 28.0 if is_primary else 24.0
	var m_top: float = 14.0 if is_primary else 12.0
	var m_bottom: float = 18.0 if is_primary else 16.0
	var pressed_m_top: float = 17.0 if is_primary else 15.0
	var pressed_m_bottom: float = 15.0 if is_primary else 13.0
	var bg_normal: Color = Color(0.24, 0.64, 0.22, 1.0) if is_primary else Color(0.98, 0.94, 0.85, 1.0)
	var bg_hover: Color = Color(0.29, 0.71, 0.26, 1.0) if is_primary else Color(1.0, 0.97, 0.91, 1.0)
	var bg_pressed: Color = Color(0.19, 0.52, 0.17, 1.0) if is_primary else Color(0.92, 0.86, 0.75, 1.0)

	btn.add_theme_stylebox_override("normal", _make_storybook_capsule(bg_normal, border, radius, border_side, border_side, border_side, border_bottom_normal, shadow, shadow_size, shadow_offset, m_left, m_top, m_right, m_bottom))
	btn.add_theme_stylebox_override("hover", _make_storybook_capsule(bg_hover, border, radius, border_side, border_side, border_side, border_bottom_normal, shadow, shadow_size, shadow_offset, m_left, m_top, m_right, m_bottom))
	btn.add_theme_stylebox_override("pressed", _make_storybook_capsule(bg_pressed, border, radius, border_side, border_side, border_side, border_bottom_pressed, shadow, pressed_shadow_size, shadow_offset, m_left, pressed_m_top, m_right, pressed_m_bottom))

	var disabled_flat := StyleBoxFlat.new()
	disabled_flat.bg_color = Color(0.78, 0.75, 0.70, 0.85)
	disabled_flat.border_color = Color(0.56, 0.52, 0.46, 0.85)
	disabled_flat.set_border_width_all(2)
	disabled_flat.set_corner_radius_all(26)
	disabled_flat.shadow_size = 0
	disabled_flat.content_margin_left = 24.0
	disabled_flat.content_margin_right = 24.0
	disabled_flat.content_margin_top = 13.0
	disabled_flat.content_margin_bottom = 15.0
	btn.add_theme_stylebox_override("disabled", disabled_flat)

	var text_color_flat: Color = COL_TEXT_CREAM if is_primary else COL_TEXT_DARK
	btn.add_theme_color_override("font_color", text_color_flat)
	btn.add_theme_color_override("font_hover_color", text_color_flat)
	btn.add_theme_color_override("font_pressed_color", text_color_flat)
	btn.add_theme_color_override("font_focus_color", text_color_flat)
	if is_primary:
		btn.add_theme_color_override("font_outline_color", Color(0.12, 0.28, 0.08, 0.95))
		btn.add_theme_constant_override("outline_size", 4)
	else:
		btn.add_theme_constant_override("outline_size", 0)
	btn.add_theme_color_override("font_disabled_color", Color(0.40, 0.37, 0.33, 0.90))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	attach_press_juice(btn)


# STRICTLY FRAMELESS navigation button: translucent dark-warm circle or pill.
static func style_nav_button(btn: Button, font_size: int = 34, is_circle: bool = false) -> void:
	if is_circle:
		var tex: Texture2D = load_tex(PATH_BTN_CIRCLE)
		if tex != null:
			var normal := _make_tex_box(tex, 0.0, 0.0, 0.0, 0.0, 10.0, 8.0, 10.0, 8.0, Color(1.0, 1.0, 1.0, 1.0))
			var hover := _make_tex_box(tex, 0.0, 0.0, 0.0, 0.0, 10.0, 8.0, 10.0, 8.0, Color(1.06, 1.05, 1.02, 1.0))
			var pressed := _make_tex_box(tex, 0.0, 0.0, 0.0, 0.0, 10.0, 10.0, 10.0, 6.0, Color(0.88, 0.85, 0.80, 1.0))
			var disabled := _make_tex_box(tex, 0.0, 0.0, 0.0, 0.0, 10.0, 8.0, 10.0, 8.0, Color(0.68, 0.66, 0.62, 0.85))
			btn.add_theme_stylebox_override("normal", normal)
			btn.add_theme_stylebox_override("hover", hover)
			btn.add_theme_stylebox_override("pressed", pressed)
			btn.add_theme_stylebox_override("disabled", disabled)
			var bf: Font = get_button_font()
			if bf != null:
				btn.add_theme_font_override("font", bf)
			var text_color := Color(0.26, 0.14, 0.06, 1.0)
			btn.add_theme_color_override("font_color", text_color)
			btn.add_theme_color_override("font_hover_color", text_color)
			btn.add_theme_color_override("font_pressed_color", text_color)
			btn.add_theme_color_override("font_focus_color", text_color)
			btn.add_theme_color_override("font_outline_color", Color(0.99, 0.91, 0.74, 0.40))
			btn.add_theme_constant_override("outline_size", 1)
			btn.add_theme_color_override("font_disabled_color", Color(0.40, 0.37, 0.33, 0.90))
			btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			btn.add_theme_font_size_override("font_size", font_size)
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			attach_press_juice(btn)
			return

	if not is_circle:
		var tex: Texture2D = load_tex(PATH_BTN_SHORT)
		if tex != null:
			var normal := _make_tex_box(tex, 0.0, 0.0, 0.0, 0.0, 28.0, 12.0, 28.0, 14.0, Color(1.0, 1.0, 1.0, 1.0))
			var hover := _make_tex_box(tex, 0.0, 0.0, 0.0, 0.0, 28.0, 12.0, 28.0, 14.0, Color(1.06, 1.05, 1.02, 1.0))
			var pressed := _make_tex_box(tex, 0.0, 0.0, 0.0, 0.0, 28.0, 15.0, 28.0, 11.0, Color(0.88, 0.85, 0.80, 1.0))
			var disabled := _make_tex_box(tex, 0.0, 0.0, 0.0, 0.0, 28.0, 12.0, 28.0, 14.0, Color(0.68, 0.66, 0.62, 0.85))
			btn.add_theme_stylebox_override("normal", normal)
			btn.add_theme_stylebox_override("hover", hover)
			btn.add_theme_stylebox_override("pressed", pressed)
			btn.add_theme_stylebox_override("disabled", disabled)
			var bf: Font = get_button_font()
			if bf != null:
				btn.add_theme_font_override("font", bf)
			var text_color := Color(0.26, 0.14, 0.06, 1.0)
			btn.add_theme_color_override("font_color", text_color)
			btn.add_theme_color_override("font_hover_color", text_color)
			btn.add_theme_color_override("font_pressed_color", text_color)
			btn.add_theme_color_override("font_focus_color", text_color)
			btn.add_theme_color_override("font_outline_color", Color(0.99, 0.91, 0.74, 0.40))
			btn.add_theme_constant_override("outline_size", 1)
			btn.add_theme_color_override("font_disabled_color", Color(0.40, 0.37, 0.33, 0.90))
			btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			btn.add_theme_font_size_override("font_size", font_size)
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			attach_press_juice(btn)
			return

	var radius: int = 999 if is_circle else 34
	var pad_h: float = 10.0 if is_circle else 22.0
	var pad_v: float = 8.0 if is_circle else 12.0
	var shadow_color := Color(0.0, 0.0, 0.0, 0.25)
	var shadow_offset := Vector2(0.0, 3.0)

	btn.add_theme_stylebox_override("normal", _make_frameless_capsule(Color(0.14, 0.10, 0.06, 0.52), radius, shadow_color, 8, shadow_offset, pad_h, pad_v))
	btn.add_theme_stylebox_override("hover", _make_frameless_capsule(Color(0.18, 0.13, 0.08, 0.68), radius, shadow_color, 8, shadow_offset, pad_h, pad_v))
	btn.add_theme_stylebox_override("pressed", _make_frameless_capsule(Color(0.10, 0.07, 0.04, 0.78), radius, shadow_color, 8, shadow_offset, pad_h, pad_v))
	btn.add_theme_stylebox_override("disabled", _make_frameless_capsule(Color(0.14, 0.10, 0.06, 0.32), radius, shadow_color, 0, shadow_offset, pad_h, pad_v))

	btn.add_theme_color_override("font_color", COL_TEXT_CREAM)
	btn.add_theme_color_override("font_hover_color", COL_TEXT_CREAM)
	btn.add_theme_color_override("font_pressed_color", COL_TEXT_CREAM)
	btn.add_theme_color_override("font_focus_color", COL_TEXT_CREAM)
	btn.add_theme_constant_override("outline_size", 0)
	btn.add_theme_color_override("font_disabled_color", Color(0.42, 0.38, 0.34, 0.90))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	attach_press_juice(btn)


static func style_back_button(btn: Button, size_px: float = 96.0, force_biome_id: int = -1) -> void:
	if btn == null:
		return
	btn.text = ""
	btn.custom_minimum_size = Vector2(size_px, size_px)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var use_jungle: bool = (force_biome_id == 2) or (force_biome_id < 0 and GameManager.selected_biome_id == 2)
	var back_path: String = "res://assets/level_select/jungle/btn_back_wood.webp" if use_jungle else PATH_BTN_BACK
	var tex: Texture2D = load_tex(back_path)
	if tex != null:
		btn.add_theme_stylebox_override("normal", _make_tex_box(tex, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, Color(1.0, 1.0, 1.0, 1.0)))
		btn.add_theme_stylebox_override("hover", _make_tex_box(tex, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, Color(1.06, 1.05, 1.02, 1.0)))
		btn.add_theme_stylebox_override("pressed", _make_tex_box(tex, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, Color(0.88, 0.85, 0.80, 1.0)))
		btn.add_theme_stylebox_override("disabled", _make_tex_box(tex, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, Color(0.68, 0.66, 0.62, 0.85)))
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		attach_press_juice(btn)
		return
	style_nav_button(btn, 34, true)
	attach_chevron_icon(btn, -1, size_px * 0.36)


static func style_toggle(btn: CheckButton, width_px: float = 130.0, height_px: float = 72.0) -> void:
	if btn == null:
		return
	btn.text = ""
	btn.custom_minimum_size = Vector2(width_px, height_px)
	btn.size = Vector2(width_px, height_px)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty_sb := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		btn.add_theme_stylebox_override(st, empty_sb)
	var empty_icon := ImageTexture.new()
	for ic in ["checked", "unchecked", "checked_disabled", "unchecked_disabled", "checked_mirrored", "unchecked_mirrored"]:
		btn.add_theme_icon_override(ic, empty_icon)

	var existing := btn.get_node_or_null("ToggleVisual")
	if existing != null:
		existing.queue_free()

	var root := Control.new()
	root.name = "ToggleVisual"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(root)

	var track_off := TextureRect.new()
	track_off.name = "TrackOff"
	track_off.texture = load_tex(PATH_TOGGLE_TRACK_OFF)
	track_off.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	track_off.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	track_off.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track_off.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(track_off)

	var track_on := TextureRect.new()
	track_on.name = "TrackOn"
	track_on.texture = load_tex(PATH_TOGGLE_TRACK_ON)
	track_on.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	track_on.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	track_on.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track_on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(track_on)

	var knob_size := roundf(height_px * 0.75)
	var knob_y := (height_px - knob_size) * 0.5
	var knob_x_off := roundf(height_px * 0.15)
	var knob_x_on := width_px - knob_size - knob_x_off

	var knob := TextureRect.new()
	knob.name = "Knob"
	knob.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	knob.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	knob.size = Vector2(knob_size, knob_size)
	knob.position = Vector2(knob_x_on if btn.button_pressed else knob_x_off, knob_y)
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(knob)

	btn.set_meta("_toggle_x_off", knob_x_off)
	btn.set_meta("_toggle_x_on", knob_x_on)
	sync_toggle_visual(btn, false)
	if not btn.has_meta("_toggle_hooked"):
		btn.set_meta("_toggle_hooked", true)
		btn.toggled.connect(func(_pressed: bool) -> void:
			sync_toggle_visual(btn, true)
		)


static func sync_toggle_visual(btn: CheckButton, animate: bool = false) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var root := btn.get_node_or_null("ToggleVisual") as Control
	if root == null:
		return
	var track_on := root.get_node_or_null("TrackOn") as TextureRect
	var knob := root.get_node_or_null("Knob") as TextureRect
	if track_on == null or knob == null:
		return
	var is_on := btn.button_pressed
	var target_x := float(btn.get_meta("_toggle_x_on", 65.0)) if is_on else float(btn.get_meta("_toggle_x_off", 11.0))
	var target_alpha := 1.0 if is_on else 0.0
	knob.texture = load_tex(PATH_TOGGLE_KNOB_ON if is_on else PATH_TOGGLE_KNOB_OFF)

	var prev_var: Variant = btn.get_meta("_toggle_tween", null)
	if prev_var is Tween:
		var prev_tw := prev_var as Tween
		if prev_tw != null and prev_tw.is_valid():
			prev_tw.kill()

	if animate and btn.is_inside_tree():
		var tw := btn.create_tween()
		tw.set_parallel(true)
		tw.set_trans(Tween.TRANS_CUBIC)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(knob, "position:x", target_x, 0.14)
		tw.tween_property(track_on, "modulate:a", target_alpha, 0.14)
		btn.set_meta("_toggle_tween", tw)
	else:
		knob.position.x = target_x
		track_on.modulate.a = target_alpha


static func style_octagon_button(btn: Button, font_size: int = 40) -> void:
	style_nav_button(btn, font_size, true)


class _ChevronIcon extends Control:
	var direction: int = -1
	var icon_size: float = 28.0
	var ink_color: Color = Color(0.26, 0.14, 0.06, 1.0)
	var bevel_color: Color = Color(0.99, 0.91, 0.72, 0.55)

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var half_h: float = icon_size * 0.44
		var half_w: float = icon_size * 0.24
		var dx: float = half_w * float(direction)
		var p_top := Vector2(c.x - dx, c.y - half_h)
		var p_tip := Vector2(c.x + dx, c.y)
		var p_bot := Vector2(c.x - dx, c.y + half_h)
		var stroke: float = maxf(5.5, icon_size * 0.24)
		var cap_r: float = stroke * 0.5
		var bevel_off := Vector2(0.0, 2.0)
		draw_line(p_top + bevel_off, p_tip + bevel_off, bevel_color, stroke, true)
		draw_line(p_tip + bevel_off, p_bot + bevel_off, bevel_color, stroke, true)
		draw_circle(p_top + bevel_off, cap_r, bevel_color)
		draw_circle(p_tip + bevel_off, cap_r, bevel_color)
		draw_circle(p_bot + bevel_off, cap_r, bevel_color)
		draw_line(p_top, p_tip, ink_color, stroke, true)
		draw_line(p_tip, p_bot, ink_color, stroke, true)
		draw_circle(p_top, cap_r, ink_color)
		draw_circle(p_tip, cap_r, ink_color)
		draw_circle(p_bot, cap_r, ink_color)


static func attach_chevron_icon(btn: Button, direction: int = -1, icon_size: float = 28.0) -> void:
	if btn == null:
		return
	btn.text = ""
	var existing := btn.get_node_or_null("ChevronIcon")
	if existing != null:
		existing.queue_free()
	var icon := _ChevronIcon.new()
	icon.name = "ChevronIcon"
	icon.direction = -1 if direction < 0 else 1
	icon.icon_size = icon_size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.add_child(icon)


static func attach_back_label(btn: Button, label_text: String, is_primary: bool = false, font_size: int = 44) -> void:
	if btn == null:
		return
	btn.text = ""
	var existing := btn.get_node_or_null("BackLabelRow")
	if existing != null:
		existing.queue_free()

	var row := HBoxContainer.new()
	row.name = "BackLabelRow"
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(row)

	var chevron := _ChevronIcon.new()
	chevron.name = "BackChevron"
	chevron.direction = -1
	chevron.icon_size = clampf(float(font_size) * 0.68, 22.0, 34.0)
	chevron.custom_minimum_size = Vector2(chevron.icon_size * 0.9, chevron.icon_size * 1.1)
	chevron.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_primary:
		chevron.ink_color = Color(0.99, 0.92, 0.67, 1.0)
		chevron.bevel_color = Color(0.24, 0.14, 0.05, 0.90)
	else:
		chevron.ink_color = Color(0.26, 0.14, 0.06, 1.0)
		chevron.bevel_color = Color(0.99, 0.91, 0.72, 0.55)
	row.add_child(chevron)

	var lbl := Label.new()
	lbl.name = "BackText"
	lbl.text = label_text
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bf: Font = get_button_font()
	if bf != null:
		lbl.add_theme_font_override("font", bf)
	if is_primary:
		style_label(lbl, font_size, Color(0.99, 0.92, 0.67, 1.0), 6, Color(0.24, 0.14, 0.05, 0.96))
	else:
		style_label(lbl, font_size, Color(0.26, 0.14, 0.06, 1.0), 1, Color(0.99, 0.91, 0.74, 0.38))
	row.add_child(lbl)


static func make_wood_plaque_panel(tex_path: String = PATH_BTN_CREAM, pad_h: float = 48.0, pad_v: float = 12.0) -> StyleBox:
	var tex := load_tex(tex_path)
	if tex != null:
		return _make_tex_box(tex, 0.0, 0.0, 0.0, 0.0, pad_h, pad_v, pad_h, pad_v + 2.0)
	return make_box(COL_PARCHMENT, COL_WOOD_DARK, 22, 4, 4, int(pad_h), int(pad_v))


static func style_label(lbl: Label, font_size: int = 32, color: Color = COL_TEXT_DARK, outline_size: int = 0, outline_color: Color = COL_WOOD_BORDER) -> void:
	if not lbl.has_theme_font_override("font"):
		var uf: Font = get_ui_font()
		if uf != null:
			lbl.add_theme_font_override("font", uf)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if outline_size > 0:
		lbl.add_theme_color_override("font_outline_color", outline_color)
		lbl.add_theme_constant_override("outline_size", outline_size)


static func get_safe_insets(viewport: Viewport) -> Dictionary:
	var result := { "top": 32, "bottom": 32, "left": 24, "right": 24 }
	if viewport == null:
		return result
	var vp_rect: Rect2 = viewport.get_visible_rect()
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var safe_area: Rect2i = DisplayServer.get_display_safe_area()
	if screen_size.x > 0 and screen_size.y > 0 and safe_area.size.x > 0 and safe_area.size.y > 0:
		var scale_x: float = vp_rect.size.x / float(screen_size.x)
		var scale_y: float = vp_rect.size.y / float(screen_size.y)
		var top_px := maxi(32, int(ceil(float(safe_area.position.y) * scale_y)) + 12)
		var bottom_px := maxi(32, int(ceil(float(screen_size.y - (safe_area.position.y + safe_area.size.y)) * scale_y)) + 12)
		var left_px := maxi(24, int(ceil(float(safe_area.position.x) * scale_x)) + 12)
		var right_px := maxi(24, int(ceil(float(screen_size.x - (safe_area.position.x + safe_area.size.x)) * scale_x)) + 12)
		result["top"] = top_px
		result["bottom"] = bottom_px
		result["left"] = left_px
		result["right"] = right_px
	return result


static func make_modal_shell(parent: Node, title_text: String, max_width: int = 860) -> Dictionary:
	var is_jungle: bool = (GameManager.selected_biome_id == 2)
	var overlay := ColorRect.new()
	overlay.name = "ModalOverlay"
	overlay.color = COL_OVERLAY
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	parent.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var wood_panel := PanelContainer.new()
	wood_panel.name = "WoodPanel"
	wood_panel.custom_minimum_size = Vector2(max_width, 0)
	wood_panel.add_theme_stylebox_override("panel", make_framed_parchment_panel(30, 26))
	center.add_child(wood_panel)
	wood_panel.resized.connect(func() -> void:
		if is_instance_valid(wood_panel):
			wood_panel.pivot_offset = wood_panel.size * 0.5
	)

	var parchment := PanelContainer.new()
	parchment.name = "Parchment"
	parchment.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	wood_panel.add_child(parchment)

	var root_vbox := VBoxContainer.new()
	root_vbox.name = "RootVBox"
	root_vbox.add_theme_constant_override("separation", 24)
	parchment.add_child(root_vbox)

	if is_jungle:
		var title_wrap := Control.new()
		title_wrap.name = "TitleRibbonWrap"
		title_wrap.custom_minimum_size = Vector2(0.0, 124.0)
		title_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_vbox.add_child(title_wrap)

		var title_tex := TextureRect.new()
		title_tex.texture = load_tex(PATH_MODAL_RIBBON_JUNGLE)
		title_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		title_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		title_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		title_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_wrap.add_child(title_tex)

		var title := Label.new()
		title.name = "Title"
		title.text = title_text
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		title.offset_top = -6.0
		title.offset_bottom = -6.0
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var title_font := get_title_font()
		if title_font != null:
			title.add_theme_font_override("font", title_font)
		style_label(title, 42, Color(0.24, 0.13, 0.05, 1.0))
		title_wrap.add_child(title)
	else:
		var title := Label.new()
		title.name = "Title"
		title.text = title_text
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		style_label(title, 48, COL_TEXT_DARK)
		root_vbox.add_child(title)

		var divider := ColorRect.new()
		divider.name = "Divider"
		divider.custom_minimum_size = Vector2(0, 3)
		divider.color = Color(0.75, 0.65, 0.50, 0.6)
		divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_vbox.add_child(divider)

	var content_box := VBoxContainer.new()
	content_box.name = "Content"
	content_box.add_theme_constant_override("separation", 18)
	root_vbox.add_child(content_box)

	return { "overlay": overlay, "panel": wood_panel, "content": content_box }


static func _find_modal_panel(overlay: Control) -> Control:
	if overlay == null:
		return null
	var center := overlay.get_node_or_null("Center") as Control
	if center != null:
		for child in center.get_children():
			if child is Control:
				return child as Control
	return null


static func open_modal(overlay: Control) -> void:
	if overlay == null:
		return
	var prev_var: Variant = overlay.get_meta("_modal_tween", null)
	if prev_var is Tween:
		var prev_tw := prev_var as Tween
		if prev_tw != null and prev_tw.is_valid():
			prev_tw.kill()
	overlay.visible = true
	overlay.modulate.a = 0.0
	var tw := overlay.create_tween()
	tw.set_parallel(true)
	tw.tween_property(overlay, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var panel := _find_modal_panel(overlay)
	if panel != null:
		panel.pivot_offset = panel.size * 0.5
		panel.scale = Vector2(0.86, 0.86)
		tw.tween_property(panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	overlay.set_meta("_modal_tween", tw)


static func close_modal(overlay: Control) -> void:
	if overlay == null or not overlay.visible:
		return
	var prev_var: Variant = overlay.get_meta("_modal_tween", null)
	if prev_var is Tween:
		var prev_tw := prev_var as Tween
		if prev_tw != null and prev_tw.is_valid():
			prev_tw.kill()
	var tw := overlay.create_tween()
	tw.set_parallel(true)
	tw.tween_property(overlay, "modulate:a", 0.0, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var panel := _find_modal_panel(overlay)
	if panel != null:
		panel.pivot_offset = panel.size * 0.5
		tw.tween_property(panel, "scale", Vector2(0.90, 0.90), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(overlay):
			overlay.visible = false
			overlay.modulate.a = 1.0
		if panel != null and is_instance_valid(panel):
			panel.scale = Vector2.ONE
	)
	overlay.set_meta("_modal_tween", tw)


static func transition_to_scene(tree: SceneTree, scene_path: String) -> void:
	if tree == null or scene_path == "" or _transition_in_progress:
		return
	var root := tree.root
	if root == null:
		tree.change_scene_to_file(scene_path)
		return
	_transition_in_progress = true
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	var curtain := ColorRect.new()
	curtain.color = Color(0.08, 0.06, 0.04, 0.0)
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade_out := curtain.create_tween()
	fade_out.tween_property(curtain, "color:a", 1.0, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await fade_out.finished
	var err := tree.change_scene_to_file(scene_path)
	if err != OK:
		if is_instance_valid(layer):
			layer.queue_free()
		_transition_in_progress = false
		return
	await tree.process_frame
	if is_instance_valid(layer) and is_instance_valid(curtain):
		var fade_in := curtain.create_tween()
		fade_in.tween_property(curtain, "color:a", 0.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await fade_in.finished
		if is_instance_valid(layer):
			layer.queue_free()
	_transition_in_progress = false
