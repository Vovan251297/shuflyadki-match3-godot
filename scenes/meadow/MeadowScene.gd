extends Control

const WORLD_MAP_PATH := "res://scenes/world_map/WorldMap.tscn"
const BIOME_SCENES := {
	1: "res://scenes/meadow/biomes/MeadowBiome1.tscn",
	2: "res://scenes/meadow/biomes/MeadowBiome2.tscn",
}

var _is_placeholder: bool = false


func _ready() -> void:
	var biome_id: int = GameManager.selected_biome_id
	AudioManager.play_menu_music(biome_id)
	if BIOME_SCENES.has(biome_id):
		var packed := ResourceLoader.load(str(BIOME_SCENES[biome_id])) as PackedScene
		if packed != null:
			mouse_filter = Control.MOUSE_FILTER_IGNORE
			var instance := packed.instantiate()
			add_child(instance)
			return
	_is_placeholder = true
	_build_placeholder_ui()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _is_placeholder:
		_on_back_pressed()


func _build_placeholder_ui() -> void:
	var bg := TextureRect.new()
	bg.name = "Background"
	bg.texture = UiTheme.load_tex("res://assets/ui/backgrounds/card_biome_1_meadows.webp")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var scrim := ColorRect.new()
	scrim.name = "Scrim"
	scrim.color = Color(0.08, 0.06, 0.04, 0.42)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var safe := MarginContainer.new()
	safe.name = "SafeArea"
	add_child(safe)
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var insets := UiTheme.get_safe_insets(get_viewport())
	safe.add_theme_constant_override("margin_left", int(insets["left"]))
	safe.add_theme_constant_override("margin_right", int(insets["right"]))
	safe.add_theme_constant_override("margin_top", int(insets["top"]))
	safe.add_theme_constant_override("margin_bottom", int(insets["bottom"]))

	var layout := VBoxContainer.new()
	layout.name = "Layout"
	layout.add_theme_constant_override("separation", 18)
	safe.add_child(layout)

	_build_top_bar(layout)
	_build_content(layout)


func _build_top_bar(parent: VBoxContainer) -> void:
	var top := HBoxContainer.new()
	top.name = "TopBar"
	top.add_theme_constant_override("separation", 14)
	parent.add_child(top)

	var back := Button.new()
	back.name = "BackButton"
	UiTheme.style_back_button(back, 144.0)
	back.pressed.connect(_on_back_pressed)
	top.add_child(back)


func _build_content(parent: VBoxContainer) -> void:
	var center := CenterContainer.new()
	center.name = "Center"
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(center)

	var content := VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 18)
	center.add_child(content)

	var title := Label.new()
	title.name = "Title"
	title.text = "В разработке"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(title, 56, UiTheme.COL_TEXT_CREAM, 8, Color(0.14, 0.09, 0.05, 0.85))
	content.add_child(title)

	var subtitle := Label.new()
	subtitle.name = "Subtitle"
	subtitle.text = "Лужайка этого биома появится в следующих обновлениях"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.custom_minimum_size = Vector2(760, 0)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(subtitle, 30, Color(0.96, 0.92, 0.84, 0.92), 4, Color(0.14, 0.09, 0.05, 0.72))
	content.add_child(subtitle)

	var back_btn := Button.new()
	back_btn.name = "BackAction"
	back_btn.text = "Назад"
	back_btn.custom_minimum_size = Vector2(280, 96)
	back_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiTheme.style_button(back_btn, true, 34)
	back_btn.pressed.connect(_on_back_pressed)
	content.add_child(back_btn)


func _on_back_pressed() -> void:
	SettingsManager.vibrate_light()
	UiTheme.transition_to_scene(get_tree(), WORLD_MAP_PATH)
