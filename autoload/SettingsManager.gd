extends Node

signal settings_changed

var hints_enabled: bool = true
var music_volume: float = 0.8
var sfx_volume: float = 1.0
var music_enabled: bool = true
var sfx_enabled: bool = true
var haptics_enabled: bool = false


func _ready() -> void:
	load_settings()
	apply_audio_settings()
	if SaveStore.get_section("settings").is_empty():
		save_settings()


func load_settings() -> void:
	var raw := SaveStore.get_section("settings")
	if raw.is_empty():
		return
	hints_enabled = bool(raw.get("hints_enabled", hints_enabled))
	music_volume = clampf(float(raw.get("music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(raw.get("sfx_volume", sfx_volume)), 0.0, 1.0)
	music_enabled = bool(raw.get("music_enabled", music_enabled))
	sfx_enabled = bool(raw.get("sfx_enabled", sfx_enabled))
	haptics_enabled = bool(raw.get("haptics_enabled", haptics_enabled))


func to_dict() -> Dictionary:
	return {
		"hints_enabled": hints_enabled,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"music_enabled": music_enabled,
		"sfx_enabled": sfx_enabled,
		"haptics_enabled": haptics_enabled,
	}


func save_settings() -> bool:
	return SaveStore.save_section("settings", to_dict())


func set_hints_enabled(v: bool) -> void:
	hints_enabled = v
	apply_audio_settings()
	save_settings()
	settings_changed.emit()


func set_music_enabled(v: bool) -> void:
	music_enabled = v
	apply_audio_settings()
	save_settings()
	settings_changed.emit()


func set_sfx_enabled(v: bool) -> void:
	sfx_enabled = v
	apply_audio_settings()
	save_settings()
	settings_changed.emit()


func set_haptics_enabled(v: bool) -> void:
	haptics_enabled = v
	apply_audio_settings()
	save_settings()
	settings_changed.emit()


func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	apply_audio_settings()
	save_settings()
	settings_changed.emit()


func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	apply_audio_settings()
	save_settings()
	settings_changed.emit()


func apply_audio_settings() -> void:
	var music_idx := AudioServer.get_bus_index("Music")
	if music_idx >= 0:
		AudioServer.set_bus_mute(music_idx, not music_enabled)
		AudioServer.set_bus_volume_db(music_idx, linear_to_db(clampf(music_volume, 0.0001, 1.0)))
	var sfx_idx := AudioServer.get_bus_index("SFX")
	if sfx_idx >= 0:
		AudioServer.set_bus_mute(sfx_idx, not sfx_enabled)
		AudioServer.set_bus_volume_db(sfx_idx, linear_to_db(clampf(sfx_volume, 0.0001, 1.0)))


func vibrate_light() -> void:
	vibrate_custom(18)


func vibrate_medium() -> void:
	vibrate_custom(40)


func vibrate_heavy() -> void:
	vibrate_custom(80)


func vibrate_custom(duration_ms: int) -> void:
	if haptics_enabled and duration_ms > 0:
		Input.vibrate_handheld(duration_ms)
