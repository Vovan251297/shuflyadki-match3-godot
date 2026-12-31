class_name MeadowBiome2
extends MeadowBase

var hud: MeadowHud = null
var creatures_by_id: Dictionary = {}
var _highlighted_slot_id: String = ""
var _pending_animate_slot_id: String = ""
var _active_emote_overlay: CreatureEmoteOverlay = null


func _init() -> void:
	biome_id = 2
	config_path = "res://data/meadows/meadow_2_jungle.json"


func _on_config_loaded() -> void:
	for slot_cfg in get_slots_config():
		if not (slot_cfg is Dictionary):
			continue
		var slot := MeadowSlot.new()
		slot.setup(slot_cfg)
		world_ysort.add_child(slot)
		slots_by_id[slot.slot_id] = slot

	hud = MeadowHud.new()
	hud.name = "MeadowHud"
	add_child(hud)
	hud.setup(biome_id, get_meadow_title(), get_slots_config(), get_creatures_config())
	hud.back_pressed.connect(_on_back_requested)
	hud.slot_focus_requested.connect(_on_slot_focus_requested)
	hud.slot_style_action.connect(_on_slot_style_action)
	hud.creature_buy_requested.connect(_on_creature_buy_requested)
	hud.creature_emote_requested.connect(_on_creature_emote_requested)
	hud.modal_state_changed.connect(_on_hud_modal_state_changed)


func _refresh_from_state() -> void:
	var biome_stars: int = GameManager.get_biome_stars(biome_id)
	for slot_id in slots_by_id.keys():
		var sid: String = str(slot_id)
		var slot: MeadowSlot = slots_by_id[slot_id]
		var should_anim: bool = (sid == _pending_animate_slot_id)
		var st: Dictionary = GameManager.get_slot_state(biome_id, sid)
		var has_building: bool = bool(st.get("unlocked", false))
		var is_open: bool = has_building or ((not slot.is_rare) and biome_stars >= slot.unlock_stars) or (slot.is_rare and slot.unlock_stars > 0 and biome_stars >= slot.unlock_stars)
		slot.set_platform_unlocked(is_open)
		slot.apply_state(st, should_anim)
	_pending_animate_slot_id = ""
	_sync_creatures()
	if hud != null:
		hud.refresh_all()


func _sync_creatures() -> void:
	var obstacles: Array = []
	for slot_item in get_slots_config():
		if not (slot_item is Dictionary):
			continue
		var slot_cfg: Dictionary = slot_item
		var sid: String = str(slot_cfg.get("id", ""))
		var slot_pos: Vector2 = Vector2.ZERO
		if slots_by_id.has(sid) and slots_by_id[sid] is MeadowSlot:
			slot_pos = (slots_by_id[sid] as MeadowSlot).position
		else:
			var raw_pos: Variant = slot_cfg.get("pos", Vector2.ZERO)
			if raw_pos is Vector2:
				slot_pos = raw_pos
			elif raw_pos is Array and (raw_pos as Array).size() >= 2:
				slot_pos = Vector2(float(raw_pos[0]), float(raw_pos[1]))
		var slot_scale: float = float(slot_cfg.get("scale", 0.7))
		var rx: float = clampf(260.0 * slot_scale + 36.0, 145.0, 250.0)
		var ry: float = clampf(165.0 * slot_scale + 28.0, 105.0, 175.0)
		var obs_pos: Vector2 = slot_pos + Vector2(0.0, -28.0 * slot_scale)
		obstacles.append({ "pos": obs_pos, "rx": rx, "ry": ry })
	var path_nodes: Array[Vector2] = [
		Vector2(1020, 420),   # 0: верхняя солнечная поляна
		Vector2(760, 500),    # 1: верх-лево между каруселью и усадьбой
		Vector2(1280, 510),   # 2: верх-право между усадьбой и столовой
		Vector2(280, 990),    # 3: левая тропа под каруселью
		Vector2(650, 960),    # 4: у ступенек карусели
		Vector2(910, 940),    # 5: перед входом усадьбы
		Vector2(1120, 990),   # 6: центральный перекрёсток (над шуфлядкой)
		Vector2(1390, 970),   # 7: перед аркой столовой
		Vector2(860, 1120),   # 8: левая развилка (между мельницей и шуфлядкой)
		Vector2(915, 1300),   # 9: ниже-левее шуфлядки (над концом ручья)
		Vector2(1330, 1170),  # 10: правее шуфлядки (к хижине)
		Vector2(1580, 1210),  # 11: перед дверью хижины (выше купальни)
		Vector2(1020, 1450),  # 12: широкая тропа под шуфлядкой
		Vector2(960, 1660),   # 13: нижняя развилка (между пасекой и купальней)
		Vector2(740, 1730),   # 14: перед пасекой снизу
		Vector2(1240, 1690),  # 15: перед ступеньками купальни
		Vector2(1060, 1880),  # 16: нижняя прогулочная поляна
	]
	var path_edges: Dictionary = {
		0: [1, 2],
		1: [0, 2],
		2: [0, 1],
		3: [4],
		4: [3, 5, 8],
		5: [4, 6, 8],
		6: [5, 7, 8, 10],
		7: [6, 10],
		8: [4, 5, 6, 9],
		9: [8, 12],
		10: [6, 7, 11, 12],
		11: [10],
		12: [9, 10, 13, 15],
		13: [12, 14, 15, 16],
		14: [13],
		15: [12, 13],
		16: [13],
	}
	var start_node_indices: Array[int] = [6, 8, 12, 5, 10, 13, 4, 15]
	var spawn_points: Array[Vector2] = [
		Vector2(1120, 990), Vector2(860, 1120), Vector2(1020, 1450), Vector2(910, 940),
		Vector2(1330, 1170), Vector2(960, 1660), Vector2(650, 960), Vector2(1240, 1690),
	]
	var spawn_index: int = 0
	for item in get_creatures_config():
		if not (item is Dictionary):
			continue
		var cfg: Dictionary = item
		var cid: String = str(cfg.get("id", ""))
		if cid.is_empty():
			continue
		if not GameManager.is_creature_unlocked(biome_id, cid):
			continue
		var spawn_pos: Vector2 = spawn_points[spawn_index % spawn_points.size()]
		var start_node_idx: int = start_node_indices[spawn_index % start_node_indices.size()]
		spawn_index += 1
		if creatures_by_id.has(cid):
			continue
		var creature := MeadowCreature.new()
		creature.setup(cfg, spawn_pos, obstacles, Rect2(200.0, 420.0, 1648.0, 1440.0), path_nodes, path_edges, start_node_idx)
		world_ysort.add_child(creature)
		creatures_by_id[cid] = creature


