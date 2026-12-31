extends Control

const MAIN_MENU_PATH := "res://scenes/main_menu/MainMenu.tscn"
const WORLD_MAP_PATH := "res://scenes/world_map/WorldMap.tscn"
const CARD_FRAME_TEXTURE := "res://assets/biome_select/card_frame.webp"
const BTN_LOCKED_TEXTURE := "res://assets/biome_select/btn_locked.webp"
const BTN_WOOD_TEXTURE := "res://assets/biome_select/btn_wood.webp"
const PILL_BADGE_TEXTURE := "res://assets/biome_select/pill_badge.webp"
const LOCK_MINI_TEXTURE := "res://assets/biome_select/icon_lock_mini.webp"
const CARD_WIDTH := 910.0
const CARD_HEIGHT := 1570.0
const CARD_CORNER_RADIUS := 42
const TRANSITION_TIME := 0.28
const SWIPE_THRESHOLD := 80.0

# Clean, tight 9-tap Gaussian blur for the downscaled background viewport.
const BLUR_SHADER_CODE := """shader_type canvas_item;

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * 1.6;
	vec4 acc = vec4(0.0);

	acc += texture(TEXTURE, clamp(UV + vec2(-px.x, -px.y), vec2(0.004), vec2(0.996))) * 1.0;
	acc += texture(TEXTURE, clamp(UV + vec2(0.0, -px.y), vec2(0.004), vec2(0.996))) * 2.0;
	acc += texture(TEXTURE, clamp(UV + vec2(px.x, -px.y), vec2(0.004), vec2(0.996))) * 1.0;
	acc += texture(TEXTURE, clamp(UV + vec2(-px.x, 0.0), vec2(0.004), vec2(0.996))) * 2.0;
	acc += texture(TEXTURE, clamp(UV, vec2(0.004), vec2(0.996))) * 4.0;
	acc += texture(TEXTURE, clamp(UV + vec2(px.x, 0.0), vec2(0.004), vec2(0.996))) * 2.0;
	acc += texture(TEXTURE, clamp(UV + vec2(-px.x, px.y), vec2(0.004), vec2(0.996))) * 1.0;
	acc += texture(TEXTURE, clamp(UV + vec2(0.0, px.y), vec2(0.004), vec2(0.996))) * 2.0;
	acc += texture(TEXTURE, clamp(UV + vec2(px.x, px.y), vec2(0.004), vec2(0.996))) * 1.0;

	COLOR = acc / 16.0;
}
"""

const BIOMES := [
	{
		"id": 1,
		"title": "Луга",
		"subtitle": "Зелёные Поляны",
		"bg_color": Color(0.48, 0.78, 0.96, 1.0),
		"hill_color": Color(0.50, 0.76, 0.28, 1.0),
		"accent_color": Color(0.28, 0.65, 0.72, 1.0),
		"card_texture": "res://assets/ui/backgrounds/card_biome_1_meadows.webp",
		"unlock_threshold": 0,
		"max_stars_preview": 600,
		"prev_biome_id": 0,
		"prev_name": ""
	},
	{
		"id": 2,
		"title": "Джунгли",
		"subtitle": "Изумрудные Дебри",
		"bg_color": Color(0.20, 0.56, 0.44, 1.0),
		"hill_color": Color(0.14, 0.42, 0.24, 1.0),
		"accent_color": Color(0.26, 0.72, 0.78, 1.0),
		"card_texture": "res://assets/ui/backgrounds/card_biome_2_jungle.webp",
		"unlock_threshold": 250,
		"max_stars_preview": 600,
		"prev_biome_id": 1,
		"prev_name": "Лугов"
	},
	{
		"id": 3,
		"title": "Зима",
		"subtitle": "Морозные Вершины",
		"bg_color": Color(0.58, 0.76, 0.94, 1.0),
		"hill_color": Color(0.86, 0.93, 0.99, 1.0),
		"accent_color": Color(0.45, 0.76, 0.92, 1.0),
		"card_texture": "res://assets/ui/backgrounds/card_biome_3_winter.webp",
		"unlock_threshold": 250,
		"max_stars_preview": 600,
		"prev_biome_id": 2,
		"prev_name": "Джунглей"
	},
	{
		"id": 4,
		"title": "Пустыня",
		"subtitle": "Песчаные Дюны",
		"bg_color": Color(0.92, 0.74, 0.44, 1.0),
		"hill_color": Color(0.84, 0.60, 0.28, 1.0),
		"accent_color": Color(0.24, 0.70, 0.72, 1.0),
		"card_texture": "res://assets/ui/backgrounds/card_biome_4_desert.webp",
		"unlock_threshold": 250,
		"max_stars_preview": 600,
		"prev_biome_id": 3,
		"prev_name": "Зимы"
	}
]

var _current_index := 0
var _bg_viewport: SubViewport
var _bg_tex: TextureRect
var _bg_blurred: TextureRect
var _bg_rect: ColorRect
var _deck_stage: Control
var _cards: Array[Control] = []
var _dots: Array[PanelContainer] = []
var _status_label: Label
var _card_tweens: Dictionary = {}
var _top_bar: HBoxContainer
var _dots_box: HBoxContainer
var _safe_top := 32.0
var _safe_bottom := 32.0
var _safe_left := 24.0
var _safe_right := 24.0
var _drag_active := false
var _drag_pointer_id := -2
var _drag_start_pos := Vector2.ZERO
var _drag_last_pos := Vector2.ZERO
var _drag_max_distance := 0.0
var _drag_press_index := -1
var _drag_press_on_action := false


