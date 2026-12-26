extends Control

const BIOME_SELECT_PATH := "res://scenes/world_map/BiomeSelect.tscn"

var _logo_holder: Control
var _status_label: Label
var _settings_overlay: ColorRect
var _about_overlay: ColorRect
var _music_check: CheckButton
var _sfx_check: CheckButton
var _haptics_check: CheckButton
var _hints_check: CheckButton


func _ready() -> void:
	AudioManager.play_menu_music()
	_build_background()
	_build_main_layout()
	_build_settings_modal()
	_build_about_modal()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _settings_overlay != null and _settings_overlay.visible:
			_close_settings()
		elif _about_overlay != null and _about_overlay.visible:
			_close_about()
		else:
			get_tree().quit()


func _build_background() -> void:
	# Layer 0: full-bleed illustrated base.
	var bg_base := TextureRect.new()
	bg_base.name = "BgBase"
	bg_base.texture = UiTheme.load_tex("res://assets/ui/backgrounds/card_biome_1_meadows.webp")
	bg_base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_base.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_base)
	bg_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Subtle bottom tint for readability.
	var scrim := ColorRect.new()
	scrim.name = "BgScrim"
	scrim.color = Color(0.06, 0.04, 0.02, 0.14)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_main_layout() -> void:
	var margin := MarginContainer.new()
	margin.name = "SafeArea"
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var insets := UiTheme.get_safe_insets(get_viewport())
	margin.add_theme_constant_override("margin_left", int(insets["left"]))
	margin.add_theme_constant_override("margin_right", int(insets["right"]))
	margin.add_theme_constant_override("margin_top", int(insets["top"]))
	margin.add_theme_constant_override("margin_bottom", int(insets["bottom"]))

	var root := VBoxContainer.new()
	root.name = "Layout"
	root.add_theme_constant_override("separation", 16)
	margin.add_child(root)

	_build_logo(root)

	# Middle expanding space.
	var center_spacer := Control.new()
	center_spacer.name = "CenterSpacer"
	center_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center_spacer)

	_build_buttons(root)

	_status_label = Label.new()
	_status_label.name = "StatusLabel"
	_status_label.text = ""
	_status_label.visible = false
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.style_label(_status_label, 26, Color(0.99, 0.96, 0.88, 0.92), 4, Color(0.20, 0.12, 0.06, 0.55))
	root.add_child(_status_label)

	var version_pill := PanelContainer.new()
	version_pill.name = "VersionPill"
	version_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pill_style := StyleBoxFlat.new()
	pill_style.bg_color = Color(0.14, 0.09, 0.05, 0.58)
	pill_style.set_corner_radius_all(14)
	pill_style.content_margin_left = 14.0
	pill_style.content_margin_right = 14.0
	pill_style.content_margin_top = 4.0
	pill_style.content_margin_bottom = 4.0
	version_pill.add_theme_stylebox_override("panel", pill_style)
	root.add_child(version_pill)

	var version := Label.new()
	version.name = "VersionLabel"
	version.text = "v0.4.0 • Godot 4.7"
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(version, 24, Color(0.99, 0.96, 0.88, 0.72), 4, Color(0.20, 0.12, 0.06, 0.45))
	version_pill.add_child(version)


func _build_logo(root: VBoxContainer) -> void:
	var top_spacer := Control.new()
	top_spacer.name = "TopBreathingSpacer"
	top_spacer.custom_minimum_size = Vector2(0.0, 96.0)
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_spacer)

	var slot := Control.new()
	slot.name = "LogoSlot"
	slot.custom_minimum_size = Vector2(900, 350)
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(slot)

	_logo_holder = Control.new()
	_logo_holder.name = "LogoHolder"
	_logo_holder.size = Vector2(900, 350)
	slot.add_child(_logo_holder)

	var logo := TextureRect.new()
	logo.name = "Logo"
	logo.texture = UiTheme.load_tex("res://assets/ui/kit/logo_shuflyatki.webp")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(900, 350)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_holder.add_child(logo)
	logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_buttons(root: VBoxContainer) -> void:
	var buttons := VBoxContainer.new()
	buttons.name = "Buttons"
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	buttons.add_theme_constant_override("separation", 24)
	root.add_child(buttons)

	var play_btn := Button.new()
	play_btn.name = "PlayButton"
	play_btn.text = "Играть"
	play_btn.custom_minimum_size = Vector2(760.0, 224.0)
	play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiTheme.style_button(play_btn, true, 62)
	play_btn.pressed.connect(_on_play_pressed)
	buttons.add_child(play_btn)

	var settings_btn := Button.new()
	settings_btn.name = "SettingsButton"
	settings_btn.text = "Настройки"
	settings_btn.custom_minimum_size = Vector2(660.0, 192.0)
	settings_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiTheme.style_button(settings_btn, false, 50)
	settings_btn.pressed.connect(_open_settings)
	buttons.add_child(settings_btn)

	var about_btn := Button.new()
	about_btn.name = "AboutButton"
	about_btn.text = "О приложении"
	about_btn.custom_minimum_size = Vector2(660.0, 192.0)
	about_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiTheme.style_button(about_btn, false, 50)
	about_btn.pressed.connect(_open_about)
	buttons.add_child(about_btn)