func _set_highlighted_slot(slot_id: String) -> void:
	if not _highlighted_slot_id.is_empty() and slots_by_id.has(_highlighted_slot_id):
		(slots_by_id[_highlighted_slot_id] as MeadowSlot).set_highlighted(false)
	_highlighted_slot_id = slot_id
	if not _highlighted_slot_id.is_empty() and slots_by_id.has(_highlighted_slot_id):
		(slots_by_id[_highlighted_slot_id] as MeadowSlot).set_highlighted(true)


func _on_world_tapped(world_pos: Vector2) -> void:
	var best_creature: MeadowCreature = null
	var best_creature_dist: float = 1e+07
	for creature_value in creatures_by_id.values():
		var creature: MeadowCreature = creature_value as MeadowCreature
		if creature == null:
			continue
		if creature.contains_world_point(world_pos):
			var cdist: float = creature.get_tap_distance(world_pos)
			if best_creature == null or cdist < best_creature_dist:
				best_creature = creature
				best_creature_dist = cdist
	if best_creature != null:
		SettingsManager.vibrate_light()
		AudioManager.play_sfx_id("ui_click")
		_set_highlighted_slot("")
		if hud != null:
			hud.close_all_panels()
		best_creature.play_tap_bounce()
		_on_creature_emote_requested(best_creature.creature_id)
		return
	var best_slot: MeadowSlot = null
	var best_dist: float = 1e+07
	for slot_value in slots_by_id.values():
		var slot: MeadowSlot = slot_value as MeadowSlot
		if slot == null:
			continue
		if slot.contains_world_point(world_pos):
			var dist: float = slot.get_tap_distance(world_pos)
			if best_slot == null or dist < best_dist:
				best_slot = slot
				best_dist = dist
	if best_slot != null:
		if not best_slot.platform_unlocked:
			SettingsManager.vibrate_light()
			_set_highlighted_slot("")
			if hud != null:
				hud.close_all_panels()
			if hud != null:
				if best_slot.is_rare and best_slot.unlock_stars <= 0:
					hud.show_toast("Откроется из босс-шуфлядки")
				else:
					hud.show_toast("Откроется при %d ★ (сейчас %d ★)" % [best_slot.unlock_stars, GameManager.get_biome_stars(biome_id)])
			return
		SettingsManager.vibrate_light()
		_set_highlighted_slot(best_slot.slot_id)
		if camera != null:
			camera.focus_on(best_slot.position, 1.22, 0.38)
		if hud != null:
			hud.open_slot_popup(best_slot.slot_id)
	else:
		_set_highlighted_slot("")
		if hud != null:
			hud.close_all_panels()