func _ready() -> void:
	AudioManager.play_menu_music(_card_biome_id(_current_index))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_bg_viewport = SubViewport.new()
	_bg_viewport.name = "BgViewport"
	_bg_viewport.size = Vector2i(180, 320)
	_bg_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_bg_viewport.transparent_bg = false
	add_child(_bg_viewport)

	_bg_tex = TextureRect.new()
	_bg_tex.name = "BgImage"
	_bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_viewport.add_child(_bg_tex)

	_bg_blurred = TextureRect.new()
	_bg_blurred.name = "BgBlurred"
	_bg_blurred.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_blurred.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_blurred.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_blurred.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_blurred.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bg_blurred.texture = _bg_viewport.get_texture()
	var blur_shader := Shader.new()
	blur_shader.code = BLUR_SHADER_CODE
	var blur_material := ShaderMaterial.new()
	blur_material.shader = blur_shader
	_bg_blurred.material = blur_material
	add_child(_bg_blurred)

	_bg_rect = ColorRect.new()
	_bg_rect.name = "Background"
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_rect.color = _biome_tint_overlay(0)
	add_child(_bg_rect)

	var safe := UiTheme.get_safe_insets(get_viewport())
	_safe_top = float(safe.get("top", 32))
	_safe_bottom = float(safe.get("bottom", 32))
	_safe_left = float(safe.get("left", 24))
	_safe_right = float(safe.get("right", 24))

	_deck_stage = Control.new()
	_deck_stage.name = "DeckStage"
	_deck_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_deck_stage.clip_contents = true
	_deck_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_deck_stage.gui_input.connect(_on_deck_gui_input)
	add_child(_deck_stage)

	_cards.clear()
	for i in range(BIOMES.size()):
		var card: Control = _build_biome_card(BIOMES[i], i)
		_deck_stage.add_child(card)
		_cards.append(card)

	_build_top_bar()
	_build_dots()
	call_deferred("_refresh_layout")


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_refresh_layout()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _drag_active:
			_cancel_deck_drag()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back_pressed()


func _build_top_bar() -> void:
	_top_bar = HBoxContainer.new()
	_top_bar.name = "TopBar"
	_top_bar.add_theme_constant_override("separation", 12)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top_bar)

	var back_btn := Button.new()
	back_btn.name = "BackButton"
	back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.style_back_button(back_btn, 144.0, 1)
	back_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	back_btn.pressed.connect(_on_back_pressed)
	_top_bar.add_child(back_btn)


func _make_texture_style(path: String, modulate: Color = Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = UiTheme.load_tex(path)
	sb.texture_margin_left = 0.0
	sb.texture_margin_top = 0.0
	sb.texture_margin_right = 0.0
	sb.texture_margin_bottom = 0.0
	sb.modulate_color = modulate
	return sb


func _build_biome_card(biome: Dictionary, index: int) -> Control:
	var card := Control.new()
	card.name = "BiomeCard_%d" % int(biome.get("id", index + 1))
	card.custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)
	card.size = Vector2(CARD_WIDTH, CARD_HEIGHT)
	card.pivot_offset = Vector2(CARD_WIDTH * 0.5, CARD_HEIGHT * 0.5)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.gui_input.connect(_on_control_gui_input.bind(card))

	# 1) Arch window content clipped behind the transparent arch cutout of card_frame.webp.
	var arch_content := Control.new()
	arch_content.name = "ArchContent"
	arch_content.clip_contents = true
	arch_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arch_content.anchor_left = 0.125
	arch_content.anchor_top = 0.205
	arch_content.anchor_right = 0.875
	arch_content.anchor_bottom = 0.840
	arch_content.offset_left = 0.0
	arch_content.offset_top = 0.0
	arch_content.offset_right = 0.0
	arch_content.offset_bottom = 0.0
	card.add_child(arch_content)

	var art := TextureRect.new()
	art.name = "BiomeArt"
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.texture = UiTheme.load_tex(str(biome.get("card_texture", "")))
	arch_content.add_child(art)

	# Lock overlay sits inside the arch window so the parchment frame stays crisp and bright.
	_add_lock_overlay(arch_content, biome)

	# 2) Parchment card frame with transparent arched wooden window.
	var frame := TextureRect.new()
	frame.name = "CardFrame"
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.texture = UiTheme.load_tex(CARD_FRAME_TEXTURE)
	card.add_child(frame)

	# 3) Top header inside the upper parchment area above the floral divider.
	_build_card_header(card, biome)

	# 4) Progress strip below the arch window (stars left, level/locked pill right).
	_build_progress_bar(card, biome)

	# 5) Action button anchored near the bottom border of the card.
	_build_card_action(card, biome)

	return card


