class_name MeadowCreature
extends Node2D

static var _frames_cache: Dictionary = {}
static var _shadow_tex: Texture2D = null

var creature_id: String = ""
var creature_cfg: Dictionary = {}
var _visual_root: Node2D = null
var _shadow: Sprite2D = null
var _anim_sprite: AnimatedSprite2D = null
var _walk_facing_front: int = 1
var _walk_facing_back: int = 1
var _base_scale: float = 0.36
var _walk_bounds: Rect2 = Rect2(220.0, 260.0, 1560.0, 680.0)
var _obstacles: Array[Dictionary] = []
var _state: String = "idle"
var _state_timer: float = 0.0
var _target_pos: Vector2 = Vector2.ZERO
var _move_speed: float = 60.0
var _breath_time: float = 0.0
var _paused: bool = false
var _hit_radius: float = 66.0
var _rng := RandomNumberGenerator.new()
var _bounce_tween: Tween = null
var _path_nodes: Array[Vector2] = []
var _path_edges: Dictionary = {}
var _current_node_idx: int = -1
var _prev_node_idx: int = -1
var _target_node_idx: int = -1


static func add_atlas_animation(frames: SpriteFrames, anim_name: String, tex_path: String, cols: int, rows: int, fps: float, loop: bool) -> bool:
	if frames == null:
		return false
	var tex: Texture2D = UiTheme.load_tex(tex_path)
	if tex == null:
		return false
	if frames.has_animation(anim_name):
		frames.remove_animation(anim_name)
	frames.add_animation(anim_name)
	frames.set_animation_speed(anim_name, fps)
	frames.set_animation_loop(anim_name, loop)
	var cols_safe: int = maxi(1, cols)
	var rows_safe: int = maxi(1, rows)
	var fw: float = float(tex.get_width()) / float(cols_safe)
	var fh: float = float(tex.get_height()) / float(rows_safe)
	for r in range(rows_safe):
		for c in range(cols_safe):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(float(c) * fw, float(r) * fh, fw, fh)
			frames.add_frame(anim_name, at)
	return true