func _on_slot_focus_requested(slot_id: String) -> void:
	if not slots_by_id.has(slot_id):
		return
	var slot: MeadowSlot = slots_by_id[slot_id]
	SettingsManager.vibrate_light()
	_set_highlighted_slot(slot_id)
	if camera != null:
		camera.focus_on(slot.position, 1.25, 0.42)
	if hud != null:
		hud.open_slot_popup(slot_id)


func _on_slot_style_action(slot_id: String, style_index: int) -> void:
	var slot_cfg: Dictionary = {}
	for item in get_slots_config():
		if item is Dictionary and str((item as Dictionary).get("id", "")) == slot_id:
			slot_cfg = item
			break
	if slot_cfg.is_empty():
		return
	var styles: Array = slot_cfg.get("styles", [])
	if style_index < 0 or style_index >= styles.size():
		return
	var style_dict: Dictionary = styles[style_index]
	var cost: int = int(style_dict.get("cost", 0))
	var is_rare: bool = bool(slot_cfg.get("is_rare", false))
	var st: Dictionary = GameManager.get_slot_state(biome_id, slot_id)
	var owned: Array = st.get("owned_styles", [])
	var ok: bool = false
	_pending_animate_slot_id = slot_id
	if owned.has(style_index):
		ok = GameManager.select_owned_slot_style(biome_id, slot_id, style_index)
	elif not is_rare:
		ok = GameManager.buy_or_select_slot_style(biome_id, slot_id, style_index, cost)
	if ok:
		SettingsManager.vibrate_light()
		AudioManager.play_sfx_id("ui_click")
	else:
		_pending_animate_slot_id = ""
		if hud != null:
			hud.show_toast("Недостаточно декор-очков" if not is_rare else "Выпадает из шуфлядок")


func _on_creature_buy_requested(creature_id: String) -> void:
	var creature_cfg: Dictionary = {}
	for item in get_creatures_config():
		if item is Dictionary and str((item as Dictionary).get("id", "")) == creature_id:
			creature_cfg = item
			break
	if creature_cfg.is_empty():
		return
	var cost: int = int(creature_cfg.get("cost", 0))
	var max_count: int = int(creature_cfg.get("max_count", 1))
	var title: String = str(creature_cfg.get("title", creature_id))
	if GameManager.buy_creature(biome_id, creature_id, cost, max_count):
		SettingsManager.vibrate_light()
		AudioManager.play_sfx_id("ui_click")
		if hud != null:
			hud.refresh_all()
			hud.show_toast("%s добавлен на лужайку!" % title)
	else:
		if hud != null:
			hud.show_toast("Не удалось добавить существо")


func _on_creature_emote_requested(creature_id: String) -> void:
	if _active_emote_overlay != null and is_instance_valid(_active_emote_overlay):
		return
	var creature_cfg: Dictionary = {}
	for item in get_creatures_config():
		if item is Dictionary and str((item as Dictionary).get("id", "")) == creature_id:
			creature_cfg = item
			break
	if creature_cfg.is_empty():
		return
	var creature: MeadowCreature = null
	var start_screen_pos: Vector2 = get_viewport().get_visible_rect().size * 0.5
	if creatures_by_id.has(creature_id):
		creature = creatures_by_id[creature_id] as MeadowCreature
		if creature != null:
			start_screen_pos = creature.get_global_transform_with_canvas().origin + Vector2(0.0, -44.0)
			creature.set_paused(true)
			creature.visible = false
	var overlay := CreatureEmoteOverlay.new()
	_active_emote_overlay = overlay
	_update_camera_input_lock()
	add_child(overlay)
	overlay.show_emote(creature_cfg, start_screen_pos, func() -> void:
		_active_emote_overlay = null
		_update_camera_input_lock()
		if creature != null and is_instance_valid(creature):
			creature.visible = true
			creature.set_paused(false)
			creature.play_tap_bounce()
	)


func _on_hud_modal_state_changed(_any_open: bool) -> void:
	if not _any_open:
		_set_highlighted_slot("")
		_update_camera_input_lock()


func _update_camera_input_lock() -> void:
	if camera == null:
		return
	var hud_open: bool = hud != null and hud.is_any_panel_open()
	var emote_open: bool = _active_emote_overlay != null and is_instance_valid(_active_emote_overlay)
	camera.set_input_blocked(hud_open or emote_open)


func _on_back_requested() -> void:
	if _active_emote_overlay != null and is_instance_valid(_active_emote_overlay):
		_active_emote_overlay.close_overlay()
		return
	if hud != null and hud.close_all_panels():
		_set_highlighted_slot("")
		return
	super._on_back_requested()