func _add_lock_overlay(parent: Control, biome: Dictionary) -> void:
	var lock_overlay := Control.new()
	lock_overlay.name = "LockOverlay"
	lock_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lock_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var biome_id := int(biome.get("id", 1))
	if _is_biome_unlocked(biome_id):
		lock_overlay.visible = false
		parent.add_child(lock_overlay)
		return

	lock_overlay.visible = true

	var dim := ColorRect.new()
	dim.name = "LockDim"
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.06, 0.05, 0.04, 0.42)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_overlay.add_child(dim)

	var lock_center := CenterContainer.new()
	lock_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lock_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_overlay.add_child(lock_center)

	var lock_box := VBoxContainer.new()
	lock_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_box.add_theme_constant_override("separation", 14)
	lock_center.add_child(lock_box)

	var lock_icon := UiTheme.make_icon_rect("lock", 96)
	lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lock_box.add_child(lock_icon)

	var prev_name := str(biome.get("prev_name", ""))
	var prev_id := int(biome.get("prev_biome_id", 0))
	var threshold := int(biome.get("unlock_threshold", 250))
	var prev_stars := _get_biome_stars(prev_id)

	var lock_badge := PanelContainer.new()
	lock_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color(0.10, 0.07, 0.04, 0.78)
	pill.set_corner_radius_all(18)
	pill.set_border_width_all(0)
	pill.content_margin_left = 18.0
	pill.content_margin_right = 18.0
	pill.content_margin_top = 8.0
	pill.content_margin_bottom = 8.0
	lock_badge.add_theme_stylebox_override("panel", pill)
	lock_box.add_child(lock_badge)

	var lock_hbox := HBoxContainer.new()
	lock_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_hbox.add_theme_constant_override("separation", 8)
	lock_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	lock_badge.add_child(lock_hbox)

	var star_icon := UiTheme.make_icon_rect("star_full", 26)
	star_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	star_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_hbox.add_child(star_icon)

	var lock_text := Label.new()
	lock_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_text.text = "Звёзды %s: %d / %d" % [prev_name, prev_stars, threshold]
	UiTheme.style_label(lock_text, 26, UiTheme.COL_TEXT_CREAM)
	lock_hbox.add_child(lock_text)

	parent.add_child(lock_overlay)


func _build_card_header(parent: Control, biome: Dictionary) -> void:
	var header := VBoxContainer.new()
	header.name = "Header"
	header.anchor_left = 0.14
	header.anchor_top = 0.042
	header.anchor_right = 0.86
	header.anchor_bottom = 0.158
	header.offset_left = 0.0
	header.offset_top = 0.0
	header.offset_right = 0.0
	header.offset_bottom = 0.0
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 2)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(header)

	var title := Label.new()
	title.text = str(biome.get("title", ""))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title_font := UiTheme.get_title_font()
	if title_font != null:
		title.add_theme_font_override("font", title_font)
	UiTheme.style_label(title, 62, Color(0.27, 0.16, 0.08, 1.0))
	header.add_child(title)

	var subtitle := Label.new()
	subtitle.text = str(biome.get("subtitle", ""))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(subtitle, 30, Color(0.35, 0.23, 0.13, 0.96))
	header.add_child(subtitle)


func _build_progress_bar(parent: Control, biome: Dictionary) -> void:
	var bar := PanelContainer.new()
	bar.name = "ProgressBar"
	bar.anchor_left = 0.118
	bar.anchor_top = 0.852
	bar.anchor_right = 0.880
	bar.anchor_bottom = 0.891
	bar.offset_left = 0.0
	bar.offset_top = 0.0
	bar.offset_right = 0.0
	bar.offset_bottom = 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = Color(0.93, 0.87, 0.74, 0.96)
	bar_style.border_color = Color(0.73, 0.63, 0.48, 0.92)
	bar_style.border_width_top = 6
	bar_style.border_width_left = 4
	bar_style.border_width_right = 4
	bar_style.border_width_bottom = 1
	bar_style.border_blend = true
	bar_style.set_corner_radius_all(18)
	bar_style.shadow_color = Color(1.0, 0.98, 0.92, 0.85)
	bar_style.shadow_size = 2
	bar_style.shadow_offset = Vector2(0.0, 2.0)
	bar_style.content_margin_left = 20.0
	bar_style.content_margin_right = 14.0
	bar_style.content_margin_top = 6.0
	bar_style.content_margin_bottom = 6.0
	bar.add_theme_stylebox_override("panel", bar_style)
	parent.add_child(bar)

	var row := HBoxContainer.new()
	row.name = "ProgressRow"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	bar.add_child(row)

	var biome_id := int(biome.get("id", 1))
	var stars := _get_biome_stars(biome_id)
	var max_stars := int(biome.get("max_stars_preview", 0))

	var star_icon := UiTheme.make_icon_rect("star_full", 38)
	star_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(star_icon)

	var stars_label := Label.new()
	stars_label.text = "%d / %d" % [stars, max_stars]
	stars_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stars_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stars_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bold_font := UiTheme.get_button_font()
	if bold_font != null:
		stars_label.add_theme_font_override("font", bold_font)
	UiTheme.style_label(stars_label, 32, Color(0.27, 0.16, 0.08, 1.0))
	row.add_child(stars_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)

	var pill := PanelContainer.new()
	pill.name = "StatusPill"
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill_flat := StyleBoxFlat.new()
	pill_flat.bg_color = Color(0.99, 0.95, 0.87, 0.98)
	pill_flat.border_color = Color(0.76, 0.66, 0.50, 0.90)
	pill_flat.set_border_width_all(2)
	pill_flat.set_corner_radius_all(14)
	pill_flat.shadow_color = Color(0.55, 0.45, 0.30, 0.22)
	pill_flat.shadow_size = 3
	pill_flat.shadow_offset = Vector2(0.0, 2.0)
	pill_flat.content_margin_left = 18.0
	pill_flat.content_margin_right = 18.0
	pill_flat.content_margin_top = 5.0
	pill_flat.content_margin_bottom = 5.0
	pill.add_theme_stylebox_override("panel", pill_flat)
	row.add_child(pill)

	var pill_row := HBoxContainer.new()
	pill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pill_row.add_theme_constant_override("separation", 8)
	pill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(pill_row)

	var unlocked := _is_biome_unlocked(biome_id)
	var status_label := Label.new()
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bold_font != null:
		status_label.add_theme_font_override("font", bold_font)

	if unlocked:
		var prog := _get_biome_level_progress(biome_id)
		status_label.text = "Ур. %d / %d" % [int(prog["current"]), int(prog["total"])]
		UiTheme.style_label(status_label, 26, Color(0.28, 0.17, 0.08, 1.0))
		pill_row.add_child(status_label)
	else:
		var mini_lock := TextureRect.new()
		mini_lock.texture = UiTheme.load_tex(LOCK_MINI_TEXTURE)
		mini_lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mini_lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mini_lock.custom_minimum_size = Vector2(22.0, 26.0)
		mini_lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mini_lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill_row.add_child(mini_lock)
		status_label.text = "Закрыто"
		UiTheme.style_label(status_label, 26, Color(0.32, 0.21, 0.12, 1.0))
		pill_row.add_child(status_label)


