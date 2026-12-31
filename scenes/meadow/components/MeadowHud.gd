class_name MeadowHud
extends CanvasLayer

signal back_pressed()
signal slot_focus_requested(slot_id: String)
signal slot_style_action(slot_id: String, style_index: int)
signal creature_buy_requested(creature_id: String)
signal creature_emote_requested(creature_id: String)
signal modal_state_changed(any_open: bool)

var biome_id: int = 1
var meadow_title: String = "ЛУЖАЙКА"
var slots_cfg: Array = []
var creatures_cfg: Array = []
var _active_slot_id: String = ""
var _root: Control = null
var _currency_label: Label = null
var _slot_popup: PanelContainer = null
var _slot_backdrop: Control = null
var _collection_open: bool = false
var _popup_title: Label = null
var _popup_cards_row: HBoxContainer = null
var _toast_panel: PanelContainer = null
var _toast_label: Label = null
var _toast_tween: Tween = null
var _collection_count_label: Label = null
var _collection_overlay: Control = null
var _collection_title: Label = null
var _collection_grid: GridContainer = null


func _ready() -> void:
	layer = 10
	if not GameManager.currencies_changed.is_connected(_on_currencies_changed):
		GameManager.currencies_changed.connect(_on_currencies_changed)


func setup(p_biome_id: int, p_title: String, p_slots_cfg: Array, p_creatures_cfg: Array) -> void:
	biome_id = p_biome_id
	meadow_title = p_title
	slots_cfg = p_slots_cfg
	creatures_cfg = p_creatures_cfg
	if _root == null:
		_build_ui()
	refresh_all()


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var insets: Dictionary = UiTheme.get_safe_insets(get_viewport())
	var top_pad: int = maxi(20, int(insets.get("top", 32)))
	var bottom_pad: int = maxi(22, int(insets.get("bottom", 32)))
	var left_pad: int = maxi(24, int(insets.get("left", 24)))
	var right_pad: int = maxi(24, int(insets.get("right", 24)))

	var top_margin := MarginContainer.new()
	top_margin.name = "TopMargin"
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_theme_constant_override("margin_top", top_pad)
	top_margin.add_theme_constant_override("margin_left", left_pad)
	top_margin.add_theme_constant_override("margin_right", right_pad)
	_root.add_child(top_margin)

	var top_bar := HBoxContainer.new()
	top_bar.name = "TopBar"
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_constant_override("separation", 14)
	top_margin.add_child(top_bar)

	var back_btn := Button.new()
	back_btn.name = "BackButton"
	UiTheme.style_back_button(back_btn, 128.0, biome_id)
	back_btn.pressed.connect(func() -> void:
		back_pressed.emit()
	)
	top_bar.add_child(back_btn)

	var center_spacer := Control.new()
	center_spacer.name = "CenterSpacer"
	center_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(center_spacer)

	var collection_btn := Button.new()
	collection_btn.name = "CollectionButton"
	collection_btn.custom_minimum_size = Vector2(210.0, 92.0)
	collection_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	collection_btn.focus_mode = Control.FOCUS_NONE
	collection_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	collection_btn.text = ""
	collection_btn.add_theme_stylebox_override("normal", _make_pill_button_style(Color.WHITE))
	collection_btn.add_theme_stylebox_override("hover", _make_pill_button_style(Color(1.06, 1.06, 1.06, 1.0)))
	collection_btn.add_theme_stylebox_override("pressed", _make_pill_button_style(Color(0.90, 0.90, 0.90, 1.0)))
	collection_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	top_bar.add_child(collection_btn)

	var collection_row := HBoxContainer.new()
	collection_row.alignment = BoxContainer.ALIGNMENT_CENTER
	collection_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	collection_row.add_theme_constant_override("separation", 10)
	_set_button_center_content(collection_btn, collection_row)

	var collection_preview := TextureRect.new()
	collection_preview.custom_minimum_size = Vector2(46.0, 46.0)
	collection_preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	collection_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	collection_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	collection_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	collection_preview.texture = UiTheme.load_tex("res://assets/meadow/creatures/pushelepen.webp")
	collection_row.add_child(collection_preview)

	_collection_count_label = Label.new()
	_collection_count_label.name = "CollectionCountLabel"
	_collection_count_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_collection_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiTheme.style_label(_collection_count_label, 34, UiTheme.COL_TEXT_DARK, 0, UiTheme.COL_WOOD_BORDER)
	var collection_font: Font = UiTheme.get_title_font()
	if collection_font != null:
		_collection_count_label.add_theme_font_override("font", collection_font)
	_collection_count_label.text = "1/8"
	collection_row.add_child(_collection_count_label)

	collection_btn.pressed.connect(func() -> void:
		SettingsManager.vibrate_light()
		AudioManager.play_sfx_id("ui_click")
		open_collection()
	)

	var currency_pill := PanelContainer.new()
	currency_pill.name = "CurrencyPill"
	currency_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	currency_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	currency_pill.custom_minimum_size = Vector2(246.0, 92.0)
	var pill_sb := StyleBoxTexture.new()
	pill_sb.texture = UiTheme.load_tex("res://assets/meadow/ui/pill_currency.webp")
	pill_sb.texture_margin_left = 48.0
	pill_sb.texture_margin_right = 48.0
	pill_sb.texture_margin_top = 24.0
	pill_sb.texture_margin_bottom = 24.0
	pill_sb.content_margin_left = 26.0
	pill_sb.content_margin_right = 28.0
	pill_sb.content_margin_top = 12.0
	pill_sb.content_margin_bottom = 14.0
	currency_pill.add_theme_stylebox_override("panel", pill_sb)
	top_bar.add_child(currency_pill)

	var currency_row := HBoxContainer.new()
	currency_row.alignment = BoxContainer.ALIGNMENT_CENTER
	currency_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	currency_row.add_theme_constant_override("separation", 12)
	currency_pill.add_child(currency_row)

	var star_icon := UiTheme.make_icon_rect("star_full", 42)
	currency_row.add_child(star_icon)

	_currency_label = Label.new()
	_currency_label.name = "CurrencyLabel"
	UiTheme.style_label(_currency_label, 38, UiTheme.COL_TEXT_DARK, 0, UiTheme.COL_WOOD_BORDER)
	var title_font: Font = UiTheme.get_title_font()
	if title_font != null:
		_currency_label.add_theme_font_override("font", title_font)
	_currency_label.text = str(GameManager.decor_currency)
	currency_row.add_child(_currency_label)

	_toast_panel = PanelContainer.new()
	_toast_panel.name = "ToastPanel"
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 0.0
	_toast_panel.anchor_bottom = 0.0
	_toast_panel.offset_left = -240.0
	_toast_panel.offset_right = 240.0
	_toast_panel.offset_top = float(top_pad) + 118.0
	_toast_panel.offset_bottom = float(top_pad) + 182.0
	_toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_panel.add_theme_stylebox_override("panel", UiTheme.make_box(UiTheme.COL_WOOD_BG, UiTheme.COL_WOOD_BORDER, 18, 4, 4, 28, 12))
	_root.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.name = "ToastLabel"
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.style_label(_toast_label, 24, UiTheme.COL_TEXT_CREAM, 3, UiTheme.COL_WOOD_BORDER)
	_toast_panel.add_child(_toast_label)

	_slot_backdrop = Control.new()
	_slot_backdrop.name = "SlotBackdrop"
	_slot_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slot_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_slot_backdrop.visible = false
	_slot_backdrop.gui_input.connect(_on_slot_backdrop_input)
	_root.add_child(_slot_backdrop)

	_slot_popup = _build_slot_popup(bottom_pad)
	_slot_popup.visible = false
	_root.add_child(_slot_popup)

	_build_collection_overlay()
	if _toast_panel != null:
		_root.move_child(_toast_panel, -1)


