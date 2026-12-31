class_name LevelData
extends RefCounted
## Данные уровня, загруженные из JSON.

var level_id: int = 1
var biome: int = 1
var is_boss: bool = false
var title: String = ""
var moves: int = 20
var two_stars_score: int = 2000
var three_stars_score: int = 3500
var gem_colors_count: int = 6
var rows: int = 8
var cols: int = 8
var goals: Array[Dictionary] = []
var layout: Array = []


static func load_from_file(path: String) -> LevelData:
	if not FileAccess.file_exists(path):
		return null
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return from_dict(parsed)
	return null


static func from_dict(data: Dictionary) -> LevelData:
	var level := LevelData.new()
	level.level_id = int(data.get("level_id", 1))
	level.biome = int(data.get("biome", 1))
	level.is_boss = bool(data.get("is_boss", false))
	level.title = str(data.get("title", ""))
	level.moves = int(data.get("moves", 20))
	level.gem_colors_count = clampi(int(data.get("gem_colors_count", 6)), 4, 6)

	var thresholds: Dictionary = (
		data.get("star_thresholds", {})
		if data.get("star_thresholds") is Dictionary
		else {}
	)
	level.two_stars_score = maxi(100, int(thresholds.get("two_stars", 2000)))
	level.three_stars_score = maxi(
		level.two_stars_score + 100, int(thresholds.get("three_stars", 3500))
	)

	var gs: Array = (
		data.get("grid_size", [8, 8]) if data.get("grid_size") is Array else [8, 8]
	)
	level.rows = clampi(int(gs[0]) if gs.size() >= 1 else 8, 4, 10)
	level.cols = clampi(int(gs[1]) if gs.size() >= 2 else 8, 4, 10)

	level.goals.clear()
	var raw_goals: Array = data.get("goals", []) if data.get("goals") is Array else []
	for g in raw_goals:
		if g is Dictionary:
			level.goals.append({
				"type": str(g.get("type", "gem")),
				"color": int(g.get("color", -1)),
				"id": str(g.get("id", "")),
				"count": maxi(1, int(g.get("count", 1))),
			})

	var raw_layout: Array = (
		data.get("layout", []) if data.get("layout") is Array else []
	)
	level.layout = []
	for r in range(level.rows):
		var source_row: Array = (
			raw_layout[r] if r < raw_layout.size() and raw_layout[r] is Array else []
		)
		var out_row: Array = []
		for c in range(level.cols):
			out_row.append(str(source_row[c]) if c < source_row.size() else "1")
		level.layout.append(out_row)

	return level


static func parse_cell_token(token: String) -> CellData:
	var cell := CellData.new()
	var parts := token.strip_edges().to_upper().split("+", false)
	if parts.is_empty() or "0" in parts:
		cell.is_active = false
		cell.is_movable = false
		return cell

	for part in parts:
		match part:
			"1":
				pass
			"G":
				cell.floor_type = "grass"
				cell.floor_hp = 1
			"C1":
				cell.entity_type = "obstacle"
				cell.obstacle_type = "crate"
				cell.obstacle_hp = 1
				cell.obstacle_max_hp = 1
				cell.is_movable = false
			"C2":
				cell.entity_type = "obstacle"
				cell.obstacle_type = "crate"
				cell.obstacle_hp = 2
				cell.obstacle_max_hp = 2
				cell.is_movable = false
			"C3":
				cell.entity_type = "obstacle"
				cell.obstacle_type = "totem"
				cell.obstacle_hp = 3
				cell.obstacle_max_hp = 3
				cell.is_movable = false
			"W":
				cell.entity_type = "obstacle"
				cell.obstacle_type = "weed"
				cell.obstacle_hp = 1
				cell.obstacle_max_hp = 1
				cell.is_movable = false
			"V":
				cell.overlay_type = "vine"
				cell.overlay_hp = 1
			"I":
				cell.overlay_type = "ice_crust"
				cell.overlay_hp = 1
	return cell