func _build_card_action(parent: Control, biome: Dictionary) -> void:
	var action_center := CenterContainer.new()
	action_center.name = "ActionBox"
	action_center.anchor_left = 0.0
	action_center.anchor_top = 0.903
	action_center.anchor_right = 1.0
	action_center.anchor_bottom = 0.990
	action_center.offset_left = 0.0
	action_center.offset_top = 0.0
	action_center.offset_right = 0.0
	action_center.offset_bottom = 0.0
	action_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(action_center)

	var biome_id := int(biome.get("id", 1))
	var unlocked := _is_biome_unlocked(biome_id)
	var content_ready := _is_biome_content_ready(biome_id)
	var action_btn := Button.new()
	action_btn.name = "ActionButton"
	action_btn.set_meta("biome_id", biome_id)
	action_btn.set_meta("content_ready", content_ready)

	if unlocked and content_ready:
		action_btn.text = "Открыть"
		action_btn.custom_minimum_size = Vector2(500.0, 152.0)
		UiTheme.style_button(action_btn, true, 44, biome_id)
		action_btn.disabled = false
		action_btn.focus_mode = Control.FOCUS_ALL
		action_btn.mouse_filter = Control.MOUSE_FILTER_STOP
		var focus_style := StyleBoxFlat.new()
		focus_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		focus_style.set_corner_radius_all(24)
		focus_style.set_border_width_all(4)
		focus_style.border_color = UiTheme.COL_GOLD
		action_btn.add_theme_stylebox_override("focus", focus_style)
	elif unlocked:
		action_btn.text = "Скоро"
		action_btn.custom_minimum_size = Vector2(500.0, 152.0)
		_style_biome_action_button(action_btn, BTN_WOOD_TEXTURE, 44)
		action_btn.disabled = true
		action_btn.focus_mode = Control.FOCUS_NONE
		action_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		action_btn.text = "Закрыто"
		action_btn.custom_minimum_size = Vector2(500.0, 152.0)
		_style_biome_action_button(action_btn, BTN_LOCKED_TEXTURE, 44)
		action_btn.disabled = true
		action_btn.focus_mode = Control.FOCUS_NONE
		action_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE

	action_btn.gui_input.connect(_on_control_gui_input.bind(action_btn))
	action_center.add_child(action_btn)


func _style_biome_action_button(btn: Button, tex_path: String, font_size: int) -> void:
	var sb := _make_texture_style(tex_path)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("disabled", sb)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var bf := UiTheme.get_button_font()
	if bf != null:
		btn.add_theme_font_override("font", bf)
	var text_col := Color(0.99, 0.95, 0.86, 0.96)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_disabled_color", text_col)
	btn.add_theme_color_override("font_outline_color", Color(0.20, 0.12, 0.05, 0.92))
	btn.add_theme_constant_override("outline_size", 4)
	btn.add_theme_font_size_override("font_size", font_size)