func _make_pill_button_style(mod: Color) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = UiTheme.load_tex("res://assets/meadow/ui/pill_currency.webp")
	sb.texture_margin_left = 48.0
	sb.texture_margin_right = 48.0
	sb.texture_margin_top = 24.0
	sb.texture_margin_bottom = 24.0
	sb.content_margin_left = 26.0
	sb.content_margin_right = 28.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 14.0
	sb.modulate_color = mod
	return sb


func _build_collection_overlay() -> void:
	var shell: Dictionary = UiTheme.make_modal_shell(_root, "Жители лужайки", 920)
	_collection_overlay = shell.get("overlay") as Control
	var content: VBoxContainer = shell.get("content") as VBoxContainer
	if _collection_overlay == null or content == null:
		return

	_collection_title = Label.new()
	_collection_title.name = "CollectionTitle"
	_collection_title.text = "Открыто: 0 из 0"
	_collection_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_collection_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_collection_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(_collection_title, 30, UiTheme.COL_TEXT_DARK)
	content.add_child(_collection_title)

	var scroll := ScrollContainer.new()
	scroll.name = "CollectionScroll"
	scroll.custom_minimum_size = Vector2(0.0, 920.0)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 14
	scroll.follow_focus = false
	content.add_child(scroll)

	_collection_grid = GridContainer.new()
	_collection_grid.name = "CollectionGrid"
	_collection_grid.columns = 2
	_collection_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_collection_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_collection_grid.add_theme_constant_override("h_separation", 18)
	_collection_grid.add_theme_constant_override("v_separation", 18)
	scroll.add_child(_collection_grid)

	var close_btn := Button.new()
	close_btn.name = "CollectionCloseButton"
	close_btn.text = "Закрыть"
	close_btn.custom_minimum_size = Vector2(360.0, 96.0)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(close_btn, false, 30)
	close_btn.pressed.connect(func() -> void:
		close_collection()
	)
	content.add_child(close_btn)


