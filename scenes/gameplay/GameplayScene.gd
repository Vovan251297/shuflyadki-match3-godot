extends Control

const WORLD_MAP_PATH := "res://scenes/world_map/WorldMap.tscn"
const EXTRA_MOVES_COST := 60
const EXTRA_MOVES_COUNT := 5
const BOSS_INTERVAL := 25

var _biome_id: int = 1
var _level_id: int = 1
var _is_test_level: bool = false
var _current_test_path: String = ""

var _model: BoardModel
var _board_view: BoardView
var _board_area: Control
var _bg_tex: TextureRect

var _title_label: Label
var _goals_container: HBoxContainer
var _goal_chips: Dictionary = {}
var _fly_layer: Control
var _moves_circle: TextureRect
var _moves_label: Label
var _score_label: Label

var _tool_hint_label: Label
var _hammer_button: Button
var _glove_button: Button
var _cancel_tool_button: Button
var _booster_views: Dictionary = {}
var _super_menu_button: Button
var _super_menu_badge_bg: TextureRect
var _super_menu_badge_lbl: Label
var _super_menu_icon: TextureRect
var _super_popup: PanelContainer
var _super_popup_buttons: Dictionary = {}

var _pause_modal: Dictionary = {}
var _win_modal: Dictionary = {}
var _lose_modal: Dictionary = {}


func _ready() -> void:
	_biome_id = maxi(1, GameManager.selected_biome_id)
	_build_ui()
	_build_modals()

	GameManager.booster_count_changed.connect(_on_booster_count_changed)

	var biome_id := maxi(1, GameManager.selected_biome_id)
	var level_id := maxi(1, GameManager.selected_level_id)
	_start_regular_level(biome_id, level_id)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _super_popup != null and _super_popup.visible:
			_close_super_popup()
			_refresh_toolbar()
		elif _pause_modal.has("overlay") and (_pause_modal["overlay"] as Control).visible:
			_on_resume_pressed()
		elif _win_modal.has("overlay") and (_win_modal["overlay"] as Control).visible:
			_on_back_to_map_pressed()
		elif _lose_modal.has("overlay") and (_lose_modal["overlay"] as Control).visible:
			_on_back_to_map_pressed()
		elif _board_view != null and _board_view.active_tool != "":
			_on_cancel_tool_pressed()
		else:
			_on_pause_pressed()


func _build_ui() -> void:
	_bg_tex = TextureRect.new()
	_bg_tex.name = "BgImage"
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_tex)
	_bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg_tint := ColorRect.new()
	bg_tint.name = "BgTint"
	bg_tint.color = Color(0.08, 0.06, 0.04, 0.14)
	bg_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_tint)
	bg_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var safe := MarginContainer.new()
	safe.name = "SafeArea"
	add_child(safe)
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var insets := UiTheme.get_safe_insets(get_viewport())
	safe.add_theme_constant_override("margin_left", 24)
	safe.add_theme_constant_override("margin_right", 24)
	safe.add_theme_constant_override("margin_top", int(insets.get("top", 32)))
	safe.add_theme_constant_override("margin_bottom", int(insets.get("bottom", 32)))

	_fly_layer = Control.new()
	_fly_layer.name = "FlyOverlayLayer"
	_fly_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fly_layer)
	_fly_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	safe.add_child(vbox)

	_build_hud(vbox)
	_build_board_area(vbox)
	_build_toolbar(vbox)