func _build_dots() -> void:
	_dots_box = HBoxContainer.new()
	_dots_box.name = "Dots"
	_dots_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots_box.add_theme_constant_override("separation", 14)
	_dots_box.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_dots_box)

	_dots.clear()
	for i in range(BIOMES.size()):
		var dot := PanelContainer.new()
		dot.name = "BiomeDot_%d" % i
		dot.custom_minimum_size = Vector2(10.0, 10.0)
		dot.mouse_filter = Control.MOUSE_FILTER_STOP
		dot.gui_input.connect(_on_dot_gui_input.bind(i))
		_dots_box.add_child(dot)
		_dots.append(dot)

	_refresh_dots()


func _refresh_layout() -> void:
	_snap_to_index(_current_index, false)
	_refresh_dots()
	_apply_background_for_index(_current_index, false)
	_position_header_and_dots()


func _position_header_and_dots() -> void:
	var metrics := _card_layout_metrics()
	var view_w := float(metrics.get("view_w", _view_size().x))
	var view_h := float(metrics.get("view_h", _view_size().y))
	var card_y := float(metrics.get("card_y", _safe_top + 148.0))
	var card_h := float(metrics.get("card_h", CARD_HEIGHT))

	if _top_bar != null:
		_top_bar.position = Vector2(_safe_left, _safe_top)
		_top_bar.size = Vector2(maxf(1.0, view_w - _safe_left - _safe_right), 144.0)

	if _dots_box != null:
		var dots_y := card_y + card_h + 26.0
		var max_y := view_h - _safe_bottom - 24.0
		_dots_box.position = Vector2(0.0, minf(dots_y, max_y))
		_dots_box.size = Vector2(view_w, 12.0)


func _view_size() -> Vector2:
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0:
		viewport_size.x = 1080.0
	if viewport_size.y <= 0.0:
		viewport_size.y = 1920.0
	return viewport_size


func _card_layout_metrics() -> Dictionary:
	var view := _view_size()
	var view_w := view.x
	var view_h := view.y
	var avail_top := _safe_top + 148.0
	var avail_bottom := view_h - _safe_bottom - 56.0
	var avail_h := maxf(1200.0, avail_bottom - avail_top)
	var card_h := clampf(avail_h * 0.94, CARD_HEIGHT, 1920.0)
	var card_w := minf(view_w - 96.0, 960.0)
	var card_y := avail_top + (avail_h - card_h) * 0.45
	return {
		"view_w": view_w,
		"view_h": view_h,
		"card_w": card_w,
		"card_h": card_h,
		"card_y": card_y,
	}


func _snap_to_index(index: int, animate: bool = true) -> void:
	_reset_drag_state()
	if _cards.is_empty():
		return
	var clamped := clampi(index, 0, BIOMES.size() - 1)
	var changed := clamped != _current_index
	_current_index = clamped
	_refresh_deck(animate)
	_refresh_dots()
	if changed:
		_vibrate_light()
		_apply_background_for_index(_current_index, true)
	elif not animate:
		_apply_background_for_index(_current_index, false)
	AudioManager.play_menu_music(_card_biome_id(_current_index))


func _refresh_deck(animate: bool = true) -> void:
	if _cards.is_empty():
		return

	var metrics := _card_layout_metrics()
	var view_w := float(metrics.get("view_w", _view_size().x))
	var card_w := float(metrics.get("card_w", CARD_WIDTH))
	var card_h := float(metrics.get("card_h", CARD_HEIGHT))
	var card_y := float(metrics.get("card_y", _safe_top + 96.0))
	var center_x := (view_w - card_w) * 0.5
	var base_pos := Vector2(center_x, card_y)
	var card_count := _cards.size()

	for idx in range(card_count):
		var card: Control = _cards[idx]
		card.custom_minimum_size = Vector2(card_w, card_h)
		card.size = Vector2(card_w, card_h)
		card.pivot_offset = Vector2(card_w * 0.5, card_h * 0.5)
		var offset := idx - _current_index
		var target_pos := base_pos
		var target_scale := Vector2.ONE
		var target_mod := Color.WHITE
		var target_z := 0

		if offset == 0:
			target_z = 10
			card.mouse_filter = Control.MOUSE_FILTER_STOP
			_set_card_mouse_filters(card, true)
		elif offset == 1:
			target_pos = Vector2(center_x + 150.0, base_pos.y)
			target_scale = Vector2(0.88, 0.88)
			target_z = 6
			target_mod = Color(0.46, 0.46, 0.50, 1.0)
			card.mouse_filter = Control.MOUSE_FILTER_STOP
			_set_card_mouse_filters(card, false)
		elif offset == -1:
			target_pos = Vector2(center_x - 150.0, base_pos.y)
			target_scale = Vector2(0.88, 0.88)
			target_z = 6
			target_mod = Color(0.46, 0.46, 0.50, 1.0)
			card.mouse_filter = Control.MOUSE_FILTER_STOP
			_set_card_mouse_filters(card, false)
		elif offset == 2:
			target_pos = Vector2(center_x + 220.0, base_pos.y)
			target_scale = Vector2(0.78, 0.78)
			target_z = 3
			target_mod = Color(0.30, 0.30, 0.34, 0.90)
			card.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_set_card_mouse_filters(card, false)
		else:
			target_mod.a = 0.0
			card.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_set_card_mouse_filters(card, false)

		card.z_index = target_z
		_animate_card(card, target_pos, target_scale, target_mod, animate)

	_reorder_deck_cards()