func _build_slot_popup(bottom_pad: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "SlotPopup"
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.visible = false

	var panel_sb := StyleBoxTexture.new()
	panel_sb.texture = UiTheme.load_tex("res://assets/meadow/ui/panel_bottom_bar.webp")
	panel_sb.texture_margin_top = 42.0
	panel_sb.texture_margin_bottom = 24.0
	panel_sb.texture_margin_left = 44.0
	panel_sb.texture_margin_right = 44.0
	panel_sb.content_margin_top = 28.0
	panel_sb.content_margin_bottom = float(maxi(22, bottom_pad))
	panel_sb.content_margin_left = 20.0
	panel_sb.content_margin_right = 20.0
	panel.add_theme_stylebox_override("panel", panel_sb)

	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var header := Control.new()
	header.name = "Header"
	header.custom_minimum_size = Vector2(0.0, 76.0)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(header)

	var title_center := HBoxContainer.new()
	title_center.name = "TitleCenter"
	title_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_center.alignment = BoxContainer.ALIGNMENT_CENTER
	title_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(title_center)

	_popup_title = Label.new()
	_popup_title.name = "PopupTitle"
	_popup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiTheme.style_label(_popup_title, 34, UiTheme.COL_TEXT_DARK, 0, UiTheme.COL_WOOD_BORDER)
	var title_font: Font = UiTheme.get_title_font()
	if title_font != null:
		_popup_title.add_theme_font_override("font", title_font)
	title_center.add_child(_popup_title)

	var close_btn := TextureButton.new()
	close_btn.name = "CloseButton"
	close_btn.texture_normal = UiTheme.load_tex("res://assets/meadow/ui/btn_close.webp")
	close_btn.ignore_texture_size = true
	close_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	close_btn.custom_minimum_size = Vector2(76.0, 76.0)
	close_btn.anchor_left = 1.0
	close_btn.anchor_right = 1.0
	close_btn.anchor_top = 0.5
	close_btn.anchor_bottom = 0.5
	close_btn.offset_left = -82.0
	close_btn.offset_right = -6.0
	close_btn.offset_top = -38.0
	close_btn.offset_bottom = 38.0
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func() -> void:
		close_slot_popup()
	)
	header.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.name = "CardsScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 14
	scroll.follow_focus = false
	scroll.custom_minimum_size = Vector2(0.0, 350.0)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_popup_cards_row = HBoxContainer.new()
	_popup_cards_row.name = "PopupCardsRow"
	_popup_cards_row.mouse_filter = Control.MOUSE_FILTER_PASS
	_popup_cards_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_popup_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_popup_cards_row.add_theme_constant_override("separation", 16)
	scroll.add_child(_popup_cards_row)

	return panel


func _on_currencies_changed(_silver: int, _decor_currency: int) -> void:
	if _currency_label != null:
		_currency_label.text = str(GameManager.decor_currency)
	if _slot_popup != null and _slot_popup.visible:
		_rebuild_slot_popup()


func refresh_all() -> void:
	if _currency_label != null:
		_currency_label.text = str(GameManager.decor_currency)
	if _slot_popup != null and _slot_popup.visible:
		_rebuild_slot_popup()
	var unlocked_count: int = _count_unlocked_creatures()
	if _collection_count_label != null:
		_collection_count_label.text = "%d/%d" % [unlocked_count, creatures_cfg.size()]
	if _collection_overlay != null and _collection_overlay.visible:
		_rebuild_collection()


