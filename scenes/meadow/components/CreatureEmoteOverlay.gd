class_name CreatureEmoteOverlay
extends CanvasLayer

const BLUR_SHADER_CODE := """shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float blur_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint_color : source_color = vec4(0.04, 0.06, 0.05, 0.34);

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * (7.5 * blur_amount);
	vec4 acc = texture(screen_texture, SCREEN_UV) * 4.0;
	acc += texture(screen_texture, clamp(SCREEN_UV + vec2(-px.x, -px.y), vec2(0.002), vec2(0.998))) * 1.0;
	acc += texture(screen_texture, clamp(SCREEN_UV + vec2(0.0, -px.y), vec2(0.002), vec2(0.998))) * 2.0;
	acc += texture(screen_texture, clamp(SCREEN_UV + vec2(px.x, -px.y), vec2(0.002), vec2(0.998))) * 1.0;
	acc += texture(screen_texture, clamp(SCREEN_UV + vec2(-px.x, 0.0), vec2(0.002), vec2(0.998))) * 2.0;
	acc += texture(screen_texture, clamp(SCREEN_UV + vec2(px.x, 0.0), vec2(0.002), vec2(0.998))) * 2.0;
	acc += texture(screen_texture, clamp(SCREEN_UV + vec2(-px.x, px.y), vec2(0.002), vec2(0.998))) * 1.0;
	acc += texture(screen_texture, clamp(SCREEN_UV + vec2(0.0, px.y), vec2(0.002), vec2(0.998))) * 2.0;
	acc += texture(screen_texture, clamp(SCREEN_UV + vec2(px.x, px.y), vec2(0.002), vec2(0.998))) * 1.0;
	vec2 px2 = px * 2.1;
	acc += texture(screen_texture, clamp(SCREEN_UV + vec2(-px2.x, 0.0), vec2(0.002), vec2(0.998))) * 1.0;
	acc += texture(screen_texture, clamp(SCREEN_UV + vec2(px2.x, 0.0), vec2(0.002), vec2(0.998))) * 1.0;
	acc += texture(screen_texture, clamp(SCREEN_UV + vec2(0.0, -px2.y), vec2(0.002), vec2(0.998))) * 1.0;
	acc += texture(screen_texture, clamp(SCREEN_UV + vec2(0.0, px2.y), vec2(0.002), vec2(0.998))) * 1.0;
	vec4 blurred = acc / 20.0;
	COLOR = vec4(mix(blurred.rgb, tint_color.rgb, tint_color.a * blur_amount), 1.0);
}
"""

const FALLBACK_CENTER := Vector2(540.0, 880.0)
const CENTER_FACTOR := Vector2(0.5, 0.46)
const CREATURE_TAP_RADIUS := 260.0
const PANEL_BOTTOM_OFFSET := 130.0
const PANEL_SLIDE_OFFSET := 64.0
const FINAL_PIVOT_SCALE := 1.25
const START_PIVOT_SCALE := Vector2(0.32, 0.32)
const CLOSE_PIVOT_SCALE := Vector2(0.30, 0.30)
const INTRO_DURATION := 0.36
const CLOSE_DURATION := 0.26
const INFO_PANEL_DELAY := 0.14
const INFO_PANEL_DURATION := 0.30

static var _emote_frames_cache: Dictionary = {}
static var _cached_grass_tex: Texture2D = null
static var _cached_shadow_tex: Texture2D = null

var _root: Control = null
var _blur_rect: ColorRect = null
var _blur_mat: ShaderMaterial = null
var _stage: Node2D = null
var _pivot: Node2D = null
var _grass_patch: Sprite2D = null
var _creature_shadow: Sprite2D = null
var _anim_sprite: AnimatedSprite2D = null
var _creature_tap_btn: Button = null
var _info_panel: PanelContainer = null
var _name_label: Label = null
var _emote_label: Label = null