func _deck_card_priority(offset: int) -> int:
	if offset == 0:
		return 100
	if offset == 1 or offset == -1:
		return 80
	if offset == 2 or offset == -2:
		return 60
	return 0


func _reorder_deck_cards() -> void:
	if _deck_stage == null:
		return

	var ordered_cards: Array[Control] = []
	for wanted_priority in [0, 60, 80, 100]:
		for card in _cards:
			var original_idx: int = _cards.find(card)
			var offset: int = original_idx - _current_index
			if _deck_card_priority(offset) == wanted_priority:
				ordered_cards.append(card)

	for card in ordered_cards:
		card.move_to_front()


func _animate_card(card: Control, target_pos: Vector2, target_scale: Vector2, target_mod: Color, animate: bool) -> void:
	_kill_card_tween(card)
	if not animate or not is_inside_tree():
		card.position = target_pos
		card.scale = target_scale
		card.modulate = target_mod
		return

	var tween := create_tween()
	_card_tweens[card] = tween
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_parallel(true)
	tween.tween_property(card, "position", target_pos, TRANSITION_TIME)
	tween.tween_property(card, "scale", target_scale, TRANSITION_TIME)
	tween.tween_property(card, "modulate", target_mod, TRANSITION_TIME)


func _kill_card_tween(card: Control) -> void:
	if _card_tweens.has(card):
		var old_tween: Tween = _card_tweens[card]
		if old_tween != null and old_tween.is_valid():
			old_tween.kill()
		_card_tweens.erase(card)


func _card_biome_id(card_index: int) -> int:
	if BIOMES.is_empty():
		return 1
	var safe_index := clampi(card_index, 0, BIOMES.size() - 1)
	return int(BIOMES[safe_index].get("id", safe_index + 1))


func _find_action_button(card: Control) -> Button:
	for child_node in card.find_children("*", "Button", true, false):
		var button := child_node as Button
		if button != null and button.name == "ActionButton":
			return button
	return null


func _set_card_mouse_filters(card: Control, is_active_card: bool) -> void:
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	for child_node in card.find_children("*", "Control", true, false):
		var control := child_node as Control
		if control == null:
			continue
		if control is Button:
			var button := control as Button
			if button.name == "ActionButton":
				var action_available: bool = is_active_card and _is_action_button_available(button)
				if action_available:
					button.disabled = false
					button.focus_mode = Control.FOCUS_ALL
					button.mouse_filter = Control.MOUSE_FILTER_STOP
				else:
					button.focus_mode = Control.FOCUS_NONE
					button.mouse_filter = Control.MOUSE_FILTER_IGNORE
			else:
				button.focus_mode = Control.FOCUS_NONE
				button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		else:
			control.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _refresh_dots() -> void:
	for i in range(_dots.size()):
		var dot := _dots[i]
		var is_active := i == _current_index
		var style := StyleBoxFlat.new()
		style.bg_color = UiTheme.COL_GOLD if is_active else Color(0.92, 0.86, 0.74, 0.55)
		style.set_border_width_all(0)
		style.set_corner_radius_all(999)
		style.shadow_size = 0
		dot.add_theme_stylebox_override("panel", style)
		var target_size := Vector2(28.0, 10.0) if is_active else Vector2(10.0, 10.0)
		dot.custom_minimum_size = target_size
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _apply_background_for_index(index: int, animate: bool) -> void:
	if _bg_rect == null:
		return
	if _bg_tex != null:
		_bg_tex.texture = UiTheme.load_tex(str(BIOMES[clampi(index, 0, BIOMES.size() - 1)].get("card_texture", "")))
	var target_color := _biome_tint_overlay(index)
	if animate and is_inside_tree():
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_CUBIC)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(_bg_rect, "color", target_color, 0.28)
	else:
		_bg_rect.color = target_color


func _biome_color(index: int) -> Color:
	var safe_index := clampi(index, 0, BIOMES.size() - 1)
	return BIOMES[safe_index].get("bg_color", Color(0.4, 0.6, 0.8, 1.0))


func _biome_tint_overlay(index: int) -> Color:
	var base: Color = _biome_color(index)
	var darkened := base.darkened(0.28)
	darkened.a = 0.30
	return darkened


func _on_dot_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_snap_to_index(index, true)
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_snap_to_index(index, true)


func _on_back_pressed() -> void:
	_vibrate_light()
	if ResourceLoader.exists(MAIN_MENU_PATH):
		UiTheme.transition_to_scene(get_tree(), MAIN_MENU_PATH)
	elif _status_label:
		_status_label.text = "Не удалось открыть главное меню."


func _on_open_biome_pressed(biome_id: int) -> void:
	_vibrate_light()
	if "selected_biome_id" in GameManager:
		GameManager.selected_biome_id = biome_id
	if ResourceLoader.exists(WORLD_MAP_PATH):
		UiTheme.transition_to_scene(get_tree(), WORLD_MAP_PATH)
	else:
		if _status_label:
			_status_label.text = "Не удалось открыть карту биома %d." % biome_id