func close_slot_popup() -> void:
	_active_slot_id = ""
	if _slot_backdrop != null:
		_slot_backdrop.visible = false
	if _slot_popup != null:
		_slot_popup.visible = false
	modal_state_changed.emit(is_any_panel_open())


func open_collection() -> void:
	close_slot_popup()
	_collection_open = true
	_rebuild_collection()
	UiTheme.open_modal(_collection_overlay)
	modal_state_changed.emit(true)


func close_collection() -> void:
	_collection_open = false
	UiTheme.close_modal(_collection_overlay)
	modal_state_changed.emit(_slot_popup != null and _slot_popup.visible)


func _count_unlocked_creatures() -> int:
	var count: int = 0
	for item in creatures_cfg:
		if not (item is Dictionary):
			continue
		var creature_cfg: Dictionary = item
		var creature_id: String = str(creature_cfg.get("id", ""))
		if creature_id != "" and GameManager.is_creature_unlocked(biome_id, creature_id):
			count += 1
	return count


func _rebuild_collection() -> void:
	if _collection_grid == null:
		return
	_clear_children(_collection_grid)
	if _collection_title != null:
		_collection_title.text = "Открыто: %d из %d" % [_count_unlocked_creatures(), creatures_cfg.size()]
	for item in creatures_cfg:
		if not (item is Dictionary):
			continue
		var creature_cfg: Dictionary = item
		var creature_id: String = str(creature_cfg.get("id", ""))
		var unlocked: bool = GameManager.is_creature_unlocked(biome_id, creature_id)
		_collection_grid.add_child(_make_creature_card(creature_cfg, unlocked))


func _make_creature_card(creature_cfg: Dictionary, unlocked: bool) -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(360.0, 340.0)
	card.mouse_filter = Control.MOUSE_FILTER_PASS

	var sb := StyleBoxTexture.new()
	sb.texture = UiTheme.load_tex("res://assets/meadow/ui/card_style.webp")
	sb.texture_margin_left = 34.0
	sb.texture_margin_right = 34.0
	sb.texture_margin_top = 34.0
	sb.texture_margin_bottom = 34.0
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 14.0
	sb.content_margin_bottom = 18.0
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	card.add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	if unlocked:
		var preview := TextureRect.new()
		preview.custom_minimum_size = Vector2(180.0, 155.0)
		preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
		preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview.texture = UiTheme.load_tex(str(creature_cfg.get("sprite", "")))
		preview.modulate = Color.WHITE
		vbox.add_child(preview)
	else:
		var preview_slot := CenterContainer.new()
		preview_slot.custom_minimum_size = Vector2(180.0, 155.0)
		preview_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
		preview_slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		preview_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(preview_slot)

		var medallion := PanelContainer.new()
		medallion.custom_minimum_size = Vector2(132.0, 132.0)
		medallion.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var medallion_sb := StyleBoxFlat.new()
		medallion_sb.bg_color = Color(0.84, 0.78, 0.67, 0.92)
		medallion_sb.border_color = Color(0.58, 0.45, 0.30, 0.95)
		medallion_sb.set_border_width_all(4)
		medallion_sb.set_corner_radius_all(66)
		medallion.add_theme_stylebox_override("panel", medallion_sb)
		preview_slot.add_child(medallion)

		var question_label := Label.new()
		question_label.text = "?"
		question_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		question_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		question_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		question_label.add_theme_font_size_override("font_size", 74)
		question_label.add_theme_color_override("font_color", Color(0.45, 0.33, 0.20, 1.0))
		var medallion_font: Font = UiTheme.get_title_font()
		if medallion_font != null:
			question_label.add_theme_font_override("font", medallion_font)
		medallion.add_child(question_label)

	var name_label := Label.new()
	name_label.text = str(creature_cfg.get("title", "")) if unlocked else "???"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(name_label, 26, UiTheme.COL_TEXT_DARK)
	vbox.add_child(name_label)

	var creature_id: String = str(creature_cfg.get("id", ""))
	var action_btn := Button.new()
	action_btn.custom_minimum_size = Vector2(220.0, 64.0)
	action_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	action_btn.focus_mode = Control.FOCUS_NONE
	action_btn.text = ""
	action_btn.mouse_filter = Control.MOUSE_FILTER_PASS
	action_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	vbox.add_child(action_btn)

	var title_font: Font = UiTheme.get_title_font()
	if unlocked:
		_apply_card_button_style(action_btn, "res://assets/meadow/ui/btn_style_green.webp")
		action_btn.disabled = false
		var lbl := Label.new()
		lbl.text = "Эмоция"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.style_label(lbl, 24, UiTheme.COL_TEXT_CREAM, 3, UiTheme.COL_WOOD_BORDER)
		if title_font != null:
			lbl.add_theme_font_override("font", title_font)
		_set_button_center_content(action_btn, lbl)
		action_btn.pressed.connect(func() -> void:
			SettingsManager.vibrate_light()
			AudioManager.play_sfx_id("ui_click")
			close_collection()
			creature_emote_requested.emit(creature_id)
		)
	else:
		_apply_card_button_style(action_btn, "res://assets/meadow/ui/btn_style_locked.webp")
		action_btn.disabled = false
		var unlock_stars: int = int(creature_cfg.get("unlock_stars", 0))
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 6)
		var lock_icon := UiTheme.make_icon_rect("lock", 22)
		row.add_child(lock_icon)
		var cost_lbl := Label.new()
		cost_lbl.text = "Подарок" if unlock_stars <= 0 else ("%d" % unlock_stars)
		cost_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UiTheme.style_label(cost_lbl, 24, UiTheme.COL_TEXT_CREAM, 3, UiTheme.COL_WOOD_BORDER)
		if title_font != null:
			cost_lbl.add_theme_font_override("font", title_font)
		row.add_child(cost_lbl)
		var star := UiTheme.make_icon_rect("star_full", 22)
		row.add_child(star)
		_set_button_center_content(action_btn, row)
		action_btn.pressed.connect(func() -> void:
			if unlock_stars <= 0:
				show_toast("Подарок за 3-й уровень")
			else:
				show_toast("Откроется на %d ★ в наградах" % unlock_stars)
		)

	return card


