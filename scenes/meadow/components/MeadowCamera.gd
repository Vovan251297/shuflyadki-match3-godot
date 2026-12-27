class_name MeadowCamera
extends Camera2D

signal tapped(world_pos: Vector2)

var world_size: Vector2 = Vector2(2000.0, 1125.0)
var max_zoom_mult: float = 1.9
var drag_threshold_px: float = 14.0
var inertia_decay: float = 7.5
var input_blocked: bool = false

var _min_zoom: float = 1.0
var _max_zoom: float = 1.9
var _velocity: Vector2 = Vector2.ZERO
var _touches: Dictionary = {}
var _touch_start_pos: Vector2 = Vector2.ZERO
var _touch_moved: bool = false
var _pinching: bool = false
var _last_pinch_dist: float = 0.0
var _mouse_dragging: bool = false
var _mouse_start_pos: Vector2 = Vector2.ZERO
var _mouse_moved: bool = false
var _focus_tween: Tween = null


func _ready() -> void:
	enabled = true
	position_smoothing_enabled = false
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_recalculate_zoom_bounds()


func setup(p_world_size: Vector2, start_pos: Vector2) -> void:
	world_size = p_world_size
	_recalculate_zoom_bounds()
	zoom = Vector2(_min_zoom, _min_zoom)
	position = start_pos
	_clamp_position()


func set_input_blocked(blocked: bool) -> void:
	input_blocked = blocked
	if blocked == true:
		_mouse_dragging = false
		_touches.clear()
		_velocity = Vector2.ZERO
		_pinching = false


func focus_on(target_world_pos: Vector2, target_zoom_mult: float = 1.22, duration: float = 0.42) -> void:
	if _focus_tween != null and _focus_tween.is_valid():
		_focus_tween.kill()
	_velocity = Vector2.ZERO
	var target_z: float = clampf(_min_zoom * target_zoom_mult, _min_zoom, _max_zoom)
	var clamped_pos: Vector2 = _clamp_for_zoom(target_world_pos, target_z)
	_focus_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_focus_tween.tween_property(self, "position", clamped_pos, duration)
	_focus_tween.tween_property(self, "zoom", Vector2(target_z, target_z), duration)


func _compute_min_zoom() -> float:
	var vp: Vector2 = get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0 or world_size.x <= 1.0 or world_size.y <= 1.0:
		return 1.0
	return maxf(vp.x / world_size.x, vp.y / world_size.y)


func _recalculate_zoom_bounds() -> void:
	_min_zoom = _compute_min_zoom()
	_max_zoom = _min_zoom * max_zoom_mult
	var cur: float = clampf(zoom.x, _min_zoom, _max_zoom)
	zoom = Vector2(cur, cur)
	_clamp_position()


func _clamp_for_zoom(pos: Vector2, z: float) -> Vector2:
	var vp: Vector2 = get_viewport_rect().size
	var half_w: float = (vp.x * 0.5) / maxf(z, 0.001)
	var half_h: float = (vp.y * 0.5) / maxf(z, 0.001)
	var out := pos
	if half_w * 2.0 >= world_size.x:
		out.x = world_size.x * 0.5
	else:
		out.x = clampf(out.x, half_w, world_size.x - half_w)
	if half_h * 2.0 >= world_size.y:
		out.y = world_size.y * 0.5
	else:
		out.y = clampf(out.y, half_h, world_size.y - half_h)
	return out


func _clamp_position() -> void:
	position = _clamp_for_zoom(position, zoom.x)


func screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen_pos


func _process(delta: float) -> void:
	if _touches.is_empty() and not _mouse_dragging and _velocity.length_squared() > 4.0:
		position += _velocity * delta
		_clamp_position()
		_velocity = _velocity.lerp(Vector2.ZERO, minf(1.0, inertia_decay * delta))
	elif _touches.is_empty() and not _mouse_dragging:
		_velocity = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if input_blocked:
		return
	if event is InputEventScreenTouch:
		_handle_screen_touch(event as InputEventScreenTouch)
		return
	if event is InputEventScreenDrag:
		_handle_screen_drag(event as InputEventScreenDrag)
		return
	if _touches.size() > 0:
		return
	if event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)
		return
	if event is InputEventMouseMotion:
		_handle_mouse_motion(event as InputEventMouseMotion)
		return


func _handle_screen_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if _focus_tween != null and _focus_tween.is_valid():
			_focus_tween.kill()
		_velocity = Vector2.ZERO
		_touches[event.index] = event.position
		if _touches.size() == 1:
			_touch_start_pos = event.position
			_touch_moved = false
			_pinching = false
		if _touches.size() == 2:
			_pinching = true
			_touch_moved = true
			_last_pinch_dist = _get_pinch_distance()
	else:
		if _touches.size() == 1 and _touches.has(event.index) and not _touch_moved and not _pinching:
			tapped.emit(screen_to_world(event.position))
		_touches.erase(event.index)
		if _touches.size() < 2:
			_pinching = false
			_last_pinch_dist = 0.0


func _handle_screen_drag(event: InputEventScreenDrag) -> void:
	if not _touches.has(event.index):
		_touches[event.index] = event.position
	_touches[event.index] = event.position
	if _touches.size() == 1 and not _pinching:
		if event.position.distance_to(_touch_start_pos) >= drag_threshold_px:
			_touch_moved = true
		var world_delta: Vector2 = -event.relative / maxf(zoom.x, 0.001)
		position += world_delta
		_clamp_position()
		_velocity = world_delta / maxf(get_process_delta_time(), 0.008)
	elif _touches.size() >= 2:
		var points: Array = _touches.values()
		if points.size() >= 2:
			var p0: Vector2 = points[0]
			var p1: Vector2 = points[1]
			var dist: float = p0.distance_to(p1)
			if _last_pinch_dist > 1.0 and dist > 1.0:
				var ratio: float = dist / _last_pinch_dist
				var new_z: float = clampf(zoom.x * ratio, _min_zoom, _max_zoom)
				zoom = Vector2(new_z, new_z)
				_clamp_position()
			_last_pinch_dist = dist


func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _focus_tween != null and _focus_tween.is_valid():
				_focus_tween.kill()
			_velocity = Vector2.ZERO
			_mouse_dragging = true
			_mouse_start_pos = event.position
			_mouse_moved = false
		else:
			if _mouse_dragging and not _mouse_moved:
				tapped.emit(screen_to_world(event.position))
			_mouse_dragging = false
		return
	if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
		var new_z_up: float = clampf(zoom.x * 1.12, _min_zoom, _max_zoom)
		zoom = Vector2(new_z_up, new_z_up)
		_clamp_position()
		return
	if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
		var new_z_down: float = clampf(zoom.x / 1.12, _min_zoom, _max_zoom)
		zoom = Vector2(new_z_down, new_z_down)
		_clamp_position()
		return


func _handle_mouse_motion(event: InputEventMouseMotion) -> void:
	if _mouse_dragging and _touches.is_empty():
		if event.position.distance_to(_mouse_start_pos) >= drag_threshold_px:
			_mouse_moved = true
		var world_delta: Vector2 = -event.relative / maxf(zoom.x, 0.001)
		position += world_delta
		_clamp_position()
		_velocity = world_delta / maxf(get_process_delta_time(), 0.008)


func _get_pinch_distance() -> float:
	var points: Array = _touches.values()
	if points.size() < 2:
		return 0.0
	var p0: Vector2 = points[0]
	var p1: Vector2 = points[1]
	return p0.distance_to(p1)


func _on_viewport_size_changed() -> void:
	_recalculate_zoom_bounds()