func _reset_drag_state() -> void:
	_drag_active = false
	_drag_pointer_id = -2
	_drag_start_pos = Vector2.ZERO
	_drag_last_pos = Vector2.ZERO
	_drag_max_distance = 0.0
	_drag_press_index = -1
	_drag_press_on_action = false


func _cancel_deck_drag() -> void:
	var was_dragging := _drag_active
	_reset_drag_state()
	if not was_dragging:
		return
	_snap_to_index(_current_index, true)


func _is_deck_pointer_event(event: InputEvent) -> bool:
	return event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch or event is InputEventScreenDrag


func _is_action_button_activation_event(event: InputEvent, source: Control) -> bool:
	if not _is_active_action_button(source):
		return false
	if not event.is_action_pressed("ui_accept"):
		return false
	if event.is_echo():
		return false
	return true


func _on_deck_gui_input(event: InputEvent) -> void:
	if _deck_stage == null or not _is_deck_pointer_event(event):
		return
	_handle_deck_gui_event(event, _to_deck_local(event, _deck_stage))


func _on_control_gui_input(event: InputEvent, source: Control) -> void:
	if _deck_stage == null or source == null or not is_instance_valid(source):
		return
	if _is_action_button_activation_event(event, source):
		if source is Control:
			(source as Control).accept_event()
		_on_open_biome_pressed(_card_biome_id(_current_index))
		return
	if not _is_deck_pointer_event(event):
		return
	_handle_deck_gui_event(event, _to_deck_local(event, source))


func _to_deck_local(event: InputEvent, source: Control) -> Vector2:
	var event_pos := Vector2.ZERO
	var has_pos := false
	if event is InputEventMouseButton:
		event_pos = (event as InputEventMouseButton).position
		has_pos = true
	elif event is InputEventMouseMotion:
		event_pos = (event as InputEventMouseMotion).position
		has_pos = true
	elif event is InputEventScreenTouch:
		event_pos = (event as InputEventScreenTouch).position
		has_pos = true
	elif event is InputEventScreenDrag:
		event_pos = (event as InputEventScreenDrag).position
		has_pos = true
	if not has_pos:
		return Vector2.ZERO
	var global_pos: Vector2 = source.get_global_transform_with_canvas() * event_pos
	return _deck_stage.get_global_transform_with_canvas().affine_inverse() * global_pos


func _global_to_control_local(control: Control, global_pos: Vector2) -> Vector2:
	return control.get_global_transform_with_canvas().affine_inverse() * global_pos


func _is_point_inside_control(control: Control, global_pos: Vector2) -> bool:
	if control == null or not is_instance_valid(control):
		return false
	var local_pos := _global_to_control_local(control, global_pos)
	return Rect2(Vector2.ZERO, control.size).has_point(local_pos)


func _is_active_action_button(source: Control) -> bool:
	if source == null or not (source is Button):
		return false
	var button := source as Button
	if button.name != "ActionButton" or button.disabled:
		return false
	if _cards.is_empty() or _current_index < 0 or _current_index >= _cards.size():
		return false
	var active_button := _find_action_button(_cards[_current_index])
	return active_button == button and _is_action_button_available(button)