func toggle_catalog(force_open: Variant = null) -> void:
	return


func is_any_panel_open() -> bool:
	return (_slot_popup != null and _slot_popup.visible) or _collection_open


func close_all_panels() -> bool:
	var was_open: bool = is_any_panel_open()
	if _slot_backdrop != null:
		_slot_backdrop.visible = false
	if _slot_popup != null:
		_slot_popup.visible = false
	_active_slot_id = ""
	if (_collection_overlay != null and _collection_overlay.visible) or _collection_open:
		close_collection()
	_collection_open = false
	modal_state_changed.emit(false)
	return was_open


func _on_slot_backdrop_input(event: InputEvent) -> void:
	var should_close: bool = false
	if event is InputEventScreenTouch:
		should_close = (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		should_close = mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed
	if should_close:
		close_slot_popup()
		get_viewport().set_input_as_handled()


func show_toast(message: String) -> void:
	if _toast_panel == null or _toast_label == null:
		return
	_toast_label.text = message
	_toast_panel.visible = true
	_toast_panel.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.25)
	_toast_tween.tween_callback(func() -> void:
		if _toast_panel != null:
			_toast_panel.visible = false
			_toast_panel.modulate = Color(1.0, 1.0, 1.0, 1.0)
	)


func open_slot_popup(slot_id: String) -> void:
	_active_slot_id = slot_id
	var slot_cfg: Dictionary = _find_slot_cfg(slot_id)
	if slot_cfg.is_empty():
		return
	if _slot_backdrop != null:
		_slot_backdrop.visible = true
	if _slot_popup != null:
		_slot_popup.visible = true
	_rebuild_slot_popup()
	modal_state_changed.emit(is_any_panel_open())


func _find_slot_cfg(slot_id: String) -> Dictionary:
	for item in slots_cfg:
		if item is Dictionary:
			var slot: Dictionary = item
			if str(slot.get("id", "")) == slot_id:
				return slot
	return {}