func _make_hud_tex_style(path: String, modulate: Color = Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = UiTheme.load_tex(path)
	sb.texture_margin_left = 0.0
	sb.texture_margin_top = 0.0
	sb.texture_margin_right = 0.0
	sb.texture_margin_bottom = 0.0
	sb.modulate_color = modulate
	return sb


func _hud_tex_path(filename: String) -> String:
	if _biome_id == 2:
		return "res://assets/gameplay_hud/jungle/" + filename
	return "res://assets/gameplay_hud/" + filename


func _build_hud(parent: VBoxContainer) -> void:
	var hud_wrap := Control.new()
	hud_wrap.name = "HudWrap"
	hud_wrap.custom_minimum_size = Vector2(0.0, 296.0)
	hud_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(hud_wrap)

	var hud_panel := TextureRect.new()
	hud_panel.name = "HudPanel"
	hud_panel.texture = UiTheme.load_tex(_hud_tex_path("hud_panel.webp"))
	hud_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hud_panel.stretch_mode = TextureRect.STRETCH_SCALE
	hud_panel.anchor_left = 0.0
	hud_panel.anchor_top = 0.0
	hud_panel.anchor_right = 1.0
	hud_panel.anchor_bottom = 1.0
	hud_panel.offset_left = 0.0
	hud_panel.offset_top = 34.0
	hud_panel.offset_right = 0.0
	hud_panel.offset_bottom = 0.0
	hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_wrap.add_child(hud_panel)

	var hud_row := HBoxContainer.new()
	hud_row.name = "HudRow"
	hud_row.anchor_left = 0.0
	hud_row.anchor_top = 0.0
	hud_row.anchor_right = 1.0
	hud_row.anchor_bottom = 1.0
	hud_row.offset_left = 44.0
	hud_row.offset_top = 56.0
	hud_row.offset_right = -44.0
	hud_row.offset_bottom = -20.0
	hud_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hud_row.add_theme_constant_override("separation", 18)
	hud_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_wrap.add_child(hud_row)

	# Left: green circular moves counter
	var moves_holder := Control.new()
	moves_holder.name = "MovesHolder"
	moves_holder.custom_minimum_size = Vector2(168.0, 168.0)
	moves_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	moves_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_row.add_child(moves_holder)

	_moves_circle = TextureRect.new()
	_moves_circle.name = "MovesCircle"
	_moves_circle.texture = UiTheme.load_tex(_hud_tex_path("hud_moves_circle.webp"))
	_moves_circle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_moves_circle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_moves_circle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_moves_circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moves_holder.add_child(_moves_circle)

	_moves_label = Label.new()
	_moves_label.name = "MovesLabel"
	_moves_label.text = "0"
	_moves_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_moves_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_moves_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_moves_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_font := UiTheme.get_title_font()
	if title_font != null:
		_moves_label.add_theme_font_override("font", title_font)
	UiTheme.style_label(_moves_label, 62, Color(1.0, 0.98, 0.90, 1.0), 6, Color(0.14, 0.30, 0.10, 0.96))
	moves_holder.add_child(_moves_label)

	# Center: square goal slots
	_goals_container = HBoxContainer.new()
	_goals_container.name = "GoalsContainer"
	_goals_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goals_container.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_goals_container.alignment = BoxContainer.ALIGNMENT_CENTER
	_goals_container.add_theme_constant_override("separation", 18)
	_goals_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_row.add_child(_goals_container)

	# Right: wooden circular pause button
	var pause_slot := Control.new()
	pause_slot.name = "PauseSlot"
	pause_slot.custom_minimum_size = Vector2(168.0, 168.0)
	pause_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pause_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_row.add_child(pause_slot)

	var pause_btn := Button.new()
	pause_btn.name = "PauseButton"
	pause_btn.text = ""
	pause_btn.custom_minimum_size = Vector2(138.0, 138.0)
	pause_btn.size = Vector2(138.0, 138.0)
	pause_btn.position = Vector2(22.0, 15.0)
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var pause_path := _hud_tex_path("hud_pause_btn.webp")
	pause_btn.add_theme_stylebox_override("normal", _make_hud_tex_style(pause_path))
	pause_btn.add_theme_stylebox_override("hover", _make_hud_tex_style(pause_path, Color(1.06, 1.05, 1.02, 1.0)))
	pause_btn.add_theme_stylebox_override("pressed", _make_hud_tex_style(pause_path, Color(0.88, 0.85, 0.80, 1.0)))
	pause_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UiTheme.attach_press_juice(pause_btn)
	pause_btn.pressed.connect(_on_pause_pressed)
	pause_slot.add_child(pause_btn)

	# Top overlapping parchment ribbon with level title
	var ribbon_wrap := Control.new()
	ribbon_wrap.name = "HudRibbon"
	ribbon_wrap.anchor_left = 0.5
	ribbon_wrap.anchor_right = 0.5
	ribbon_wrap.anchor_top = 0.0
	ribbon_wrap.anchor_bottom = 0.0
	ribbon_wrap.offset_left = -220.0
	ribbon_wrap.offset_right = 220.0
	ribbon_wrap.offset_top = -2.0
	ribbon_wrap.offset_bottom = 102.0
	ribbon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_wrap.add_child(ribbon_wrap)

	var ribbon_bg := TextureRect.new()
	ribbon_bg.texture = UiTheme.load_tex(_hud_tex_path("hud_ribbon.webp"))
	ribbon_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ribbon_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ribbon_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ribbon_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon_wrap.add_child(ribbon_bg)

	_title_label = Label.new()
	_title_label.name = "TitleLabel"
	_title_label.anchor_left = 0.0
	_title_label.anchor_top = 0.0
	_title_label.anchor_right = 1.0
	_title_label.anchor_bottom = 1.0
	_title_label.offset_left = 0.0
	_title_label.offset_top = -14.0
	_title_label.offset_right = 0.0
	_title_label.offset_bottom = -14.0
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if title_font != null:
		_title_label.add_theme_font_override("font", title_font)
	UiTheme.style_label(_title_label, 34, Color(0.28, 0.16, 0.07, 1.0))
	ribbon_wrap.add_child(_title_label)

	_score_label = Label.new()
	_score_label.visible = false
	hud_wrap.add_child(_score_label)


func _build_board_area(parent: VBoxContainer) -> void:
	_board_area = Control.new()
	_board_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_area.custom_minimum_size = Vector2(0, 720)
	parent.add_child(_board_area)


func _make_booster_slot(booster_id: String, icon_name: String, label_text: String, on_pressed: Callable) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.name = "BoosterCol_%s" % booster_id
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var btn := Button.new()
	btn.name = "BoosterBtn_%s" % booster_id
	btn.text = ""
	btn.custom_minimum_size = Vector2(216.0, 216.0)
	btn.size = Vector2(216.0, 216.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UiTheme.attach_press_juice(btn)
	btn.pressed.connect(on_pressed)
	col.add_child(btn)

	var icon_center := CenterContainer.new()
	icon_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(icon_center)

	var icon_rect := TextureRect.new()
	icon_rect.texture = UiTheme.get_icon(icon_name)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.custom_minimum_size = Vector2(124.0, 124.0)
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_center.add_child(icon_rect)

	var badge := Control.new()
	badge.name = "CountBadge"
	badge.anchor_left = 1.0
	badge.anchor_top = 0.0
	badge.anchor_right = 1.0
	badge.anchor_bottom = 0.0
	badge.offset_left = -60.0
	badge.offset_top = -4.0
	badge.offset_right = 4.0
	badge.offset_bottom = 60.0
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(badge)

	var badge_bg := TextureRect.new()
	badge_bg.texture = UiTheme.load_tex(_hud_tex_path("badge_count_green.webp"))
	badge_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	badge_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(badge_bg)

	var badge_lbl := Label.new()
	badge_lbl.text = "0"
	badge_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_font := UiTheme.get_title_font()
	if title_font != null:
		badge_lbl.add_theme_font_override("font", title_font)
	UiTheme.style_label(badge_lbl, 30, Color(1.0, 0.98, 0.90, 1.0), 4, Color(0.18, 0.14, 0.08, 0.92))
	badge.add_child(badge_lbl)

	var caption := Label.new()
	caption.text = label_text
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var btn_font := UiTheme.get_button_font()
	if btn_font != null:
		caption.add_theme_font_override("font", btn_font)
	UiTheme.style_label(caption, 32, Color(1.0, 0.97, 0.88, 1.0), 5, Color(0.20, 0.12, 0.05, 0.96))
	col.add_child(caption)

	_booster_views[booster_id] = {
		"button": btn,
		"icon": icon_rect,
		"badge_bg": badge_bg,
		"badge_lbl": badge_lbl,
	}
	return col


func _build_toolbar(parent: VBoxContainer) -> void:
	var toolbar_box := VBoxContainer.new()
	toolbar_box.add_theme_constant_override("separation", 8)
	toolbar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(toolbar_box)

	var hint_row := HBoxContainer.new()
	hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hint_row.add_theme_constant_override("separation", 12)
	hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toolbar_box.add_child(hint_row)

	_tool_hint_label = Label.new()
	_tool_hint_label.text = ""
	_tool_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tool_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tool_hint_label.custom_minimum_size = Vector2(0, 36)
	_tool_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(_tool_hint_label, 24, UiTheme.COL_TEXT_CREAM, 4, UiTheme.COL_WOOD_BORDER)
	hint_row.add_child(_tool_hint_label)

	_cancel_tool_button = Button.new()
	_cancel_tool_button.text = "Отмена"
	_cancel_tool_button.custom_minimum_size = Vector2(160, 56)
	_cancel_tool_button.focus_mode = Control.FOCUS_NONE
	_cancel_tool_button.visible = false
	UiTheme.style_button(_cancel_tool_button, false, 22)
	_cancel_tool_button.pressed.connect(_on_cancel_tool_pressed)
	hint_row.add_child(_cancel_tool_button)

	var buttons_row := HBoxContainer.new()
	buttons_row.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons_row.add_theme_constant_override("separation", 36)
	buttons_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toolbar_box.add_child(buttons_row)

	buttons_row.add_child(_make_booster_slot("hammer", "hammer", "Молоток", _on_hammer_pressed))
	_hammer_button = _booster_views["hammer"]["button"] as Button

	buttons_row.add_child(_make_booster_slot("glove", "glove", "Перчатка", _on_glove_pressed))
	_glove_button = _booster_views["glove"]["button"] as Button

	# Third slot: super boosters menu
	var super_col := VBoxContainer.new()
	super_col.name = "BoosterCol_super_menu"
	super_col.alignment = BoxContainer.ALIGNMENT_CENTER
	super_col.add_theme_constant_override("separation", 6)
	super_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons_row.add_child(super_col)

	var super_holder := Control.new()
	super_holder.name = "SuperHolder"
	super_holder.custom_minimum_size = Vector2(216.0, 216.0)
	super_holder.size = Vector2(216.0, 216.0)
	super_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	super_col.add_child(super_holder)

	_super_menu_button = Button.new()
	_super_menu_button.name = "SuperMenuButton"
	_super_menu_button.text = ""
	_super_menu_button.custom_minimum_size = Vector2(216.0, 216.0)
	_super_menu_button.size = Vector2(216.0, 216.0)
	_super_menu_button.focus_mode = Control.FOCUS_NONE
	_super_menu_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_super_menu_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UiTheme.attach_press_juice(_super_menu_button)
	_super_menu_button.pressed.connect(_on_super_menu_pressed)
	super_holder.add_child(_super_menu_button)

	var super_icon_center := CenterContainer.new()
	super_icon_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	super_icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_super_menu_button.add_child(super_icon_center)

	_super_menu_icon = TextureRect.new()
	_super_menu_icon.texture = UiTheme.get_icon("super_cross")
	_super_menu_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_super_menu_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_super_menu_icon.custom_minimum_size = Vector2(124.0, 124.0)
	_super_menu_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	super_icon_center.add_child(_super_menu_icon)

	var super_badge := Control.new()
	super_badge.name = "CountBadge"
	super_badge.anchor_left = 1.0
	super_badge.anchor_top = 0.0
	super_badge.anchor_right = 1.0
	super_badge.anchor_bottom = 0.0
	super_badge.offset_left = -60.0
	super_badge.offset_top = -4.0
	super_badge.offset_right = 4.0
	super_badge.offset_bottom = 60.0
	super_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_super_menu_button.add_child(super_badge)

	_super_menu_badge_bg = TextureRect.new()
	_super_menu_badge_bg.texture = UiTheme.load_tex(_hud_tex_path("badge_count_green.webp"))
	_super_menu_badge_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_super_menu_badge_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_super_menu_badge_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_super_menu_badge_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	super_badge.add_child(_super_menu_badge_bg)

	_super_menu_badge_lbl = Label.new()
	_super_menu_badge_lbl.text = "0"
	_super_menu_badge_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_super_menu_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_super_menu_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_super_menu_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_font := UiTheme.get_title_font()
	if title_font != null:
		_super_menu_badge_lbl.add_theme_font_override("font", title_font)
	UiTheme.style_label(_super_menu_badge_lbl, 30, Color(1.0, 0.98, 0.90, 1.0), 4, Color(0.18, 0.14, 0.08, 0.92))
	super_badge.add_child(_super_menu_badge_lbl)

	var super_caption := Label.new()
	super_caption.text = "Супер"
	super_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	super_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var btn_font := UiTheme.get_button_font()
	if btn_font != null:
		super_caption.add_theme_font_override("font", btn_font)
	UiTheme.style_label(super_caption, 32, Color(1.0, 0.97, 0.88, 1.0), 5, Color(0.20, 0.12, 0.05, 0.96))
	super_col.add_child(super_caption)

	_build_super_popup(super_holder)


func _build_modals() -> void:
	_pause_modal = UiTheme.make_modal_shell(self, "Пауза", 860)
	var pause_content: VBoxContainer = _pause_modal["content"]

	var resume_btn := Button.new()
	resume_btn.text = "Продолжить"
	resume_btn.custom_minimum_size = Vector2(540.0, 144.0)
	resume_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	resume_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(resume_btn, true, 46)
	resume_btn.pressed.connect(_on_resume_pressed)
	pause_content.add_child(resume_btn)

	var restart_btn := Button.new()
	restart_btn.text = "Начать заново"
	restart_btn.custom_minimum_size = Vector2(540.0, 144.0)
	restart_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restart_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(restart_btn, false, 44)
	restart_btn.pressed.connect(_on_restart_pressed)
	pause_content.add_child(restart_btn)

	var map_btn := Button.new()
	map_btn.custom_minimum_size = Vector2(540.0, 144.0)
	map_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	map_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(map_btn, false, 44)
	UiTheme.attach_back_label(map_btn, "На карту", false, 44)
	map_btn.pressed.connect(_on_back_to_map_pressed)
	pause_content.add_child(map_btn)

	_win_modal = UiTheme.make_modal_shell(self, "Победа!", 860)
	_lose_modal = UiTheme.make_modal_shell(self, "Ходы закончились", 860)


func _start_regular_level(biome_id: int, level_id: int) -> void:
	_biome_id = maxi(1, biome_id)
	_level_id = maxi(1, level_id)
	_is_test_level = false
	_current_test_path = ""

	var path := "res://data/levels/biome_%d/level_%03d.json" % [_biome_id, _level_id]
	var level_data := LevelData.load_from_file(path)
	if level_data == null:
		if _biome_id == 1:
			level_data = _build_fallback_level(_biome_id, _level_id)
		else:
			_show_missing_level_state(_biome_id, _level_id)
			return

	_apply_level_data(level_data)


func _start_level_from_path(path: String, is_test: bool) -> void:
	var level_data := LevelData.load_from_file(path)
	if level_data == null:
		push_warning("GameplayScene: failed to load level from %s" % path)
		return

	_is_test_level = is_test
	if is_test:
		_current_test_path = path
	else:
		_current_test_path = ""
		_biome_id = maxi(1, level_data.biome)
		_level_id = maxi(1, level_data.level_id)

	_apply_level_data(level_data)


func _is_boss_level_data(level_data: LevelData) -> bool:
	if level_data == null:
		return false
	return level_data.is_boss or (level_data.level_id > 0 and level_data.level_id % BOSS_INTERVAL == 0)


func _background_path_for_level(level_data: LevelData) -> String:
	var is_jungle := (level_data != null and level_data.biome == 2) or _biome_id == 2
	if is_jungle:
		if _is_boss_level_data(level_data):
			return "res://assets/ui/backgrounds/bg_gameplay_jungle_sunset_boss.webp"
		if posmod(level_data.level_id - 1, 2) == 0:
			return "res://assets/ui/backgrounds/bg_gameplay_jungle_day.webp"
		return "res://assets/ui/backgrounds/bg_gameplay_jungle_golden.webp"
	if _is_boss_level_data(level_data):
		return "res://assets/ui/backgrounds/bg_gameplay_meadows_sunset_boss.webp"
	match posmod(level_data.level_id - 1, 3):
		0:
			return "res://assets/ui/backgrounds/bg_menu_base.webp"
		1:
			return "res://assets/ui/backgrounds/bg_gameplay_meadows_day.webp"
		_:
			return "res://assets/ui/backgrounds/bg_gameplay_meadows_golden.webp"


func _replace_board_view() -> void:
	if _board_view != null:
		if _board_view.board_changed.is_connected(_on_board_changed):
			_board_view.board_changed.disconnect(_on_board_changed)
		if _board_view.level_won.is_connected(_on_level_won):
			_board_view.level_won.disconnect(_on_level_won)
		if _board_view.level_lost.is_connected(_on_level_lost):
			_board_view.level_lost.disconnect(_on_level_lost)
		if _board_view.tool_consumed.is_connected(_on_tool_consumed):
			_board_view.tool_consumed.disconnect(_on_tool_consumed)
		if _board_view.tool_mode_cancelled.is_connected(_on_tool_mode_cancelled):
			_board_view.tool_mode_cancelled.disconnect(_on_tool_mode_cancelled)
		if _board_view.goal_piece_cleared.is_connected(_on_goal_piece_cleared):
			_board_view.goal_piece_cleared.disconnect(_on_goal_piece_cleared)
		var old_view := _board_view
		_board_view = null
		if old_view.get_parent() == _board_area:
			_board_area.remove_child(old_view)
		old_view.queue_free()

	_board_view = BoardView.new()
	_board_area.add_child(_board_view)
	_board_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_view.board_changed.connect(_on_board_changed)
	_board_view.level_won.connect(_on_level_won)
	_board_view.level_lost.connect(_on_level_lost)
	_board_view.tool_consumed.connect(_on_tool_consumed)
	_board_view.tool_mode_cancelled.connect(_on_tool_mode_cancelled)
	_board_view.goal_piece_cleared.connect(_on_goal_piece_cleared)


func _apply_level_data(level_data: LevelData) -> void:
	AudioManager.play_gameplay_music(_biome_id, _is_boss_level_data(level_data))
	if _bg_tex != null:
		_bg_tex.texture = UiTheme.load_tex(_background_path_for_level(level_data))
	if _fly_layer != null:
		for c in _fly_layer.get_children():
			c.queue_free()
	_replace_board_view()
	_model = BoardModel.new()
	_model.setup(level_data)
	_board_view.bind_model(_model)
	_close_all_modals()
	_close_super_popup()
	_refresh_hud()
	_refresh_toolbar()


func _restart_current_level() -> void:
	if _is_test_level and _current_test_path != "":
		_start_level_from_path(_current_test_path, true)
	else:
		_start_regular_level(_biome_id, _level_id)


func _biome_name_for_id(biome_id: int) -> String:
	match biome_id:
		1:
			return "Луга"
		2:
			return "Джунгли"
		3:
			return "Зима"
		4:
			return "Пустыня"
	return "Биом %d" % biome_id


func _show_missing_level_state(biome_id: int, _level_id: int) -> void:
	_close_all_modals()
	_biome_id = maxi(1, biome_id)
	AudioManager.play_menu_music(_biome_id)
	if "selected_biome_id" in GameManager:
		GameManager.selected_biome_id = _biome_id
	if _bg_tex != null:
		_bg_tex.texture = UiTheme.load_tex("res://assets/ui/backgrounds/bg_menu_base.webp")
	if _title_label != null:
		_title_label.text = _biome_name_for_id(_biome_id)
	if _goals_container != null:
		_clear_container(_goals_container)
	if _moves_label != null:
		_moves_label.text = "0"
	if _score_label != null:
		_score_label.text = ""

	var shell: Dictionary = UiTheme.make_modal_shell(self, "Уровень недоступен", 860)
	var overlay := shell.get("overlay") as Control
	var content := shell.get("content") as VBoxContainer
	if content == null or overlay == null:
		UiTheme.transition_to_scene(get_tree(), WORLD_MAP_PATH)
		return

	var biome_name := _biome_name_for_id(_biome_id)
	var msg := Label.new()
	msg.text = "Уровни для биома «%s» ещё готовятся.\nСкоро здесь появится новая карта." % biome_name
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.style_label(msg, 32, UiTheme.COL_TEXT_DARK)
	content.add_child(msg)

	var back_btn := Button.new()
	back_btn.custom_minimum_size = Vector2(440.0, 106.0)
	back_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(back_btn, true, 34)
	UiTheme.attach_back_label(back_btn, "На карту", true, 34)
	back_btn.pressed.connect(_on_back_to_map_pressed)
	content.add_child(back_btn)

	UiTheme.open_modal(overlay)


func _build_fallback_level(biome_id: int, level_id: int) -> LevelData:
	var is_boss := (level_id > 0 and level_id % BOSS_INTERVAL == 0)
	var grid_dim := 8 if (is_boss or level_id % 3 != 1) else 7
	var colors_count := 5 if level_id <= 10 else 6
	var moves := 26 if is_boss else (20 + (level_id % 5))
	var two_stars := 1800 + level_id * 160
	var three_stars := two_stars + 1200 + level_id * 60

	var layout: Array = []
	for r in range(grid_dim):
		var row_arr: Array = []
		for c in range(grid_dim):
			if is_boss and r >= 2 and r <= 5 and c >= 2 and c <= 5:
				row_arr.append("G")
			else:
				row_arr.append("1")
		layout.append(row_arr)

	var goals: Array = []
	if is_boss:
		goals.append({
			"type": "floor",
			"color": -1,
			"id": "grass",
			"count": 16,
		})
	else:
		var c1 := (level_id - 1) % colors_count
		var c2 := (level_id + 1) % colors_count
		if c2 == c1:
			c2 = (c1 + 1) % colors_count
		goals.append({
			"type": "gem",
			"color": c1,
			"id": "",
			"count": 14 + floori(float(level_id) * 0.5),
		})
		goals.append({
			"type": "gem",
			"color": c2,
			"id": "",
			"count": 12 + floori(float(level_id) * 0.5),
		})

	return LevelData.from_dict({
		"level_id": level_id,
		"biome": biome_id,
		"is_boss": is_boss,
		"title": ("Босс %d" % level_id) if is_boss else ("Уровень %d" % level_id),
		"moves": moves,
		"gem_colors_count": colors_count,
		"star_thresholds": {
			"two_stars": two_stars,
			"three_stars": three_stars,
		},
		"grid_size": [grid_dim, grid_dim],
		"goals": goals,
		"layout": layout,
	})


func _refresh_hud() -> void:
	if _model == null or _model.level == null:
		return

	if _is_test_level:
		_title_label.text = _model.level.title if _model.level.title != "" else "ТЕСТ"
	elif _is_boss_level_data(_model.level):
		_title_label.text = "БОСС • %02d" % _model.level.level_id
	else:
		var biome_label := _biome_name_for_id(_biome_id).to_upper()
		_title_label.text = "%s • %02d" % [biome_label, _model.level.level_id]

	_clear_container(_goals_container)
	_goal_chips.clear()
	var slot_tex := UiTheme.load_tex(_hud_tex_path("hud_goal_slot.webp"))
	var title_font := UiTheme.get_title_font()
	var goal_count := _model.goals.size()
	var slot_px := 134.0
	var icon_px := 82.0
	var label_font_px := 36
	var goal_sep := 18
	if goal_count == 4:
		slot_px = 114.0
		icon_px = 70.0
		label_font_px = 30
		goal_sep = 12
	elif goal_count >= 5:
		slot_px = 100.0
		icon_px = 60.0
		label_font_px = 26
		goal_sep = 8
	_goals_container.add_theme_constant_override("separation", goal_sep)
	for g in _model.goals:
		var info := _goal_display_info(g)
		var remaining := maxi(0, int(g.get("remaining", 0)))

		var slot := Control.new()
		slot.custom_minimum_size = Vector2(slot_px, slot_px)
		slot.size = Vector2(slot_px, slot_px)
		slot.pivot_offset = Vector2(slot_px * 0.5, slot_px * 0.5)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_goals_container.add_child(slot)
		slot.resized.connect(func() -> void: if is_instance_valid(slot): slot.pivot_offset = slot.size * 0.5)
		var g_type := str(g.get("type", ""))
		var g_color := int(g.get("color", -1))
		var g_id := str(g.get("id", ""))
		var chip_key := _goal_chip_key(g_type if g_type == "gem" else (g_id if g_id != "" else g_type), g_color)
		_goal_chips[chip_key] = slot

		var slot_bg := TextureRect.new()
		slot_bg.texture = slot_tex
		slot_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		slot_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		slot_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(slot_bg)

		var icon_center := CenterContainer.new()
		icon_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon_center)

		var icon_path := str(info.get("icon_path", ""))
		var icon_tex := UiTheme.load_tex(icon_path)
		if icon_path != "" and icon_tex != null:
			var icon_rect := TextureRect.new()
			icon_rect.texture = icon_tex
			icon_rect.custom_minimum_size = Vector2(icon_px, icon_px)
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_center.add_child(icon_rect)
		else:
			var swatch := ColorRect.new()
			swatch.custom_minimum_size = Vector2(44, 44)
			swatch.color = info["color"] as Color
			swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_center.add_child(swatch)

		var lbl := Label.new()
		lbl.text = "✓" if remaining <= 0 else str(remaining)
		lbl.anchor_left = 1.0
		lbl.anchor_top = 1.0
		lbl.anchor_right = 1.0
		lbl.anchor_bottom = 1.0
		lbl.offset_left = -74.0
		lbl.offset_top = -54.0
		lbl.offset_right = -10.0
		lbl.offset_bottom = -4.0
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if title_font != null:
			lbl.add_theme_font_override("font", title_font)
		var text_color: Color = UiTheme.COL_GREEN_BTN if remaining <= 0 else Color(0.27, 0.15, 0.06, 1.0)
		UiTheme.style_label(lbl, label_font_px, text_color, 5, Color(1.0, 0.97, 0.88, 0.96))
		slot.add_child(lbl)

	var moves_left := maxi(0, _model.moves_left)
	_moves_label.text = str(moves_left)
	if _moves_circle != null:
		_moves_circle.modulate = Color(1.0, 0.42, 0.36, 1.0) if moves_left <= 3 else Color.WHITE

	var stars := _model.compute_stars()
	_score_label.text = "Счёт: %d  •  ★ %d/3  (★★ %d / ★★★ %d)" % [
		_model.score,
		stars,
		_model.level.two_stars_score,
		_model.level.three_stars_score,
	]


func _update_booster_slot_view(booster_id: String, count: int, is_active: bool) -> void:
	var view: Dictionary = _booster_views.get(booster_id, {})
	if view.is_empty():
		return
	var btn := view["button"] as Button
	var icon := view["icon"] as TextureRect
	var badge_bg := view["badge_bg"] as TextureRect
	var badge_lbl := view["badge_lbl"] as Label

	var has_stock := count > 0
	btn.disabled = (not has_stock and not is_active)
	var slot_path := _hud_tex_path("booster_slot_active.webp") if (has_stock or is_active) else _hud_tex_path("booster_slot_empty.webp")
	var normal_mod := Color(1.08, 1.06, 0.86, 1.0) if is_active else Color.WHITE
	btn.add_theme_stylebox_override("normal", _make_hud_tex_style(slot_path, normal_mod))
	btn.add_theme_stylebox_override("hover", _make_hud_tex_style(slot_path, Color(1.06, 1.05, 1.02, 1.0)))
	btn.add_theme_stylebox_override("pressed", _make_hud_tex_style(slot_path, Color(0.90, 0.87, 0.82, 1.0)))
	btn.add_theme_stylebox_override("disabled", _make_hud_tex_style(slot_path))
	btn.scale = Vector2(1.06, 1.06) if is_active else Vector2.ONE
	icon.modulate = Color.WHITE if (has_stock or is_active) else Color(0.75, 0.74, 0.72, 0.78)
	badge_bg.texture = UiTheme.load_tex(_hud_tex_path("badge_count_green.webp") if has_stock else _hud_tex_path("badge_count_gray.webp"))
	badge_lbl.text = str(maxi(0, count))


func _refresh_toolbar() -> void:
	var hammer_count := GameManager.get_booster_count("hammer")
	var glove_count := GameManager.get_booster_count("glove")
	var active := _board_view.active_tool if _board_view != null else ""

	_update_booster_slot_view("hammer", hammer_count, active == "hammer")
	_update_booster_slot_view("glove", glove_count, active == "glove")
	_refresh_super_menu_slot(active)

	_cancel_tool_button.visible = (active != "")

	match active:
		"hammer":
			_tool_hint_label.text = "Нажмите на клетку, чтобы ударить молотком"
		"glove":
			_tool_hint_label.text = "Выберите две соседние клетки для обмена перчаткой"
		"super_cross":
			_tool_hint_label.text = "Нажмите на клетку: Супер-крест 3×3 очистит 3 ряда и 3 столбца"
		"super_bomb_5x5":
			_tool_hint_label.text = "Нажмите на клетку: Мега-бомба 5×5 очистит большую область"
		"super_swarm":
			_tool_hint_label.text = "Нажмите на клетку: Пчелиный рой ударит по выбранному цвету и помехам"
		_:
			_tool_hint_label.text = ""


func _goal_chip_key(goal_type: String, gem_color: int) -> String:
	if goal_type == "gem":
		return "gem:%d" % gem_color
	return goal_type


func _find_active_goal_info(goal_type: String, gem_color: int) -> Dictionary:
	if _model == null:
		return {}
	for g in _model.goals:
		if int(g.get("remaining", 0)) <= 0:
			continue
		var g_type := str(g.get("type", ""))
		var g_color := int(g.get("color", -1))
		var g_id := str(g.get("id", ""))
		if goal_type == "gem":
			if g_type == "gem" and g_color == gem_color:
				return g
		else:
			var key := g_id if g_id != "" else g_type
			if g_type != "gem" and key == goal_type:
				return g
	return {}


func _on_goal_piece_cleared(goal_type: String, gem_color: int, start_global: Vector2) -> void:
	if _fly_layer == null or _model == null or not is_inside_tree():
		return
	var matching_goal := _find_active_goal_info(goal_type, gem_color)
	if matching_goal.is_empty():
		return
	if _fly_layer.get_child_count() >= 18:
		return
	var chip_key := _goal_chip_key(goal_type, gem_color)
	var chip: Control = _goal_chips.get(chip_key, null) as Control
	if chip == null or not is_instance_valid(chip):
		return
	var info := _goal_display_info(matching_goal)
	var icon_tex: Texture2D = UiTheme.load_tex(str(info.get("icon_path", "")))
	if icon_tex == null:
		return

	var fly := TextureRect.new()
	fly.texture = icon_tex
	fly.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fly.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fly.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fly.size = Vector2(44.0, 44.0)
	fly.pivot_offset = Vector2(22.0, 22.0)

	var start_pos: Vector2 = start_global - _fly_layer.global_position - fly.size * 0.5
	var target_pos: Vector2 = chip.get_global_rect().get_center() - _fly_layer.global_position - fly.size * 0.5
	var mid_x: float = (start_pos.x + target_pos.x) * 0.5 + (60.0 if start_pos.x < target_pos.x else -60.0)
	var ctrl_pos: Vector2 = Vector2(mid_x, minf(start_pos.y, target_pos.y) - 90.0)
	fly.position = start_pos
	_fly_layer.add_child(fly)

	var tw := fly.create_tween()
	var bezier_step: Callable = func(t: float) -> void:
		if not is_instance_valid(fly):
			return
		var u: float = 1.0 - t
		fly.position = u * u * start_pos + 2.0 * u * t * ctrl_pos + t * t * target_pos
		var s: float = lerpf(1.05, 0.72, t)
		fly.scale = Vector2(s, s)
	tw.tween_method(bezier_step, 0.0, 1.0, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(fly):
			fly.queue_free()
		# Re-lookup chip from _goal_chips because _refresh_hud() rebuilds chips during flight!
		var live_var: Variant = _goal_chips.get(chip_key, null)
		if live_var is Control:
			var live_chip: Control = live_var as Control
			if live_chip != null and is_instance_valid(live_chip):
				live_chip.pivot_offset = live_chip.size * 0.5
				var bump := live_chip.create_tween()
				bump.tween_property(live_chip, "scale", Vector2(1.22, 1.22), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				bump.tween_property(live_chip, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)


func _goal_display_info(goal: Dictionary) -> Dictionary:
	var g_type := str(goal.get("type", ""))
	var g_color := int(goal.get("color", -1))
	var g_id := str(goal.get("id", ""))

	if g_type == "gem":
		match g_color:
			0:
				return {
					"name": "Красные",
					"color": Color(0.88, 0.24, 0.20, 1.0),
					"icon_path": "res://assets/gems/gem_0_red_circle.webp",
				}
			1:
				return {
					"name": "Синие",
					"color": Color(0.22, 0.48, 0.88, 1.0),
					"icon_path": "res://assets/gems/gem_1_blue_drop.webp",
				}
			2:
				return {
					"name": "Жёлтые",
					"color": Color(0.95, 0.76, 0.18, 1.0),
					"icon_path": "res://assets/gems/gem_2_yellow_hex.webp",
				}
			3:
				return {
					"name": "Зелёные",
					"color": Color(0.30, 0.72, 0.22, 1.0),
					"icon_path": "res://assets/gems/gem_3_green_tri.webp",
				}
			4:
				return {
					"name": "Фиолет.",
					"color": Color(0.64, 0.28, 0.78, 1.0),
					"icon_path": "res://assets/gems/gem_4_purple_diamond.webp",
				}
			5:
				return {
					"name": "Оранж.",
					"color": Color(0.95, 0.48, 0.14, 1.0),
					"icon_path": "res://assets/gems/gem_5_orange_square.webp",
				}
			_:
				return {
					"name": "Фишки",
					"color": Color(0.88, 0.24, 0.20, 1.0),
					"icon_path": "",
				}

	var key := g_id if g_id != "" else g_type
	var is_jungle := _biome_id == 2
	match key:
		"grass":
			if is_jungle:
				return {
					"name": "Мох",
					"color": Color(0.28, 0.70, 0.24, 1.0),
					"icon_path": "res://assets/obstacles/jungle_moss.webp",
				}
			return {
				"name": "Трава",
				"color": Color(0.28, 0.70, 0.24, 1.0),
				"icon_path": "res://assets/obstacles/meadows_grass.webp",
			}
		"vine":
			if is_jungle:
				return {
					"name": "Паутина",
					"color": Color(0.18, 0.48, 0.18, 1.0),
					"icon_path": "res://assets/obstacles/jungle_web.webp",
				}
			return {
				"name": "Лоза",
				"color": Color(0.18, 0.48, 0.18, 1.0),
				"icon_path": "res://assets/obstacles/meadows_vine.webp",
			}
		"ice_crust", "ice":
			return {
				"name": "Лёд",
				"color": Color(0.55, 0.85, 0.98, 1.0),
				"icon_path": "",
			}
		"crate":
			if is_jungle:
				return {
					"name": "Плитка",
					"color": Color(0.68, 0.45, 0.22, 1.0),
					"icon_path": "res://assets/obstacles/jungle_tile_1.webp",
				}
			return {
				"name": "Ящики",
				"color": Color(0.68, 0.45, 0.22, 1.0),
				"icon_path": "res://assets/obstacles/meadows_crate_1.webp",
			}
		"totem":
			return {
				"name": "Тотем",
				"color": Color(0.45, 0.56, 0.52, 1.0),
				"icon_path": "res://assets/obstacles/jungle_totem_3.webp",
			}
		"weed":
			if is_jungle:
				return {
					"name": "Плющ",
					"color": Color(0.40, 0.56, 0.18, 1.0),
					"icon_path": "res://assets/obstacles/jungle_ivy.webp",
				}
			return {
				"name": "Сорняк",
				"color": Color(0.40, 0.56, 0.18, 1.0),
				"icon_path": "res://assets/obstacles/meadows_weed.webp",
			}
		_:
			return {
				"name": key,
				"color": UiTheme.COL_WOOD_BG,
				"icon_path": "",
			}


func _close_all_modals() -> void:
	if _pause_modal.has("overlay"):
		var pause_overlay := _pause_modal["overlay"] as Control
		pause_overlay.visible = false
		pause_overlay.modulate.a = 1.0
	if _win_modal.has("overlay"):
		var win_overlay := _win_modal["overlay"] as Control
		win_overlay.visible = false
		win_overlay.modulate.a = 1.0
	if _lose_modal.has("overlay"):
		var lose_overlay := _lose_modal["overlay"] as Control
		lose_overlay.visible = false
		lose_overlay.modulate.a = 1.0


func _clear_container(container: Container) -> void:
	var children := container.get_children()
	for child in children:
		container.remove_child(child)
		child.queue_free()


func _on_board_changed() -> void:
	_refresh_hud()


func _on_booster_count_changed(_booster_id: String, _new_count: int) -> void:
	_refresh_toolbar()


func _on_tool_consumed(tool_id: String) -> void:
	GameManager.consume_booster(tool_id)
	_refresh_toolbar()


func _on_tool_mode_cancelled() -> void:
	_refresh_toolbar()


func _super_tool_ids() -> Array[String]:
	var ids: Array[String] = ["super_cross", "super_bomb_5x5", "super_swarm"]
	return ids


func _get_super_total_count() -> int:
	var total := 0
	for id in _super_tool_ids():
		total += maxi(0, GameManager.get_booster_count(str(id)))
	return total


func _is_super_menu_available() -> bool:
	if _model == null:
		return false
	return (not _model.super_booster_used) and _get_super_total_count() > 0


func _refresh_super_menu_slot(active: String) -> void:
	if _super_menu_button == null:
		return
	var total := _get_super_total_count()
	var used := _model != null and _model.super_booster_used
	var is_open := _super_popup != null and _super_popup.visible
	var is_active := active == "super_cross" or active == "super_bomb_5x5" or active == "super_swarm"
	var has_stock := total > 0 and not used

	_super_menu_button.disabled = (not has_stock and not is_active and not is_open)
	var slot_path := _hud_tex_path("booster_slot_locked.webp")
	if has_stock or is_active or is_open:
		slot_path = _hud_tex_path("booster_slot_active.webp")
	var normal_mod := Color(1.08, 1.06, 0.86, 1.0) if (is_active or is_open) else Color.WHITE
	_super_menu_button.add_theme_stylebox_override("normal", _make_hud_tex_style(slot_path, normal_mod))
	_super_menu_button.add_theme_stylebox_override("hover", _make_hud_tex_style(slot_path, Color(1.06, 1.05, 1.02, 1.0)))
	_super_menu_button.add_theme_stylebox_override("pressed", _make_hud_tex_style(slot_path, Color(0.90, 0.87, 0.82, 1.0)))
	_super_menu_button.add_theme_stylebox_override("disabled", _make_hud_tex_style(slot_path))
	_super_menu_button.scale = Vector2(1.06, 1.06) if (is_active or is_open) else Vector2.ONE

	if _super_menu_icon != null:
		_super_menu_icon.modulate = Color.WHITE if (has_stock or is_active) else Color(0.75, 0.74, 0.72, 0.78)
	if _super_menu_badge_bg != null:
		_super_menu_badge_bg.texture = UiTheme.load_tex(_hud_tex_path("badge_count_green.webp") if has_stock else _hud_tex_path("badge_count_gray.webp"))
	if _super_menu_badge_lbl != null:
		_super_menu_badge_lbl.text = str(total)

	if _super_popup != null and _super_popup.visible and (used or total <= 0):
		_close_super_popup()
	_refresh_super_popup_buttons()


func _build_super_popup(holder: Control) -> void:
	_super_popup = PanelContainer.new()
	_super_popup.name = "SuperPopup"
	_super_popup.visible = false
	_super_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	_super_popup.position = Vector2(-190.0, -224.0)
	_super_popup.custom_minimum_size = Vector2(596.0, 190.0)
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.35, 0.22, 0.11, 0.96)
	panel_sb.border_color = Color(0.96, 0.82, 0.45, 0.96)
	panel_sb.set_border_width_all(4)
	panel_sb.set_corner_radius_all(24)
	panel_sb.content_margin_left = 14.0
	panel_sb.content_margin_right = 14.0
	panel_sb.content_margin_top = 12.0
	panel_sb.content_margin_bottom = 12.0
	_super_popup.add_theme_stylebox_override("panel", panel_sb)
	holder.add_child(_super_popup)

	var row := HBoxContainer.new()
	row.name = "Row"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_super_popup.add_child(row)

	_super_popup_buttons.clear()
	_add_super_popup_button(row, "super_cross", "super_cross", "Крест 3×3")
	_add_super_popup_button(row, "super_bomb_5x5", "super_bomb_5x5", "Бомба 5×5")
	_add_super_popup_button(row, "super_swarm", "super_swarm", "Рой")


func _add_super_popup_button(parent: HBoxContainer, booster_id: String, icon_id: String, caption: String) -> void:
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(col)

	var btn := Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(168.0, 132.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UiTheme.attach_press_juice(btn)
	btn.pressed.connect(_on_super_booster_pressed.bind(booster_id))
	col.add_child(btn)

	var icon_center := CenterContainer.new()
	icon_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(icon_center)

	var icon := TextureRect.new()
	icon.texture = UiTheme.get_icon(icon_id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(88.0, 88.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_center.add_child(icon)

	var badge := Control.new()
	badge.anchor_left = 1.0
	badge.anchor_top = 0.0
	badge.anchor_right = 1.0
	badge.anchor_bottom = 0.0
	badge.offset_left = -54.0
	badge.offset_top = -2.0
	badge.offset_right = 2.0
	badge.offset_bottom = 54.0
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(badge)

	var badge_bg := TextureRect.new()
	badge_bg.texture = UiTheme.load_tex(_hud_tex_path("badge_count_green.webp"))
	badge_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	badge_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(badge_bg)

	var badge_lbl := Label.new()
	badge_lbl.text = "0"
	badge_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_font := UiTheme.get_title_font()
	if title_font != null:
		badge_lbl.add_theme_font_override("font", title_font)
	UiTheme.style_label(badge_lbl, 26, Color(1.0, 0.98, 0.90, 1.0), 4, Color(0.18, 0.14, 0.08, 0.92))
	badge.add_child(badge_lbl)

	var lbl := Label.new()
	lbl.text = caption
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var btn_font := UiTheme.get_button_font()
	if btn_font != null:
		lbl.add_theme_font_override("font", btn_font)
	UiTheme.style_label(lbl, 22, Color(1.0, 0.97, 0.88, 1.0), 4, Color(0.20, 0.12, 0.05, 0.96))
	col.add_child(lbl)

	_super_popup_buttons[booster_id] = {
		"button": btn,
		"badge_bg": badge_bg,
		"badge_lbl": badge_lbl,
		"icon": icon,
	}


func _refresh_super_popup_buttons() -> void:
	for key in _super_popup_buttons.keys():
		var booster_id := str(key)
		var view: Dictionary = _super_popup_buttons[key]
		var btn := view.get("button") as Button
		var badge_bg := view.get("badge_bg") as TextureRect
		var badge_lbl := view.get("badge_lbl") as Label
		var icon := view.get("icon") as TextureRect
		var count := maxi(0, GameManager.get_booster_count(booster_id))
		var has_stock := count > 0 and (_model == null or not _model.super_booster_used)
		if btn != null:
			btn.disabled = not has_stock
			var slot_path := _hud_tex_path("booster_slot_active.webp") if has_stock else _hud_tex_path("booster_slot_empty.webp")
			btn.add_theme_stylebox_override("normal", _make_hud_tex_style(slot_path))
			btn.add_theme_stylebox_override("hover", _make_hud_tex_style(slot_path, Color(1.06, 1.05, 1.02, 1.0)))
			btn.add_theme_stylebox_override("pressed", _make_hud_tex_style(slot_path, Color(0.90, 0.87, 0.82, 1.0)))
			btn.add_theme_stylebox_override("disabled", _make_hud_tex_style(slot_path))
		if icon != null:
			icon.modulate = Color.WHITE if has_stock else Color(0.75, 0.74, 0.72, 0.78)
		if badge_bg != null:
			badge_bg.texture = UiTheme.load_tex(_hud_tex_path("badge_count_green.webp") if has_stock else _hud_tex_path("badge_count_gray.webp"))
		if badge_lbl != null:
			badge_lbl.text = str(count)


func _close_super_popup() -> void:
	if _super_popup != null:
		_super_popup.visible = false


func _toggle_super_popup() -> void:
	if _super_popup == null:
		return
	if _super_popup.visible:
		_close_super_popup()
		_refresh_toolbar()
		return
	if not _is_super_menu_available():
		_refresh_toolbar()
		return
	_super_popup.visible = true
	_refresh_super_popup_buttons()
	_refresh_toolbar()


func _on_super_menu_pressed() -> void:
	SettingsManager.vibrate_light()
	_toggle_super_popup()


func _on_super_booster_pressed(booster_id: String) -> void:
	SettingsManager.vibrate_light()
	if _board_view == null or _model == null:
		return
	if _model.super_booster_used:
		_close_super_popup()
		_refresh_toolbar()
		return
	var count := GameManager.get_booster_count(booster_id)
	if count <= 0:
		_refresh_super_popup_buttons()
		return
	_close_super_popup()
	if _board_view.active_tool == booster_id:
		_board_view.cancel_active_tool()
	else:
		_board_view.set_active_tool(booster_id)
	_refresh_toolbar()


func _on_hammer_pressed() -> void:
	SettingsManager.vibrate_light()
	_close_super_popup()
	if _board_view == null:
		return
	if _board_view.active_tool == "hammer":
		_board_view.cancel_active_tool()
	elif GameManager.get_booster_count("hammer") > 0:
		_board_view.set_active_tool("hammer")
	_refresh_toolbar()


func _on_glove_pressed() -> void:
	SettingsManager.vibrate_light()
	_close_super_popup()
	if _board_view == null:
		return
	if _board_view.active_tool == "glove":
		_board_view.cancel_active_tool()
	elif GameManager.get_booster_count("glove") > 0:
		_board_view.set_active_tool("glove")
	_refresh_toolbar()


func _on_cancel_tool_pressed() -> void:
	SettingsManager.vibrate_light()
	_close_super_popup()
	if _board_view == null:
		return
	_board_view.cancel_active_tool()
	_refresh_toolbar()


func _on_pause_pressed() -> void:
	if (_win_modal["overlay"] as Control).visible or (_lose_modal["overlay"] as Control).visible:
		return
	SettingsManager.vibrate_light()
	_close_super_popup()
	if _board_view != null and _board_view.active_tool != "":
		_board_view.cancel_active_tool()
		_refresh_toolbar()
	UiTheme.open_modal(_pause_modal["overlay"] as Control)


func _on_resume_pressed() -> void:
	SettingsManager.vibrate_light()
	UiTheme.close_modal(_pause_modal["overlay"] as Control)


func _on_restart_pressed() -> void:
	SettingsManager.vibrate_light()
	_close_super_popup()
	_restart_current_level()


func _on_back_to_map_pressed() -> void:
	SettingsManager.vibrate_light()
	UiTheme.transition_to_scene(get_tree(), WORLD_MAP_PATH)


func _on_next_level_pressed() -> void:
	SettingsManager.vibrate_light()
	var next_id := _level_id + 1
	GameManager.selected_biome_id = _biome_id
	GameManager.selected_level_id = next_id
	_start_regular_level(_biome_id, next_id)


func _on_buy_extra_moves_pressed() -> void:
	SettingsManager.vibrate_light()
	if not GameManager.spend_silver(EXTRA_MOVES_COST):
		return
	if _model.grant_extra_moves(EXTRA_MOVES_COUNT):
		UiTheme.close_modal(_lose_modal["overlay"] as Control)
		_refresh_hud()
		_refresh_toolbar()


func _on_level_won(result: Dictionary) -> void:
	AudioManager.play_sfx_id("win")
	_close_all_modals()
	_refresh_hud()
	_refresh_toolbar()

	var raw_stars := clampi(int(result.get("stars", 1)), 1, 3)
	var final_score := int(result.get("score", _model.score))
	var moves_bonus := int(result.get("moves_bonus", 0))

	var earned_stars := mini(raw_stars, 2) if _model.bought_extra_moves else raw_stars
	var new_stars := 0
	var silver_gained := 0

	var reward: Dictionary = {}
	if not _is_test_level:
		reward = GameManager.record_level_victory(
			_biome_id,
			_level_id,
			raw_stars,
			_model.bought_extra_moves
		)
		earned_stars = int(reward.get("earned_stars", earned_stars))
		new_stars = int(reward.get("new_stars", 0))
		silver_gained = int(reward.get("silver_gained", 0))

	var content: VBoxContainer = _win_modal["content"]
	_clear_container(content)

	var stars_row := HBoxContainer.new()
	stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stars_row.add_theme_constant_override("separation", 12)
	content.add_child(stars_row)
	for i in range(3):
		var star_icon := UiTheme.make_icon_rect("star_full" if i < earned_stars else "star_empty", 72)
		star_icon.pivot_offset = Vector2(36.0, 36.0)
		star_icon.scale = Vector2.ZERO
		stars_row.add_child(star_icon)
		var star_tw := star_icon.create_tween()
		star_tw.tween_interval(0.12 + float(i) * 0.14)
		star_tw.tween_property(star_icon, "scale", Vector2(1.18, 1.18), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		star_tw.tween_property(star_icon, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var score_lbl := Label.new()
	score_lbl.text = "Итоговый счёт: %d" % final_score
	if moves_bonus > 0:
		score_lbl.text += "\n(включая бонус за ходы: +%d)" % moves_bonus
	score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(score_lbl, 34, UiTheme.COL_TEXT_DARK)
	content.add_child(score_lbl)

	if _model.bought_extra_moves:
		var cap_lbl := Label.new()
		cap_lbl.text = "Лимит 2★ — докупались +%d ходов" % EXTRA_MOVES_COUNT
		cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiTheme.style_label(cap_lbl, 28, UiTheme.COL_WOOD_DARK)
		content.add_child(cap_lbl)

	if not _is_test_level:
		var reward_lbl := Label.new()
		if new_stars > 0:
			reward_lbl.text = "Новые звёзды: +%d ★\nНаграда: +%d серебра" % [
				new_stars,
				silver_gained,
			]
		else:
			reward_lbl.text = "Повторное прохождение (новых звёзд: 0)"
		reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiTheme.style_label(reward_lbl, 30, UiTheme.COL_TEXT_DARK)
		content.add_child(reward_lbl)

		if reward.get("boss_first_clear", false):
			var boss_booster_id := str(reward.get("boss_booster_id", ""))
			var boss_booster_name := "Молоток" if boss_booster_id == "hammer" else "Перчатка"
			var boss_lbl := Label.new()
			boss_lbl.text = "Награда за босса: +%d серебра, +%d декора, +1 %s" % [
				int(reward.get("boss_silver_bonus", 0)),
				int(reward.get("boss_decor_bonus", 0)),
				boss_booster_name,
			]
			boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			boss_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			UiTheme.style_label(boss_lbl, 30, UiTheme.COL_TEXT_DARK)
			content.add_child(boss_lbl)

	if not _is_test_level and _level_id < 200:
		var next_btn := Button.new()
		next_btn.text = "Следующий уровень"
		next_btn.custom_minimum_size = Vector2(440.0, 106.0)
		next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		next_btn.focus_mode = Control.FOCUS_NONE
		UiTheme.style_button(next_btn, true, 34)
		next_btn.pressed.connect(_on_next_level_pressed)
		content.add_child(next_btn)

	var replay_btn := Button.new()
	replay_btn.text = "Переиграть"
	replay_btn.custom_minimum_size = Vector2(420.0, 128.0)
	replay_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	replay_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(replay_btn, false, 32)
	replay_btn.pressed.connect(_on_restart_pressed)
	content.add_child(replay_btn)

	var map_btn := Button.new()
	map_btn.custom_minimum_size = Vector2(420.0, 128.0)
	map_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	map_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(map_btn, false, 36)
	UiTheme.attach_back_label(map_btn, "На карту", false, 36)
	map_btn.pressed.connect(_on_back_to_map_pressed)
	content.add_child(map_btn)

	UiTheme.open_modal(_win_modal["overlay"] as Control)


func _on_level_lost() -> void:
	AudioManager.play_sfx_id("lose")
	_close_all_modals()
	_refresh_hud()
	_refresh_toolbar()

	var content: VBoxContainer = _lose_modal["content"]
	_clear_container(content)

	var remaining_lines: Array[String] = []
	for g in _model.goals:
		var rem := maxi(0, int(g.get("remaining", 0)))
		if rem > 0:
			var info := _goal_display_info(g)
			remaining_lines.append("%s: осталось %d" % [str(info["name"]), rem])

	var goals_lbl := Label.new()
	if remaining_lines.is_empty():
		goals_lbl.text = "Не удалось завершить цели вовремя"
	else:
		goals_lbl.text = "Незавершённые цели:\n" + "\n".join(remaining_lines)
	goals_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goals_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.style_label(goals_lbl, 30, UiTheme.COL_TEXT_DARK)
	content.add_child(goals_lbl)

	var silver_lbl := Label.new()
	silver_lbl.text = "Баланс: %d серебра" % GameManager.silver
	silver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(silver_lbl, 30, UiTheme.COL_WOOD_DARK)
	content.add_child(silver_lbl)

	if not _model.bought_extra_moves:
		var buy_btn := Button.new()
		buy_btn.text = "+%d ходов (%d серебра)" % [EXTRA_MOVES_COUNT, EXTRA_MOVES_COST]
		buy_btn.custom_minimum_size = Vector2(440.0, 106.0)
		buy_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		buy_btn.focus_mode = Control.FOCUS_NONE
		buy_btn.disabled = (GameManager.silver < EXTRA_MOVES_COST)
		UiTheme.style_button(buy_btn, true, 32)
		buy_btn.pressed.connect(_on_buy_extra_moves_pressed)
		content.add_child(buy_btn)

		var warn_lbl := Label.new()
		warn_lbl.text = "Максимум 2 звезды при победе"
		warn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiTheme.style_label(warn_lbl, 26, UiTheme.COL_WOOD_DARK)
		content.add_child(warn_lbl)

	var retry_btn := Button.new()
	retry_btn.text = "Попробовать снова"
	retry_btn.custom_minimum_size = Vector2(440.0, 134.0)
	retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(retry_btn, false, 32)
	retry_btn.pressed.connect(_on_restart_pressed)
	content.add_child(retry_btn)

	var map_btn := Button.new()
	map_btn.custom_minimum_size = Vector2(420.0, 128.0)
	map_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	map_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(map_btn, false, 36)
	UiTheme.attach_back_label(map_btn, "На карту", false, 36)
	map_btn.pressed.connect(_on_back_to_map_pressed)
	content.add_child(map_btn)

	UiTheme.open_modal(_lose_modal["overlay"] as Control)