func _handle_deck_gui_event(event: InputEvent, local_pos: Vector2) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		var pointer_id := -1
		if mb.pressed:
			if _drag_active:
				if _drag_pointer_id == pointer_id:
					_cancel_deck_drag()
				else:
					return
			_deck_drag_start(local_pos, pointer_id, mb)
		else:
			if not _drag_active or _drag_pointer_id != pointer_id:
				return
			_deck_drag_end(local_pos)
		return

	if event is InputEventMouseMotion:
		var mouse_motion := event as InputEventMouseMotion
		if not _drag_active or _drag_pointer_id != -1:
			return
		if (mouse_motion.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_cancel_deck_drag()
			return
		_deck_drag_move(local_pos)
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var pointer_id := touch.index
		if touch.pressed and not touch.canceled:
			if _drag_active:
				if _drag_pointer_id == pointer_id:
					_cancel_deck_drag()
				else:
					return
			_deck_drag_start(local_pos, pointer_id, touch)
		else:
			if not _drag_active or _drag_pointer_id != pointer_id:
				return
			if touch.canceled:
				_cancel_deck_drag()
			else:
				_deck_drag_end(local_pos)
		return

	if event is InputEventScreenDrag:
		var screen_drag := event as InputEventScreenDrag
		if not _drag_active or _drag_pointer_id != screen_drag.index:
			return
		_deck_drag_move(local_pos)


func _deck_drag_start(local_pos: Vector2, pointer_id: int, event: InputEvent) -> void:
	_reset_drag_state()
	_drag_active = true
	_drag_pointer_id = pointer_id
	_drag_start_pos = local_pos
	_drag_last_pos = local_pos
	_drag_max_distance = 0.0
	_drag_press_index = _hit_card_index_at(local_pos)
	_drag_press_on_action = _is_press_on_active_action(event, local_pos)
	if _cards.size() > _current_index:
		_kill_card_tween(_cards[_current_index])


func _is_press_on_active_action(_event: InputEvent, local_pos: Vector2) -> bool:
	if _cards.is_empty() or _current_index < 0 or _current_index >= _cards.size():
		return false
	var active_button := _find_action_button(_cards[_current_index])
	if active_button == null or active_button.disabled:
		return false
	if not _is_action_button_available(active_button):
		return false
	var global_pos := _deck_stage.get_global_transform_with_canvas() * local_pos
	return _is_point_inside_control(active_button, global_pos)


func _is_release_on_active_action(local_pos: Vector2) -> bool:
	return _is_press_on_active_action(null, local_pos)


func _deck_drag_move(local_pos: Vector2) -> void:
	if not _drag_active:
		return
	var dx := local_pos.x - _drag_last_pos.x
	_drag_last_pos = local_pos
	var total_offset := local_pos - _drag_start_pos
	_drag_max_distance = maxf(_drag_max_distance, total_offset.length())
	if _cards.size() > _current_index:
		var active_card := _cards[_current_index]
		var active_pos := active_card.position
		active_pos.x += dx * 0.25
		active_card.position = active_pos


func _deck_drag_end(local_pos: Vector2) -> void:
	var was_dragging := _drag_active
	var press_index := -1
	var press_on_action := false
	var drag_offset := Vector2.ZERO
	var max_distance := 0.0

	if was_dragging:
		drag_offset = local_pos - _drag_start_pos
		max_distance = maxf(_drag_max_distance, drag_offset.length())
		press_index = _drag_press_index
		press_on_action = _drag_press_on_action

	_reset_drag_state()
	if not was_dragging:
		return

	var is_tap := max_distance < 10.0
	var is_horizontal_swipe := absf(drag_offset.x) > SWIPE_THRESHOLD and absf(drag_offset.x) >= absf(drag_offset.y)

	if is_horizontal_swipe:
		if drag_offset.x < 0.0:
			_snap_to_index(_current_index + 1, true)
		else:
			_snap_to_index(_current_index - 1, true)
		return

	if is_tap:
		if press_index == _current_index + 1:
			_snap_to_index(_current_index + 1, true)
			return
		if press_index == _current_index - 1:
			_snap_to_index(_current_index - 1, true)
			return
		if press_on_action and press_index == _current_index and _is_release_on_active_action(local_pos):
			_on_open_biome_pressed(_card_biome_id(_current_index))
			return

	_snap_to_index(_current_index, true)


func _hit_card_index_at(local_pos: Vector2) -> int:
	if _deck_stage == null:
		return -1

	var global_pos := _deck_stage.get_global_transform_with_canvas() * local_pos
	var checked_indices: Array[int] = []
	var check_order: Array[int] = [0, 1, -1, 2, -2]

	for wanted_offset in check_order:
		var idx: int = _current_index + wanted_offset
		if idx < 0 or idx >= _cards.size():
			continue
		checked_indices.append(idx)
		var card := _cards[idx]
		if card.modulate.a <= 0.01:
			continue
		if _is_point_inside_control(card, global_pos):
			return idx

	for idx in range(_cards.size()):
		if checked_indices.has(idx):
			continue
		var card := _cards[idx]
		if card.modulate.a <= 0.01:
			continue
		if _is_point_inside_control(card, global_pos):
			return idx

	return -1


func _is_biome_content_ready(biome_id: int) -> bool:
	if biome_id == 1:
		return true
	var probe_path := "res://data/levels/biome_%d/level_001.json" % biome_id
	return ResourceLoader.exists(probe_path)


func _is_action_button_available(button: Button) -> bool:
	if button == null or not is_instance_valid(button):
		return false
	var biome_id := int(button.get_meta("biome_id", 0))
	if biome_id <= 0:
		return false
	if not _is_biome_unlocked(biome_id):
		return false
	return _is_biome_content_ready(biome_id)


func _is_biome_unlocked(biome_id: int) -> bool:
	if GameManager.has_method("is_biome_unlocked"):
		return bool(GameManager.is_biome_unlocked(biome_id))
	if biome_id <= 1:
		return true
	var prev_id := biome_id - 1
	var stars := _get_biome_stars(prev_id)
	return stars >= 250


func _get_biome_stars(biome_id: int) -> int:
	if biome_id <= 0:
		return 0
	if GameManager.has_method("get_biome_stars"):
		return int(GameManager.get_biome_stars(biome_id))
	return 0


func _get_biome_level_progress(biome_id: int) -> Dictionary:
	var total := 200 if biome_id == 1 else 0
	if biome_id != 1:
		for level_id in range(1, 26):
			var path := "res://data/levels/biome_%d/level_%03d.json" % [biome_id, level_id]
			if ResourceLoader.exists(path):
				total += 1
			else:
				break
	if total <= 0:
		return { "current": 0, "total": 0 }
	var current := 1
	if GameManager.has_method("get_level_stars"):
		for level_id in range(1, total + 1):
			var stars := int(GameManager.get_level_stars(biome_id, level_id))
			var unlocked := (level_id == 1) or (int(GameManager.get_level_stars(biome_id, level_id - 1)) > 0)
			if unlocked:
				current = level_id
				if stars == 0:
					break
	return { "current": current, "total": total }


func _vibrate_light() -> void:
	if SettingsManager and SettingsManager.has_method("vibrate_light"):
		SettingsManager.vibrate_light()