func _rebuild_slot_popup() -> void:
	if _slot_popup == null or not _slot_popup.visible:
		return
	var slot_cfg: Dictionary = _find_slot_cfg(_active_slot_id)
	if slot_cfg.is_empty():
		return
	var st: Dictionary = GameManager.get_slot_state(biome_id, _active_slot_id)
	var styles: Array = slot_cfg.get("styles", [])
	var is_rare: bool = bool(slot_cfg.get("is_rare", false))
	var owned_styles: Array = st.get("owned_styles", [])
	var selected_style: int = int(st.get("selected_style", -1))
	var unlocked: bool = bool(st.get("unlocked", false))

	var slot_title: String = str(slot_cfg.get("title", ""))
	if _popup_title != null:
		if is_rare:
			_popup_title.text = "★ %s" % slot_title
		else:
			_popup_title.text = slot_title

	_clear_children(_popup_cards_row)
	for i in range(styles.size()):
		var style_value: Variant = styles[i]
		if not (style_value is Dictionary):
			continue
		var style: Dictionary = style_value
		var is_selected: bool = selected_style == i
		var is_owned: bool = owned_styles.has(i)
		var card := _make_style_card(style, i, is_selected, is_owned, is_rare, unlocked)
		_popup_cards_row.add_child(card)


