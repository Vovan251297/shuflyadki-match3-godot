class_name MeadowBase
extends Node2D

const WORLD_MAP_PATH := "res://scenes/world_map/WorldMap.tscn"

@export var biome_id: int = 1
@export var config_path: String = ""

var config: Dictionary = {}
var world_size: Vector2 = Vector2(2000.0, 1125.0)
var background_sprite: Sprite2D = null
var world_ysort: Node2D = null
var camera: MeadowCamera = null
var slots_by_id: Dictionary = {}


func _ready() -> void:
	AudioManager.play_menu_music(biome_id)
	_load_config()
	_build_world_layers()
	if not GameManager.meadow_updated.is_connected(_on_meadow_updated):
		GameManager.meadow_updated.connect(_on_meadow_updated)
	_on_config_loaded()
	_refresh_from_state()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back_requested()


func _load_config() -> void:
	if config_path.is_empty() or not FileAccess.file_exists(config_path):
		return
	var raw: String = FileAccess.get_file_as_string(config_path)
	var parsed = JSON.parse_string(raw)
	if parsed is Dictionary:
		config = parsed
	if config.has("biome"):
		biome_id = int(config["biome"])
	if config.has("world_size") and config["world_size"] is Array and (config["world_size"] as Array).size() >= 2:
		var ws: Array = config["world_size"]
		world_size = Vector2(float(ws[0]), float(ws[1]))


func _build_world_layers() -> void:
	background_sprite = Sprite2D.new()
	background_sprite.name = "Background"
	background_sprite.centered = false
	background_sprite.z_index = -100
	background_sprite.texture = UiTheme.load_tex(str(config.get("background", "")))
	add_child(background_sprite)

	world_ysort = Node2D.new()
	world_ysort.name = "WorldYSort"
	world_ysort.y_sort_enabled = true
	add_child(world_ysort)

	camera = MeadowCamera.new()
	camera.name = "MeadowCamera"
	add_child(camera)

	var start_pos: Vector2 = world_size * 0.5
	if config.has("default_camera_pos") and config["default_camera_pos"] is Array and (config["default_camera_pos"] as Array).size() >= 2:
		var cp: Array = config["default_camera_pos"]
		start_pos = Vector2(float(cp[0]), float(cp[1]))
	camera.setup(world_size, start_pos)
	camera.tapped.connect(_on_world_tapped)


func get_slots_config() -> Array:
	var slots = config.get("slots", [])
	if slots is Array:
		return slots
	return []


func get_creatures_config() -> Array:
	var creatures = config.get("creatures", [])
	if creatures is Array:
		return creatures
	return []


func get_meadow_title() -> String:
	return str(config.get("title", "ЛУЖАЙКА"))


func _on_meadow_updated(updated_biome_id: int) -> void:
	if updated_biome_id == biome_id:
		_refresh_from_state()


func _on_config_loaded() -> void:
	pass


func _refresh_from_state() -> void:
	pass


func _on_world_tapped(_world_pos: Vector2) -> void:
	pass


func _on_back_requested() -> void:
	SettingsManager.vibrate_light()
	UiTheme.transition_to_scene(get_tree(), WORLD_MAP_PATH)