static func _get_shadow_tex() -> Texture2D:
	if _shadow_tex != null:
		return _shadow_tex
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.08, 0.14, 0.06, 0.34),
		Color(0.08, 0.14, 0.06, 0.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	_shadow_tex = tex
	return _shadow_tex


func setup(cfg: Dictionary, spawn_pos: Vector2, obstacles: Array = [], bounds: Rect2 = Rect2(220.0, 260.0, 1560.0, 680.0), path_nodes: Array[Vector2] = [], path_edges: Dictionary = {}, start_node_idx: int = -1) -> void:
	creature_cfg = cfg
	creature_id = str(cfg.get("id", ""))
	_walk_facing_front = int(cfg.get("walk_facing_front", 1))
	_walk_facing_back = int(cfg.get("walk_facing_back", 1))
	_obstacles.clear()
	for item in obstacles:
		if item is Dictionary:
			var obs: Dictionary = item
			var obs_pos_value: Variant = obs.get("pos", Vector2.ZERO)
			var obs_pos: Vector2 = Vector2.ZERO
			if obs_pos_value is Vector2:
				obs_pos = obs_pos_value
			_obstacles.append({
				"pos": obs_pos,
				"rx": float(obs.get("rx", 185.0)),
				"ry": float(obs.get("ry", 135.0)),
			})
		elif item is Vector2:
			_obstacles.append({ "pos": item, "rx": 185.0, "ry": 135.0 })
	_walk_bounds = bounds
	_path_nodes = path_nodes
	_path_edges = path_edges
	_current_node_idx = -1
	_prev_node_idx = -1
	_target_node_idx = -1
	name = "Creature_%s" % creature_id
	if not _path_nodes.is_empty():
		if start_node_idx >= 0 and start_node_idx < _path_nodes.size():
			_current_node_idx = start_node_idx
		else:
			var best_idx: int = 0
			var best_dist: float = INF
			for i in range(_path_nodes.size()):
				var d: float = _path_nodes[i].distance_to(spawn_pos)
				if d < best_dist:
					best_dist = d
					best_idx = i
			_current_node_idx = best_idx
		position = _path_nodes[_current_node_idx]
	else:
		position = spawn_pos
		if _is_point_blocked(position):
			position = _find_free_spawn_pos(position)
	_rng.randomize()
	var speed_mult: float = float(cfg.get("move_speed_scale", 1.0))
	_move_speed = _rng.randf_range(50.0, 72.0) * maxf(0.25, speed_mult)
	_breath_time = _rng.randf_range(0.0, 6.28)
	_build_visuals()
	if _rng.randf() < 0.5:
		_state = "idle"
		_state_timer = _rng.randf_range(0.6, 1.8)
		_pause_walk_front()
	else:
		_state = "walk"
		_target_pos = _pick_next_target()
		_state_timer = _rng.randf_range(4.0, 8.0)
		if not _path_nodes.is_empty():
			_state_timer = maxf(_rng.randf_range(6.0, 12.0), _target_pos.distance_to(position) / _move_speed + 2.0)


func _build_visuals() -> void:
	_visual_root = Node2D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	_shadow = Sprite2D.new()
	_shadow.name = "Shadow"
	_shadow.texture = _get_shadow_tex()
	_shadow.scale = Vector2(0.95, 0.34)
	_shadow.position = Vector2(0.0, 3.0)
	_shadow.z_index = -1
	_visual_root.add_child(_shadow)

	_anim_sprite = AnimatedSprite2D.new()
	_anim_sprite.name = "AnimSprite"
	_anim_sprite.centered = true
	_anim_sprite.offset = Vector2(0.0, -118.0)
	_anim_sprite.scale = Vector2(_base_scale, _base_scale)
	_visual_root.add_child(_anim_sprite)

	var frames: SpriteFrames = null
	if _frames_cache.has(creature_id):
		frames = _frames_cache[creature_id] as SpriteFrames
	if frames == null:
		var candidate := SpriteFrames.new()
		if candidate.has_animation("default"):
			candidate.remove_animation("default")
		var walk_cols: int = int(creature_cfg.get("walk_cols", 4))
		var walk_rows: int = int(creature_cfg.get("walk_rows", 4))
		var walk_fps: float = float(creature_cfg.get("walk_fps", 8))
		var ok_front: bool = add_atlas_animation(candidate, "walk_front", str(creature_cfg.get("walk_front", "")), walk_cols, walk_rows, walk_fps, true)
		var ok_back: bool = add_atlas_animation(candidate, "walk_back", str(creature_cfg.get("walk_back", "")), walk_cols, walk_rows, walk_fps, true)
		if ok_front or ok_back:
			_frames_cache[creature_id] = candidate
			frames = candidate
	if frames != null:
		_anim_sprite.sprite_frames = frames
		if frames.has_animation("walk_front"):
			_anim_sprite.play("walk_front")


func _pause_walk_front() -> void:
	if _anim_sprite == null or _anim_sprite.sprite_frames == null:
		return
	if not _anim_sprite.sprite_frames.has_animation("walk_front"):
		return
	if str(_anim_sprite.animation) != "walk_front":
		_anim_sprite.play("walk_front")
	_anim_sprite.pause()
	_anim_sprite.frame = 0


func _process(delta: float) -> void:
	if _paused:
		return
	_breath_time += delta
	if _anim_sprite == null or _visual_root == null:
		return
	if _state == "walk":
		var to_target: Vector2 = _target_pos - position
		var dist: float = to_target.length()
		_state_timer -= delta
		if dist < 10.0 or _state_timer <= 0.0:
			if _target_node_idx >= 0:
				_prev_node_idx = _current_node_idx
				_current_node_idx = _target_node_idx
				_target_node_idx = -1
			_state = "idle"
			_state_timer = _rng.randf_range(1.4, 3.2)
			_pause_walk_front()
			return
		var dir: Vector2 = to_target / dist
		var next_pos: Vector2 = position + dir * _move_speed * delta
		if _path_nodes.is_empty():
			next_pos.x = clampf(next_pos.x, _walk_bounds.position.x, _walk_bounds.position.x + _walk_bounds.size.x)
			next_pos.y = clampf(next_pos.y, _walk_bounds.position.y, _walk_bounds.position.y + _walk_bounds.size.y)
			if _is_point_blocked(next_pos):
				_state = "idle"
				_state_timer = _rng.randf_range(0.5, 1.1)
				_pause_walk_front()
				return
		position = next_pos
		var frames: SpriteFrames = _anim_sprite.sprite_frames
		if frames != null:
			if dir.y < -0.18 and frames.has_animation("walk_back"):
				if str(_anim_sprite.animation) != "walk_back" or not _anim_sprite.is_playing():
					_anim_sprite.play("walk_back")
				_anim_sprite.flip_h = (dir.x < 0.0) if (_walk_facing_back > 0) else (dir.x > 0.0)
			else:
				if str(_anim_sprite.animation) != "walk_front" or not _anim_sprite.is_playing():
					_anim_sprite.play("walk_front")
				_anim_sprite.flip_h = (dir.x < 0.0) if (_walk_facing_front > 0) else (dir.x > 0.0)
		_visual_root.scale = _visual_root.scale.lerp(Vector2.ONE, minf(1.0, delta * 8.0))
	elif _state == "idle":
		var b: float = sin(_breath_time * 2.8) * 0.025
		_visual_root.scale = Vector2(1.0 - b * 0.6, 1.0 + b)
		_state_timer -= delta
		if _state_timer <= 0.0:
			_target_pos = _pick_next_target()
			_state = "walk"
			_state_timer = _rng.randf_range(4.0, 8.0)
			if not _path_nodes.is_empty():
				_state_timer = maxf(_rng.randf_range(6.0, 12.0), _target_pos.distance_to(position) / _move_speed + 2.0)


func _is_point_blocked(p: Vector2) -> bool:
	for obs in _obstacles:
		var c: Vector2 = obs.get("pos", Vector2.ZERO)
		var rx: float = maxf(1.0, float(obs.get("rx", 185.0)))
		var ry: float = maxf(1.0, float(obs.get("ry", 135.0)))
		var dx: float = (p.x - c.x) / rx
		var dy: float = (p.y - c.y) / ry
		if dx * dx + dy * dy < 1.0:
			return true
	return false


func _is_segment_clear(a: Vector2, b: Vector2) -> bool:
	for i in range(1, 11):
		var point: Vector2 = a.lerp(b, float(i) / 10.0)
		if _is_point_blocked(point):
			return false
	return true


func _clamp_to_walk_bounds(p: Vector2) -> Vector2:
	return Vector2(
		clampf(p.x, _walk_bounds.position.x, _walk_bounds.position.x + _walk_bounds.size.x),
		clampf(p.y, _walk_bounds.position.y, _walk_bounds.position.y + _walk_bounds.size.y)
	)


func _find_free_spawn_pos(start_pos: Vector2) -> Vector2:
	var p: Vector2 = _clamp_to_walk_bounds(start_pos)
	for _attempt in range(16):
		if not _is_point_blocked(p):
			return p
		for obs in _obstacles:
			var c: Vector2 = obs.get("pos", Vector2.ZERO)
			var rx: float = maxf(1.0, float(obs.get("rx", 185.0)))
			var ry: float = maxf(1.0, float(obs.get("ry", 135.0)))
			var dx: float = (p.x - c.x) / rx
			var dy: float = (p.y - c.y) / ry
			if dx * dx + dy * dy >= 1.0:
				continue
			var t: float = sqrt(dx * dx + dy * dy)
			var out_dir := Vector2(0.0, 1.0)
			if t > 0.0001:
				out_dir = Vector2(dx / t, dy / t)
			p = c + Vector2(out_dir.x * rx, out_dir.y * ry) * 1.05
			p = _clamp_to_walk_bounds(p)
	if not _is_point_blocked(p):
		return p
	for radius_i in range(1, 16):
		var radius: float = 40.0 * float(radius_i)
		for step in range(16):
			var ang: float = (float(step) / 16.0) * TAU
			var candidate: Vector2 = _clamp_to_walk_bounds(start_pos + Vector2(cos(ang), sin(ang)) * radius)
			if not _is_point_blocked(candidate):
				return candidate
	return _clamp_to_walk_bounds(p)


func _pick_next_target() -> Vector2:
	if not _path_nodes.is_empty() and _current_node_idx >= 0 and _path_edges.has(_current_node_idx):
		var neighbors: Array = _path_edges[_current_node_idx]
		if neighbors.is_empty():
			return position
		var candidates: Array = []
		for n in neighbors:
			var idx: int = int(n)
			if neighbors.size() > 1 and idx == _prev_node_idx:
				continue
			candidates.append(idx)
		if candidates.is_empty():
			for n in neighbors:
				candidates.append(int(n))
		var next_idx: int = int(candidates[_rng.randi() % candidates.size()])
		_target_node_idx = next_idx
		return _path_nodes[next_idx] + Vector2(_rng.randf_range(-14.0, 14.0), _rng.randf_range(-10.0, 10.0))
	for _attempt in range(30):
		var candidate := Vector2(
			_rng.randf_range(_walk_bounds.position.x, _walk_bounds.position.x + _walk_bounds.size.x),
			_rng.randf_range(_walk_bounds.position.y, _walk_bounds.position.y + _walk_bounds.size.y)
		)
		var d: float = candidate.distance_to(position)
		if d < 120.0 or d > 380.0:
			continue
		if _is_point_blocked(candidate):
			continue
		if not _is_segment_clear(position, candidate):
			continue
		return candidate
	return position


func get_center_world_pos() -> Vector2:
	return global_position + Vector2(0.0, -44.0)


func contains_world_point(world_pos: Vector2) -> bool:
	return world_pos.distance_to(position + Vector2(0.0, -44.0)) <= _hit_radius


func get_tap_distance(world_pos: Vector2) -> float:
	return world_pos.distance_to(position + Vector2(0.0, -44.0))


func set_paused(p_paused: bool) -> void:
	_paused = p_paused
	if _anim_sprite == null:
		return
	if _paused:
		_anim_sprite.pause()
	elif _state == "walk":
		_anim_sprite.play()


func play_tap_bounce() -> void:
	if _visual_root == null:
		return
	if _bounce_tween != null and _bounce_tween.is_valid():
		_bounce_tween.kill()
	_bounce_tween = create_tween()
	_bounce_tween.tween_property(_visual_root, "scale", Vector2(1.15, 0.86), 0.08)
	_bounce_tween.tween_property(_visual_root, "scale", Vector2(0.94, 1.08), 0.08)
	_bounce_tween.tween_property(_visual_root, "scale", Vector2(1.0, 1.0), 0.08)
