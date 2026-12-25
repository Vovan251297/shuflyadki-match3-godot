class_name SaveStore
extends RefCounted

const SAVE_PATH := "user://save_data.json"
const TMP_PATH := "user://save_data.json.tmp"
const BAK_PATH := "user://save_data.json.bak"
const SAVE_FILENAME := "save_data.json"
const TMP_FILENAME := "save_data.json.tmp"
const BAK_FILENAME := "save_data.json.bak"

static var _cache: Dictionary = {}
static var _loaded: bool = false


static func _try_read_dict(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return null


static func load_root() -> Dictionary:
	if _loaded:
		return _cache
	var from_save: Variant = _try_read_dict(SAVE_PATH)
	if from_save is Dictionary:
		_cache = (from_save as Dictionary).duplicate(true)
	else:
		var from_bak: Variant = _try_read_dict(BAK_PATH)
		if from_bak is Dictionary:
			_cache = (from_bak as Dictionary).duplicate(true)
		else:
			_cache = { "version": 1, "settings": {}, "game": {} }
	_loaded = true
	return _cache


static func get_section(section_name: String, default_value: Dictionary = {}) -> Dictionary:
	load_root()
	if _cache.has(section_name) and _cache[section_name] is Dictionary:
		return (_cache[section_name] as Dictionary).duplicate(true)
	return default_value.duplicate(true)


static func save_section(section_name: String, section_data: Dictionary) -> bool:
	load_root()
	_cache[section_name] = section_data.duplicate(true)
	return save_root(_cache)


static func save_root(data: Dictionary) -> bool:
	var json_text := JSON.stringify(data, "\t")

	var f := FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if f == null:
		push_error("SaveStore: failed to open temp file for writing: %s" % TMP_PATH)
		return false
	f.store_string(json_text)
	f.flush()
	f = null

	if not (_try_read_dict(TMP_PATH) is Dictionary):
		return false

	var dir := DirAccess.open("user://")
	if dir == null:
		return false

	if dir.file_exists(SAVE_FILENAME):
		if dir.file_exists(BAK_FILENAME):
			dir.remove(BAK_FILENAME)
		var bak_err := dir.rename(SAVE_FILENAME, BAK_FILENAME)
		if bak_err != OK:
			push_error("SaveStore: failed to rename save file to backup: %s" % SAVE_FILENAME)
			return false

	if dir.rename(TMP_FILENAME, SAVE_FILENAME) != OK:
		if dir.file_exists(BAK_FILENAME) and not dir.file_exists(SAVE_FILENAME):
			dir.rename(BAK_FILENAME, SAVE_FILENAME)
		return false

	_cache = data.duplicate(true)
	_loaded = true
	return true