var _start_screen_pos: Vector2 = Vector2.ZERO
var _center_pos: Vector2 = FALLBACK_CENTER
var _on_closed: Callable = Callable()
var _closing: bool = false
var _intro_tween: Tween = null
var _bounce_tween: Tween = null
var _close_tween: Tween = null


func _ready() -> void:
	layer = 40
	if _root == null:
		_build_ui()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		if _closing:
			return
		close_overlay()


static func _get_emote_frames(creature_cfg: Dictionary) -> SpriteFrames:
	var creature_id: String = str(creature_cfg.get("id", ""))
	if _emote_frames_cache.has(creature_id):
		var cached := _emote_frames_cache[creature_id] as SpriteFrames
		if cached != null:
			return cached
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	var emote_path: String = str(creature_cfg.get("emote", ""))
	var emote_cols: int = int(creature_cfg.get("emote_cols", 6))
	var emote_rows: int = int(creature_cfg.get("emote_rows", 5))
	var emote_fps: float = float(creature_cfg.get("emote_fps", 10))
	if not MeadowCreature.add_atlas_animation(frames, "emote", emote_path, emote_cols, emote_rows, emote_fps, false):
		return null
	_emote_frames_cache[creature_id] = frames
	return frames


static func _make_grass_patch_texture() -> Texture2D:
	if _cached_grass_tex != null:
		return _cached_grass_tex
	var w: int = 380
	var h: int = 140
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx: float = float(w) * 0.5
	var cy: float = float(h) * 0.5
	var radius_x: float = float(w) * 0.5
	var radius_y: float = float(h) * 0.5
	var center_col := Color(0.54, 0.77, 0.34)
	var edge_col := Color(0.35, 0.58, 0.23)
	for y in range(h):
		for x in range(w):
			var nx: float = (float(x) + 0.5 - cx) / radius_x
			var ny: float = (float(y) + 0.5 - cy) / radius_y
			var dist: float = sqrt(nx * nx + ny * ny)
			var ang: float = atan2(ny, nx)
			var r_mod: float = 1.0 + 0.05 * sin(ang * 7.0) + 0.03 * cos(ang * 13.0)
			var edge_t: float = dist / maxf(0.001, r_mod)
			var alpha: float = 1.0 - smoothstep(0.80, 1.0, edge_t)
			if alpha <= 0.001:
				img.set_pixel(x, y, Color(edge_col.r, edge_col.g, edge_col.b, 0.0))
				continue
			var col: Color = center_col.lerp(edge_col, smoothstep(0.0, 1.0, edge_t))
			var fx: float = float(x)
			var fy: float = float(y)
			var grain: float = sin(fx * 0.37 + fy * 0.71) * 0.5 + sin(fx * 0.93 - fy * 0.53) * 0.5
			var light: float = maxf(0.0, sin(fx * 0.61 + fy * 0.47) * sin(fy * 0.89 - fx * 0.33))
			var blade: float = maxf(0.0, sin(fx * 1.31 + fy * 0.19) * sin(fy * 1.17 - fx * 0.43))
			col.r = clampf(col.r + grain * 0.022 + light * 0.045 + blade * 0.02, 0.0, 1.0)
			col.g = clampf(col.g + grain * 0.026 + light * 0.055 + blade * 0.03, 0.0, 1.0)
			col.b = clampf(col.b + grain * 0.014 + light * 0.028 + blade * 0.012, 0.0, 1.0)
			col.a = alpha
			img.set_pixel(x, y, col)
	_cached_grass_tex = ImageTexture.create_from_image(img)
	return _cached_grass_tex