func _make_card_btn_style(tex_path: String, mod: Color = Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = UiTheme.load_tex(tex_path)
	sb.texture_margin_left = 28.0
	sb.texture_margin_right = 28.0
	sb.texture_margin_top = 18.0
	sb.texture_margin_bottom = 18.0
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	sb.modulate_color = mod
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return sb


func _apply_card_button_style(btn: Button, tex_path: String) -> void:
	btn.add_theme_stylebox_override("normal", _make_card_btn_style(tex_path, Color.WHITE))
	btn.add_theme_stylebox_override("hover", _make_card_btn_style(tex_path, Color(1.06, 1.06, 1.06, 1.0)))
	btn.add_theme_stylebox_override("pressed", _make_card_btn_style(tex_path, Color(0.90, 0.90, 0.90, 1.0)))
	btn.add_theme_stylebox_override("disabled", _make_card_btn_style(tex_path, Color(0.95, 0.95, 0.95, 1.0)))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _set_button_center_content(btn: Button, content: Control) -> void:
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(content)


func _make_style_card(style: Dictionary, style_index: int, is_selected: bool, is_owned: bool, is_rare: bool, unlocked: bool) -> Control:
	var wrapper := Control.new()
	wrapper.custom_minimum_size = Vector2(246.0, 338.0)
	wrapper.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	wrapper.add_child(card)

	var sb := StyleBoxTexture.new()
	sb.texture = UiTheme.load_tex("res://assets/meadow/ui/card_style.webp")
	sb.texture_margin_left = 34.0
	sb.texture_margin_right = 34.0
	sb.texture_margin_top = 34.0
	sb.texture_margin_bottom = 34.0
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 14.0
	sb.content_margin_bottom = 18.0
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	var cost: int = int(style.get("cost", 0))
	var is_locked_visual: bool = (is_rare and not is_owned) or ((not is_rare) and (not is_owned) and GameManager.decor_currency < cost)
	if is_locked_visual:
		sb.modulate_color = Color(0.90, 0.87, 0.82, 1.0)
	card.add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var preview := TextureRect.new()
	preview.custom_minimum_size = Vector2(198.0, 158.0)
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.texture = UiTheme.load_tex(str(style.get("sprite", "")))
	vbox.add_child(preview)

	var name_label := Label.new()
	name_label.text = str(style.get("title", "Здание %d" % (style_index + 1)))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(name_label, 22, UiTheme.COL_TEXT_DARK, 0, UiTheme.COL_WOOD_BORDER)
	vbox.add_child(name_label)

	var action_btn := Button.new()
	action_btn.custom_minimum_size = Vector2(204.0, 68.0)
	action_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	action_btn.focus_mode = Control.FOCUS_NONE
	action_btn.text = ""
	action_btn.mouse_filter = Control.MOUSE_FILTER_PASS
	action_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	vbox.add_child(action_btn)

	if is_selected and unlocked:
		_apply_card_button_style(action_btn, "res://assets/meadow/ui/btn_style_green.webp")
		action_btn.disabled = true
		var lbl := Label.new()
		lbl.text = "Установлено"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UiTheme.style_label(lbl, 24, UiTheme.COL_TEXT_CREAM, 3, UiTheme.COL_WOOD_BORDER)
		var title_font: Font = UiTheme.get_title_font()
		if title_font != null:
			lbl.add_theme_font_override("font", title_font)
		_set_button_center_content(action_btn, lbl)
	elif is_owned:
		_apply_card_button_style(action_btn, "res://assets/meadow/ui/btn_style_green.webp")
		action_btn.disabled = false
		var lbl := Label.new()
		lbl.text = "Поставить"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UiTheme.style_label(lbl, 24, UiTheme.COL_TEXT_CREAM, 3, UiTheme.COL_WOOD_BORDER)
		var title_font: Font = UiTheme.get_title_font()
		if title_font != null:
			lbl.add_theme_font_override("font", title_font)
		_set_button_center_content(action_btn, lbl)
		action_btn.pressed.connect(func() -> void:
			slot_style_action.emit(_active_slot_id, style_index)
		)
	elif is_rare:
		_apply_card_button_style(action_btn, "res://assets/meadow/ui/btn_style_locked.webp")
		action_btn.disabled = false
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 6)
		var lock_icon := UiTheme.make_icon_rect("lock", 24)
		row.add_child(lock_icon)
		var lbl := Label.new()
		lbl.text = "Шуфлядка"
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UiTheme.style_label(lbl, 21, UiTheme.COL_TEXT_CREAM, 3, UiTheme.COL_WOOD_BORDER)
		var title_font: Font = UiTheme.get_title_font()
		if title_font != null:
			lbl.add_theme_font_override("font", title_font)
		row.add_child(lbl)
		_set_button_center_content(action_btn, row)
		action_btn.pressed.connect(func() -> void:
			show_toast("Выпадает из шуфлядок")
		)
	elif GameManager.decor_currency >= cost:
		_apply_card_button_style(action_btn, "res://assets/meadow/ui/btn_style_wood.webp")
		action_btn.disabled = false
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 6)
		var cost_lbl := Label.new()
		cost_lbl.text = str(cost)
		cost_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UiTheme.style_label(cost_lbl, 26, UiTheme.COL_TEXT_CREAM, 3, UiTheme.COL_WOOD_BORDER)
		var title_font: Font = UiTheme.get_title_font()
		if title_font != null:
			cost_lbl.add_theme_font_override("font", title_font)
		row.add_child(cost_lbl)
		var star := UiTheme.make_icon_rect("star_full", 26)
		row.add_child(star)
		_set_button_center_content(action_btn, row)
		action_btn.pressed.connect(func() -> void:
			slot_style_action.emit(_active_slot_id, style_index)
		)
	else:
		_apply_card_button_style(action_btn, "res://assets/meadow/ui/btn_style_locked.webp")
		action_btn.disabled = false
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 4)
		var lock_icon := UiTheme.make_icon_rect("lock", 22)
		row.add_child(lock_icon)
		var cost_lbl := Label.new()
		cost_lbl.text = str(cost)
		cost_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UiTheme.style_label(cost_lbl, 24, Color(0.92, 0.88, 0.82, 1.0), 3, UiTheme.COL_WOOD_BORDER)
		var title_font: Font = UiTheme.get_title_font()
		if title_font != null:
			cost_lbl.add_theme_font_override("font", title_font)
		row.add_child(cost_lbl)
		var star := UiTheme.make_icon_rect("star_full", 24)
		row.add_child(star)
		_set_button_center_content(action_btn, row)
		action_btn.pressed.connect(func() -> void:
			show_toast("Недостаточно декор-очков")
		)

	if is_selected and unlocked:
		var badge := PanelContainer.new()
		badge.name = "SelectedBadge"
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.custom_minimum_size = Vector2(36.0, 36.0)
		badge.size = Vector2(36.0, 36.0)
		badge.anchor_left = 1.0
		badge.anchor_right = 1.0
		badge.anchor_top = 0.0
		badge.anchor_bottom = 0.0
		badge.offset_left = -44.0
		badge.offset_right = -8.0
		badge.offset_top = 8.0
		badge.offset_bottom = 44.0
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		var badge_sb := StyleBoxFlat.new()
		badge_sb.bg_color = Color(0.95, 0.91, 0.80, 1.0)
		badge_sb.border_color = UiTheme.COL_WOOD_BORDER
		badge_sb.set_border_width_all(2)
		badge_sb.set_corner_radius_all(18)
		badge.add_theme_stylebox_override("panel", badge_sb)
		wrapper.add_child(badge)

		var check := Label.new()
		check.text = "✓"
		check.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		check.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		check.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.style_label(check, 22, Color(0.24, 0.56, 0.22, 1.0), 0, UiTheme.COL_WOOD_BORDER)
		badge.add_child(check)

	return wrapper


func _clear_children(node: Node) -> void:
	if node == null:
		return
	for child in node.get_children():
		child.queue_free()