func _build_settings_modal() -> void:
	var shell := UiTheme.make_modal_shell(self, "Настройки")
	_settings_overlay = shell["overlay"]
	var content: VBoxContainer = shell["content"]
	content.name = "SettingsContent"

	_music_check = _add_setting_row(content, "Музыка", SettingsManager.music_enabled)
	_music_check.toggled.connect(_on_music_toggled)

	_sfx_check = _add_setting_row(content, "Звуковые эффекты", SettingsManager.sfx_enabled)
	_sfx_check.toggled.connect(_on_sfx_toggled)

	_haptics_check = _add_setting_row(content, "Вибрация", SettingsManager.haptics_enabled)
	_haptics_check.toggled.connect(_on_haptics_toggled)

	_hints_check = _add_setting_row(content, "Подсказки в игре", SettingsManager.hints_enabled)
	_hints_check.toggled.connect(_on_hints_toggled)

	var close_btn := _make_button("Закрыть", true, 36, Vector2(440.0, 106.0))
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(_close_settings)
	content.add_child(close_btn)


func _build_about_modal() -> void:
	var shell := UiTheme.make_modal_shell(self, "О приложении")
	_about_overlay = shell["overlay"]
	var content: VBoxContainer = shell["content"]
	content.name = "AboutContent"

	var info := Label.new()
	info.name = "Info"
	info.text = "«Шуфлятки» — уютная казуальная игра «три в ряд».\n\nВерсия: 0.1.0 (Прототип)\nАвтор: VSDev\nДвижок: Godot 4 (GDScript)\n\nБез жизней, таймеров ожидания и внутриигровых покупок."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_label(info, 30, UiTheme.COL_TEXT_DARK)
	content.add_child(info)

	var close_btn := _make_button("Закрыть", true, 36, Vector2(440.0, 106.0))
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(_close_about)
	content.add_child(close_btn)


func _add_setting_row(parent: VBoxContainer, label_text: String, initial: bool) -> CheckButton:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiTheme.style_label(lbl, 34, UiTheme.COL_TEXT_DARK)
	row.add_child(lbl)

	var check := CheckButton.new()
	check.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	check.set_pressed_no_signal(initial)
	UiTheme.style_toggle(check)
	row.add_child(check)
	return check


func _make_button(text: String, primary: bool, font_size: int, min_size: Vector2) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_size
	btn.size_flags_horizontal = Control.SIZE_FILL
	UiTheme.style_button(btn, primary, font_size)
	return btn


func _open_settings() -> void:
	if _settings_overlay == null:
		return
	_music_check.set_pressed_no_signal(SettingsManager.music_enabled)
	UiTheme.sync_toggle_visual(_music_check, false)
	_sfx_check.set_pressed_no_signal(SettingsManager.sfx_enabled)
	UiTheme.sync_toggle_visual(_sfx_check, false)
	_haptics_check.set_pressed_no_signal(SettingsManager.haptics_enabled)
	UiTheme.sync_toggle_visual(_haptics_check, false)
	_hints_check.set_pressed_no_signal(SettingsManager.hints_enabled)
	UiTheme.sync_toggle_visual(_hints_check, false)
	UiTheme.open_modal(_settings_overlay)


func _close_settings() -> void:
	UiTheme.close_modal(_settings_overlay)


func _on_music_toggled(pressed: bool) -> void:
	SettingsManager.set_music_enabled(pressed)
	SettingsManager.vibrate_light()


func _on_sfx_toggled(pressed: bool) -> void:
	SettingsManager.set_sfx_enabled(pressed)
	SettingsManager.vibrate_light()


func _on_haptics_toggled(pressed: bool) -> void:
	SettingsManager.set_haptics_enabled(pressed)
	SettingsManager.vibrate_light()


func _on_hints_toggled(pressed: bool) -> void:
	SettingsManager.set_hints_enabled(pressed)
	SettingsManager.vibrate_light()


func _open_about() -> void:
	if _about_overlay == null:
		return
	UiTheme.open_modal(_about_overlay)


func _close_about() -> void:
	UiTheme.close_modal(_about_overlay)


func _on_play_pressed() -> void:
	SettingsManager.vibrate_light()
	if ResourceLoader.exists(BIOME_SELECT_PATH):
		UiTheme.transition_to_scene(get_tree(), BIOME_SELECT_PATH)
	else:
		_status_label.text = "Карта биомов ещё в разработке"
		_status_label.visible = true
