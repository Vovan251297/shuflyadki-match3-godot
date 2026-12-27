class_name DrawerOpenPopup
extends CanvasLayer

const CABINET_CLOSED_PATH := "res://assets/ui/drawers/cabinet_closed.webp"
const CABINET_OPEN_PATH := "res://assets/ui/drawers/cabinet_open.webp"
const TIER_ICON_PATHS := {
	"common": "res://assets/ui/drawers/drawer_common.webp",
	"star": "res://assets/ui/drawers/drawer_star.webp",
	"boss": "res://assets/ui/drawers/drawer_boss.webp",
}

const BLUR_SHADER_CODE := """shader_type canvas_item;
uniform float blur_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * (1.8 * blur_amount);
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

var _root: Control
var _backdrop: ColorRect

var _stage_vp: SubViewport
var _stage_root: Node2D
var _cabinet_pivot: Node2D
var _cabinet_sprite: Sprite2D
var _glow_anchor: Node2D
var _sunburst: Sprite2D
var _halo: Sprite2D
var _sparks: CPUParticles2D
var _dust_particles: CPUParticles2D

var _blur_vp: SubViewport
var _stage_blurred: TextureRect
var _stage_sharp: TextureRect

var _modal_center: CenterContainer
var _modal_panel: PanelContainer
var _tier_icon: TextureRect
var _card_preview: TextureRect = null
var _title_label: Label
var _lines_box: VBoxContainer
var _claim_btn: Button

var _seq_tween: Tween
var _blur_tween: Tween
var _modal_tween: Tween
var _shake_tween: Tween

var _on_closed: Callable = Callable()
var _modal_revealed: bool = false
var _closing: bool = false
var _intro_started: bool = false
var _glow_active: bool = false
var _glow_time: float = 0.0
var _halo_pulse_enabled: bool = false

var _pending_title: String = ""
var _pending_lines: Array[String] = []
var _pending_tier: String = "common"
var _pending_callback: Callable = Callable()
var _pending_icon_path: String = ""
var _pending_card_path: String = ""
var _has_pending: bool = false

static var _cached_sunburst_tex: Texture2D = null
static var _cached_halo_tex: Texture2D = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		if _closing:
			return
		if not _modal_revealed:
			_skip_to_modal()
		else:
			_on_claim_pressed()


func _ready() -> void:
	layer = 50
	_build_ui()
	if _has_pending:
		_play_intro()
	elif get_tree() != null and get_tree().current_scene == self:
		show_reward(
			"Супер-Шуфлядка I",
			["+1 Супер-крест", "+120 серебра"],
			"star"
		)
		_play_intro()


func show_reward(reward_title: String, reward_lines: Array[String], drawer_tier: String = "common", on_closed: Callable = Callable(), custom_icon_path: String = "", card_texture_path: String = "") -> void:
	_pending_title = reward_title
	_pending_lines = reward_lines.duplicate()
	_pending_tier = drawer_tier
	_pending_callback = on_closed
	_pending_icon_path = custom_icon_path
	_pending_card_path = card_texture_path
	_has_pending = true
	if is_node_ready():
		_play_intro()


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.color = Color(0.06, 0.04, 0.03, 0.0)
	_backdrop.gui_input.connect(_on_stage_input)
	_root.add_child(_backdrop)

	_build_stage()
	_build_modal()


func _build_stage() -> void:
	_stage_vp = SubViewport.new()
	_stage_vp.name = "StageVP"
	_stage_vp.size = Vector2i(1080, 1920)
	_stage_vp.transparent_bg = true
	_stage_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_root.add_child(_stage_vp)

	_stage_root = Node2D.new()
	_stage_root.name = "StageRoot"
	_stage_vp.add_child(_stage_root)

	_cabinet_pivot = Node2D.new()
	_cabinet_pivot.name = "CabinetPivot"
	_cabinet_pivot.position = Vector2(540.0, -260.0)
	_stage_root.add_child(_cabinet_pivot)

	_cabinet_sprite = Sprite2D.new()
	_cabinet_sprite.name = "CabinetSprite"
	_cabinet_sprite.centered = true
	_cabinet_sprite.position = Vector2.ZERO
	_cabinet_sprite.texture = UiTheme.load_tex(CABINET_CLOSED_PATH)
	_cabinet_sprite.scale = Vector2(0.82, 0.82)
	_cabinet_pivot.add_child(_cabinet_sprite)

	_glow_anchor = Node2D.new()
	_glow_anchor.name = "GlowAnchor"
	_glow_anchor.position = Vector2(76.0, -112.0)
	_cabinet_pivot.add_child(_glow_anchor)

	_build_glow_fx()
	_build_dust_particles()

	_blur_vp = SubViewport.new()
	_blur_vp.name = "BlurVP"
	_blur_vp.size = Vector2i(180, 320)
	_blur_vp.transparent_bg = true
	_blur_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_root.add_child(_blur_vp)

	var blur_src := TextureRect.new()
	blur_src.name = "BlurSource"
	blur_src.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blur_src.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	blur_src.stretch_mode = TextureRect.STRETCH_SCALE
	blur_src.texture_filter = Control.TEXTURE_FILTER_LINEAR
	blur_src.texture = _stage_vp.get_texture()
	_blur_vp.add_child(blur_src)

	_stage_blurred = TextureRect.new()
	_stage_blurred.name = "StageBlurred"
	_stage_blurred.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_blurred.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage_blurred.stretch_mode = TextureRect.STRETCH_SCALE
	_stage_blurred.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_blurred.texture_filter = Control.TEXTURE_FILTER_LINEAR
	_stage_blurred.texture = _blur_vp.get_texture()
	_stage_blurred.visible = false
	var blur_mat := ShaderMaterial.new()
	var blur_shader := Shader.new()
	blur_shader.code = BLUR_SHADER_CODE
	blur_mat.shader = blur_shader
	blur_mat.set_shader_parameter("blur_amount", 0.0)
	_stage_blurred.material = blur_mat
	_root.add_child(_stage_blurred)

	_stage_sharp = TextureRect.new()
	_stage_sharp.name = "StageSharp"
	_stage_sharp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_sharp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage_sharp.stretch_mode = TextureRect.STRETCH_SCALE
	_stage_sharp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_sharp.texture = _stage_vp.get_texture()
	_root.add_child(_stage_sharp)


func _build_glow_fx() -> void:
	_sunburst = Sprite2D.new()
	_sunburst.name = "Sunburst"
	_sunburst.centered = true
	_sunburst.texture = _make_sunburst_texture()
	_sunburst.scale = Vector2.ZERO
	_sunburst.visible = false
	var sun_mat := CanvasItemMaterial.new()
	sun_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sunburst.material = sun_mat
	_glow_anchor.add_child(_sunburst)

	_halo = Sprite2D.new()
	_halo.name = "Halo"
	_halo.centered = true
	_halo.texture = _make_halo_texture()
	_halo.scale = Vector2.ZERO
	_halo.visible = false
	var halo_mat := CanvasItemMaterial.new()
	halo_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo.material = halo_mat
	_glow_anchor.add_child(_halo)

	_sparks = CPUParticles2D.new()
	_sparks.name = "Sparks"
	_sparks.emitting = false
	_sparks.amount = 36
	_sparks.lifetime = 1.1
	_sparks.one_shot = false
	_sparks.explosiveness = 0.0
	_sparks.local_coords = true
	_sparks.direction = Vector2(0.0, -1.0)
	_sparks.spread = 58.0
	_sparks.initial_velocity_min = 160.0
	_sparks.initial_velocity_max = 360.0
	_sparks.gravity = Vector2(0.0, 260.0)
	_sparks.scale_amount_min = 5.0
	_sparks.scale_amount_max = 12.0
	var spark_grad := Gradient.new()
	spark_grad.colors = PackedColorArray([
		Color(1.0, 0.96, 0.72, 0.95),
		Color(1.0, 0.78, 0.25, 0.85),
		Color(1.0, 0.58, 0.12, 0.0),
	])
	spark_grad.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	_sparks.color_ramp = spark_grad
	var spark_mat := CanvasItemMaterial.new()
	spark_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sparks.material = spark_mat
	_glow_anchor.add_child(_sparks)


func _build_dust_particles() -> void:
	_dust_particles = CPUParticles2D.new()
	_dust_particles.name = "DustParticles"
	_dust_particles.position = Vector2(540.0, 1230.0)
	_dust_particles.emitting = false
	_dust_particles.one_shot = true
	_dust_particles.explosiveness = 0.88
	_dust_particles.amount = 20
	_dust_particles.lifetime = 0.55
	_dust_particles.local_coords = true
	_dust_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust_particles.emission_rect_extents = Vector2(210.0, 16.0)
	_dust_particles.direction = Vector2(0.0, -1.0)
	_dust_particles.spread = 75.0
	_dust_particles.initial_velocity_min = 50.0
	_dust_particles.initial_velocity_max = 140.0
	_dust_particles.gravity = Vector2(0.0, 80.0)
	_dust_particles.scale_amount_min = 6.0
	_dust_particles.scale_amount_max = 14.0
	var dust_grad := Gradient.new()
	dust_grad.colors = PackedColorArray([
		Color(0.96, 0.90, 0.74, 0.55),
		Color(0.90, 0.80, 0.62, 0.28),
		Color(0.85, 0.74, 0.56, 0.0),
	])
	dust_grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	_dust_particles.color_ramp = dust_grad
	_stage_root.add_child(_dust_particles)


func _build_modal() -> void:
	_modal_center = CenterContainer.new()
	_modal_center.name = "ModalCenter"
	_modal_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_modal_center)

	_modal_panel = PanelContainer.new()
	_modal_panel.name = "ModalPanel"
	_modal_panel.custom_minimum_size = Vector2(820.0, 0.0)
	_modal_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_panel.visible = false
	_modal_panel.modulate.a = 0.0
	_modal_panel.scale = Vector2(0.82, 0.82)
	_modal_panel.add_theme_stylebox_override("panel", UiTheme.make_framed_parchment_panel(36, 30))
	_modal_panel.resized.connect(_on_modal_resized)
	_modal_center.add_child(_modal_panel)

	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 18)
	_modal_panel.add_child(vbox)

	_tier_icon = TextureRect.new()
	_tier_icon.name = "TierIcon"
	_tier_icon.custom_minimum_size = Vector2(170.0, 150.0)
	_tier_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tier_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tier_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_tier_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_tier_icon)

	_card_preview = TextureRect.new()
	_card_preview.name = "CardPreview"
	_card_preview.visible = false
	_card_preview.custom_minimum_size = Vector2(340.0, 438.0)
	_card_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_card_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_card_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_card_preview)

	_title_label = Label.new()
	_title_label.name = "TitleLabel"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var title_font := UiTheme.get_title_font()
	if title_font != null:
		_title_label.add_theme_font_override("font", title_font)
	UiTheme.style_label(_title_label, 44, UiTheme.COL_TEXT_DARK)
	vbox.add_child(_title_label)

	_lines_box = VBoxContainer.new()
	_lines_box.name = "LinesBox"
	_lines_box.add_theme_constant_override("separation", 8)
	vbox.add_child(_lines_box)

	_claim_btn = Button.new()
	_claim_btn.name = "ClaimBtn"
	_claim_btn.text = "Забрать"
	_claim_btn.custom_minimum_size = Vector2(420.0, 114.0)
	_claim_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_claim_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(_claim_btn, true, 36)
	UiTheme.attach_press_juice(_claim_btn)
	_claim_btn.pressed.connect(_on_claim_pressed)
	vbox.add_child(_claim_btn)


func _on_modal_resized() -> void:
	if _modal_panel != null and is_instance_valid(_modal_panel):
		_modal_panel.pivot_offset = _modal_panel.size * 0.5


func _play_intro() -> void:
	if _intro_started or not is_inside_tree():
		return
	_intro_started = true
	_modal_revealed = false
	_closing = false
	_glow_active = false
	_glow_time = 0.0
	_halo_pulse_enabled = false
	_on_closed = _pending_callback

	_apply_reward_content(_pending_title, _pending_lines, _pending_tier, _pending_icon_path)
	_reset_visual_state()

	_seq_tween = create_tween()
	_seq_tween.tween_property(_backdrop, "color:a", 0.58, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_seq_tween.parallel().tween_property(_cabinet_pivot, "position", Vector2(540.0, 960.0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_seq_tween.parallel().tween_property(_cabinet_pivot, "scale", Vector2(0.88, 1.12), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	_seq_tween.chain().tween_callback(_on_cabinet_landed)
	_seq_tween.tween_property(_cabinet_pivot, "scale", Vector2(1.16, 0.84), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_seq_tween.tween_property(_cabinet_pivot, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_seq_tween.tween_interval(0.18)
	_seq_tween.tween_callback(_open_cabinet)
	_seq_tween.tween_interval(0.55)
	_seq_tween.tween_callback(_reveal_modal_with_blur)


func _reset_visual_state() -> void:
	_backdrop.color = Color(0.06, 0.04, 0.03, 0.0)
	_cabinet_pivot.position = Vector2(540.0, -260.0)
	_cabinet_pivot.scale = Vector2.ONE
	_stage_root.position = Vector2.ZERO
	_cabinet_sprite.texture = UiTheme.load_tex(CABINET_CLOSED_PATH)
	_cabinet_sprite.scale = Vector2(0.82, 0.82)

	_sunburst.visible = false
	_sunburst.scale = Vector2.ZERO
	_sunburst.rotation = 0.0
	_halo.visible = false
	_halo.scale = Vector2.ZERO
	_sparks.emitting = false
	_dust_particles.emitting = false
	_dust_particles.restart()
	_dust_particles.emitting = false

	_stage_sharp.modulate.a = 1.0
	_stage_blurred.visible = false
	_stage_blurred.modulate.a = 1.0
	_blur_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var blur_mat := _stage_blurred.material as ShaderMaterial
	if blur_mat != null:
		blur_mat.set_shader_parameter("blur_amount", 0.0)

	_modal_panel.visible = false
	_modal_panel.modulate.a = 0.0
	_modal_panel.scale = Vector2(0.82, 0.82)
	_modal_center.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _apply_reward_content(reward_title: String, reward_lines: Array[String], drawer_tier: String, custom_icon_path: String = "") -> void:
	_title_label.text = reward_title

	for child in _lines_box.get_children():
		child.queue_free()
	for line in reward_lines:
		var lbl := Label.new()
		lbl.text = str(line)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiTheme.style_label(lbl, 30, UiTheme.COL_WOOD_DARK)
		_lines_box.add_child(lbl)

	var tier_key := drawer_tier
	if not TIER_ICON_PATHS.has(tier_key):
		tier_key = "common"
	var custom_tex: Texture2D = null
	if custom_icon_path != "":
		custom_tex = UiTheme.load_tex(custom_icon_path)
	if custom_tex != null:
		_tier_icon.texture = custom_tex
		_tier_icon.custom_minimum_size = Vector2(220.0, 200.0)
	else:
		_tier_icon.texture = UiTheme.load_tex(str(TIER_ICON_PATHS.get(tier_key, TIER_ICON_PATHS["common"])))
		_tier_icon.custom_minimum_size = Vector2(170.0, 150.0)

	if not _pending_card_path.is_empty():
		var card_tex: Texture2D = UiTheme.load_tex(_pending_card_path)
		if card_tex != null:
			_card_preview.texture = card_tex
			_card_preview.visible = true
			_tier_icon.visible = false
		else:
			_card_preview.visible = false
			_tier_icon.visible = true
	else:
		_card_preview.visible = false
		_tier_icon.visible = true


func _on_cabinet_landed() -> void:
	if _closing:
		return
	_dust_particles.restart()
	_dust_particles.emitting = true
	_start_stage_shake()


func _start_stage_shake() -> void:
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_stage_root.position = Vector2.ZERO
	_shake_tween = create_tween()
	_shake_tween.tween_property(_stage_root, "position", Vector2(-9.0, 4.0), 0.04).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_shake_tween.tween_property(_stage_root, "position", Vector2(8.0, -3.0), 0.04).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_shake_tween.tween_property(_stage_root, "position", Vector2(-5.0, 2.0), 0.04).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_shake_tween.tween_property(_stage_root, "position", Vector2(3.0, -1.0), 0.04).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_shake_tween.tween_property(_stage_root, "position", Vector2.ZERO, 0.06).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _open_cabinet() -> void:
	if _closing:
		return
	_cabinet_sprite.texture = UiTheme.load_tex(CABINET_OPEN_PATH)
	_cabinet_pivot.scale = Vector2(1.04, 1.04)
	var bounce := create_tween()
	bounce.tween_property(_cabinet_pivot, "scale", Vector2(1.0, 1.0), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	AudioManager.play_sfx_id("drawer_open")
	SettingsManager.vibrate_light()
	_activate_glow(true)


func _activate_glow(animated: bool) -> void:
	_glow_active = true
	_glow_time = 0.0
	_halo_pulse_enabled = false
	_sunburst.visible = true
	_halo.visible = true
	_sparks.emitting = true
	_sparks.restart()
	_sparks.emitting = true

	if animated:
		_sunburst.scale = Vector2(0.2, 0.2)
		_halo.scale = Vector2(0.2, 0.2)
		_halo.modulate.a = 0.0
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_sunburst, "scale", Vector2(4.4, 4.4), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_halo, "scale", Vector2(1.9, 1.9), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_halo, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.chain().tween_callback(func() -> void:
			_halo_pulse_enabled = true
		)
	else:
		_sunburst.scale = Vector2(4.4, 4.4)
		_halo.scale = Vector2(1.9, 1.9)
		_halo.modulate.a = 1.0
		_halo_pulse_enabled = true


func _reveal_modal_with_blur() -> void:
	if _modal_revealed or _closing:
		return
	_modal_revealed = true
	_blur_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_stage_blurred.visible = true
	_stage_blurred.modulate.a = 1.0

	var blur_mat := _stage_blurred.material as ShaderMaterial
	if blur_mat != null:
		blur_mat.set_shader_parameter("blur_amount", 0.0)

	if _blur_tween != null and _blur_tween.is_valid():
		_blur_tween.kill()
	_blur_tween = create_tween()
	_blur_tween.set_parallel(true)
	if blur_mat != null:
		_blur_tween.tween_property(blur_mat, "shader_parameter/blur_amount", 1.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_blur_tween.tween_property(_stage_sharp, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_modal_panel.visible = true
	_modal_panel.modulate.a = 0.0
	_modal_panel.scale = Vector2(0.84, 0.84)
	_modal_panel.pivot_offset = _modal_panel.size * 0.5
	_modal_center.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _modal_tween != null and _modal_tween.is_valid():
		_modal_tween.kill()
	_modal_tween = create_tween()
	_modal_tween.set_parallel(true)
	_modal_tween.tween_property(_modal_panel, "modulate:a", 1.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_modal_tween.tween_property(_modal_panel, "scale", Vector2(1.0, 1.0), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _skip_to_modal() -> void:
	if _modal_revealed or _closing:
		return
	if _seq_tween != null and _seq_tween.is_valid():
		_seq_tween.kill()
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_stage_root.position = Vector2.ZERO

	_backdrop.color = Color(0.06, 0.04, 0.03, 0.58)
	_cabinet_pivot.position = Vector2(540.0, 960.0)
	_cabinet_pivot.scale = Vector2(1.0, 1.0)
	_cabinet_sprite.texture = UiTheme.load_tex(CABINET_OPEN_PATH)
	_cabinet_sprite.scale = Vector2(0.82, 0.82)

	_activate_glow(false)

	_blur_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_stage_blurred.visible = true
	_stage_blurred.modulate.a = 1.0
	var blur_mat := _stage_blurred.material as ShaderMaterial
	if blur_mat != null:
		blur_mat.set_shader_parameter("blur_amount", 1.0)
	_stage_sharp.modulate.a = 0.0

	_modal_revealed = true
	_modal_panel.visible = true
	_modal_panel.modulate.a = 1.0
	_modal_panel.scale = Vector2(1.0, 1.0)
	_modal_panel.pivot_offset = _modal_panel.size * 0.5
	_modal_center.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _on_stage_input(event: InputEvent) -> void:
	if _modal_revealed or _closing:
		return
	var pressed := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		pressed = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		pressed = st.pressed
	if pressed:
		_skip_to_modal()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _on_claim_pressed() -> void:
	if _closing:
		return
	_closing = true
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		var cb := _on_closed
		_on_closed = Callable()
		if cb.is_valid():
			cb.call()
		queue_free()
	)


func _process(delta: float) -> void:
	if not _glow_active:
		return
	_glow_time += delta
	if _sunburst != null and _sunburst.visible:
		_sunburst.rotation += delta * 0.45
	if _halo != null and _halo.visible and _halo_pulse_enabled:
		var pulse := 1.0 + sin(_glow_time * 2.4) * 0.045
		_halo.scale = Vector2(1.9, 1.9) * pulse
		_halo.modulate.a = 0.88 + sin(_glow_time * 3.2) * 0.08


func _make_sunburst_texture() -> Texture2D:
	if _cached_sunburst_tex != null:
		return _cached_sunburst_tex
	var size_px := 128
	var img := Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	var center := Vector2(float(size_px) * 0.5, float(size_px) * 0.5)
	var max_r := float(size_px) * 0.5
	var ray_count := 14
	for y in range(size_px):
		for x in range(size_px):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5) - center
			var r := p.length() / max_r
			if r > 1.0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			var ang := atan2(p.y, p.x)
			var ray := absf(sin(ang * float(ray_count) * 0.5))
			ray = pow(ray, 3.0)
			var radial := pow(clampf(1.0 - r, 0.0, 1.0), 1.2)
			var angular_fade := smoothstep(0.15, 1.0, ray)
			var a := radial * angular_fade * 0.95
			var core := clampf(1.0 - r * 1.4, 0.0, 1.0)
			var col := Color(1.0, 0.92, 0.45, a)
			col = col.lerp(Color(1.0, 0.98, 0.78, a), core * 0.35)
			img.set_pixel(x, y, col)
	_cached_sunburst_tex = ImageTexture.create_from_image(img)
	return _cached_sunburst_tex


func _make_halo_texture() -> Texture2D:
	if _cached_halo_tex != null:
		return _cached_halo_tex
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(1.0, 0.97, 0.78, 0.95),
		Color(1.0, 0.78, 0.25, 0.48),
		Color(1.0, 0.65, 0.1, 0.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	_cached_halo_tex = tex
	return _cached_halo_tex