static func _make_shadow_texture() -> Texture2D:
	if _cached_shadow_tex != null:
		return _cached_shadow_tex
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.10, 0.19, 0.07, 0.36),
		Color(0.10, 0.19, 0.07, 0.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 128
	tex.height = 128
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	_cached_shadow_tex = tex
	return _cached_shadow_tex


func _compute_center() -> Vector2:
	if is_inside_tree() and get_viewport() != null:
		var vr: Vector2 = get_viewport().get_visible_rect().size
		if vr.x > 1.0 and vr.y > 1.0:
			return vr * CENTER_FACTOR
	return FALLBACK_CENTER


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_blur_rect = ColorRect.new()
	_blur_rect.name = "BlurRect"
	_blur_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blur_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_blur_rect.color = Color.WHITE
	_blur_mat = ShaderMaterial.new()
	var blur_shader := Shader.new()
	blur_shader.code = BLUR_SHADER_CODE
	_blur_mat.shader = blur_shader
	_blur_mat.set_shader_parameter("blur_amount", 0.0)
	_blur_mat.set_shader_parameter("tint_color", Color(0.04, 0.06, 0.05, 0.34))
	_blur_rect.material = _blur_mat
	_blur_rect.gui_input.connect(_on_backdrop_input)
	_root.add_child(_blur_rect)

	_stage = Node2D.new()
	_stage.name = "Stage"
	_root.add_child(_stage)

	_pivot = Node2D.new()
	_pivot.name = "Pivot"
	_pivot.position = FALLBACK_CENTER
	_stage.add_child(_pivot)

	_grass_patch = Sprite2D.new()
	_grass_patch.name = "GrassPatch"
	_grass_patch.centered = true
	_grass_patch.z_index = 0
	_grass_patch.position = Vector2(0.0, 166.0)
	_grass_patch.texture = _make_grass_patch_texture()
	_pivot.add_child(_grass_patch)

	_creature_shadow = Sprite2D.new()
	_creature_shadow.name = "CreatureShadow"
	_creature_shadow.centered = true
	_creature_shadow.z_index = 1
	_creature_shadow.position = Vector2(0.0, 160.0)
	_creature_shadow.scale = Vector2(3.2, 0.95)
	_creature_shadow.texture = _make_shadow_texture()
	_pivot.add_child(_creature_shadow)

	_anim_sprite = AnimatedSprite2D.new()
	_anim_sprite.name = "AnimSprite"
	_anim_sprite.z_index = 2
	_anim_sprite.centered = true
	_pivot.add_child(_anim_sprite)

	_creature_tap_btn = Button.new()
	_creature_tap_btn.name = "CreatureTapButton"
	_creature_tap_btn.text = ""
	_creature_tap_btn.flat = true
	_creature_tap_btn.focus_mode = Control.FOCUS_NONE
	_creature_tap_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_creature_tap_btn.position = FALLBACK_CENTER - Vector2(CREATURE_TAP_RADIUS, CREATURE_TAP_RADIUS)
	_creature_tap_btn.size = Vector2(CREATURE_TAP_RADIUS * 2.0, CREATURE_TAP_RADIUS * 2.0)
	for style_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		_creature_tap_btn.add_theme_stylebox_override(str(style_name), StyleBoxEmpty.new())
	_creature_tap_btn.pressed.connect(_on_creature_tap_pressed)
	_root.add_child(_creature_tap_btn)

	_info_panel = PanelContainer.new()
	_info_panel.name = "InfoPanel"
	_info_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_info_panel.custom_minimum_size = Vector2(720.0, 0.0)
	_info_panel.add_theme_stylebox_override("panel", UiTheme.make_framed_parchment_panel(30, 20))
	_info_panel.anchor_left = 0.5
	_info_panel.anchor_right = 0.5
	_info_panel.anchor_top = 1.0
	_info_panel.anchor_bottom = 1.0
	_info_panel.offset_left = -360.0
	_info_panel.offset_right = 360.0
	_info_panel.offset_top = -PANEL_BOTTOM_OFFSET
	_info_panel.offset_bottom = -PANEL_BOTTOM_OFFSET
	_info_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_info_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_info_panel.visible = false
	_root.add_child(_info_panel)

	var vbox := VBoxContainer.new()
	vbox.name = "Content"
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 10)
	_info_panel.add_child(vbox)

	_name_label = Label.new()
	_name_label.name = "NameLabel"
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_font: Font = UiTheme.get_title_font()
	if title_font != null:
		_name_label.add_theme_font_override("font", title_font)
	UiTheme.style_label(_name_label, 42, UiTheme.COL_TEXT_DARK)
	vbox.add_child(_name_label)

	_emote_label = Label.new()
	_emote_label.name = "EmoteLabel"
	_emote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_emote_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_emote_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_emote_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(_emote_label, 28, Color(0.42, 0.27, 0.14, 1.0))
	vbox.add_child(_emote_label)

	var buttons_row := HBoxContainer.new()
	buttons_row.name = "ButtonsRow"
	buttons_row.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons_row.add_theme_constant_override("separation", 18)
	vbox.add_child(buttons_row)

	var replay_btn := Button.new()
	replay_btn.name = "ReplayButton"
	replay_btn.text = "Ещё раз"
	replay_btn.custom_minimum_size = Vector2(280.0, 88.0)
	replay_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(replay_btn, true, 28)
	replay_btn.pressed.connect(_replay_emote)
	buttons_row.add_child(replay_btn)

	var close_btn := Button.new()
	close_btn.name = "CloseButton"
	close_btn.text = "На лужайку"
	close_btn.custom_minimum_size = Vector2(280.0, 88.0)
	close_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(close_btn, false, 28)
	close_btn.pressed.connect(close_overlay)
	buttons_row.add_child(close_btn)


func show_emote(creature_cfg: Dictionary, start_screen_pos: Vector2, on_closed: Callable = Callable()) -> void:
	if _root == null:
		_build_ui()
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	if _bounce_tween != null and _bounce_tween.is_valid():
		_bounce_tween.kill()
	if _close_tween != null and _close_tween.is_valid():
		_close_tween.kill()

	_start_screen_pos = start_screen_pos
	_on_closed = on_closed
	_closing = false
	_center_pos = _compute_center()

	if _name_label != null:
		_name_label.text = str(creature_cfg.get("title", creature_cfg.get("id", "")))
	if _emote_label != null:
		_emote_label.text = str(creature_cfg.get("emote_title", ""))

	var frames: SpriteFrames = _get_emote_frames(creature_cfg)
	if _anim_sprite != null:
		_anim_sprite.sprite_frames = frames
		_anim_sprite.stop()
		_anim_sprite.frame = 0
		if frames != null and frames.has_animation("emote"):
			_anim_sprite.play("emote")

	_blur_mat.set_shader_parameter("blur_amount", 0.0)
	_pivot.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_pivot.position = _start_screen_pos
	_pivot.scale = START_PIVOT_SCALE
	_pivot.visible = true

	if _creature_tap_btn != null:
		_creature_tap_btn.disabled = false
		_creature_tap_btn.mouse_filter = Control.MOUSE_FILTER_STOP
		_creature_tap_btn.position = _center_pos - Vector2(CREATURE_TAP_RADIUS, CREATURE_TAP_RADIUS)
		_creature_tap_btn.size = Vector2(CREATURE_TAP_RADIUS * 2.0, CREATURE_TAP_RADIUS * 2.0)

	if _info_panel != null:
		_info_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		_info_panel.visible = true
		_info_panel.modulate.a = 0.0
		_info_panel.offset_top = -PANEL_BOTTOM_OFFSET + PANEL_SLIDE_OFFSET
		_info_panel.offset_bottom = -PANEL_BOTTOM_OFFSET + PANEL_SLIDE_OFFSET

	_intro_tween = create_tween()
	_intro_tween.set_parallel(true)
	_intro_tween.tween_property(_blur_mat, "shader_parameter/blur_amount", 1.0, INTRO_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_property(_pivot, "position", _center_pos, INTRO_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_property(_pivot, "scale", Vector2(FINAL_PIVOT_SCALE, FINAL_PIVOT_SCALE), INTRO_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _info_panel != null:
		_intro_tween.tween_property(_info_panel, "modulate:a", 1.0, INFO_PANEL_DURATION).set_delay(INFO_PANEL_DELAY).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_intro_tween.tween_property(_info_panel, "offset_top", -PANEL_BOTTOM_OFFSET, INFO_PANEL_DURATION).set_delay(INFO_PANEL_DELAY).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_intro_tween.tween_property(_info_panel, "offset_bottom", -PANEL_BOTTOM_OFFSET, INFO_PANEL_DURATION).set_delay(INFO_PANEL_DELAY).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_intro_tween.chain().tween_callback(_play_pivot_bounce)

	AudioManager.play_sfx_id("match")
	SettingsManager.vibrate_light()


func _replay_emote() -> void:
	if _closing:
		return
	if _intro_tween != null and _intro_tween.is_valid() and _intro_tween.is_running():
		return
	if _anim_sprite != null and _anim_sprite.sprite_frames != null and _anim_sprite.sprite_frames.has_animation("emote"):
		_anim_sprite.stop()
		_anim_sprite.frame = 0
		_anim_sprite.play("emote")
	_play_pivot_bounce()
	AudioManager.play_sfx_id("grass_pop")
	SettingsManager.vibrate_light()


func _play_pivot_bounce() -> void:
	if _pivot == null:
		return
	if _bounce_tween != null and _bounce_tween.is_valid():
		_bounce_tween.kill()
	var light_scale: float = FINAL_PIVOT_SCALE * 0.92
	var pop_scale: float = FINAL_PIVOT_SCALE * 1.08
	var final_scale: Vector2 = Vector2(FINAL_PIVOT_SCALE, FINAL_PIVOT_SCALE)
	_bounce_tween = create_tween()
	_bounce_tween.tween_property(_pivot, "scale", Vector2(light_scale, light_scale), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bounce_tween.tween_property(_pivot, "scale", Vector2(pop_scale, pop_scale), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bounce_tween.tween_property(_pivot, "scale", final_scale, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func close_overlay() -> void:
	if _closing:
		return
	_closing = true
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	if _bounce_tween != null and _bounce_tween.is_valid():
		_bounce_tween.kill()
	if _anim_sprite != null:
		_anim_sprite.stop()
	if _creature_tap_btn != null:
		_creature_tap_btn.disabled = true
		_creature_tap_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _info_panel != null:
		_info_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _close_tween != null and _close_tween.is_valid():
		_close_tween.kill()
	_close_tween = create_tween()
	_close_tween.set_parallel(true)
	if _info_panel != null:
		_close_tween.tween_property(_info_panel, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _pivot != null:
		_close_tween.tween_property(_pivot, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_close_tween.tween_property(_pivot, "position", _start_screen_pos, CLOSE_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_close_tween.tween_property(_pivot, "scale", CLOSE_PIVOT_SCALE, CLOSE_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if _blur_mat != null:
		_close_tween.tween_property(_blur_mat, "shader_parameter/blur_amount", 0.0, CLOSE_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_close_tween.chain().tween_callback(_finish_close)


func _finish_close() -> void:
	if _on_closed.is_valid():
		_on_closed.call()
	queue_free()


func _is_tap_press(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		return mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	return false


func _on_backdrop_input(event: InputEvent) -> void:
	if _closing:
		return
	if not _is_tap_press(event):
		return
	var pos := Vector2.ZERO
	if event is InputEventMouseButton:
		pos = (event as InputEventMouseButton).position
	elif event is InputEventScreenTouch:
		pos = (event as InputEventScreenTouch).position
	if _pivot != null and pos.distance_to(_pivot.position) <= CREATURE_TAP_RADIUS:
		_replay_emote()
	else:
		close_overlay()


func _on_creature_tap_pressed() -> void:
	if _closing:
		return
	_replay_emote()
