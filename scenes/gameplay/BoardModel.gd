class_name BoardModel
extends RefCounted
## Модель игрового поля: сетка, генерация, матчи, гравитация и ходы.
## Координаты клеток: Vector2i(col, row), сетка хранится построчно grid[row][col].

enum State {
	IDLE,
	SWAPPING,
	MATCHING,
	RESOLVING_EFFECTS,
	FALLING,
	REFILL_CHECK,
	END_TURN_TICK,
	SHUFFLING,
	WON,
	LOST,
}

const SCORE_GEM := 60
const SCORE_LAYER := 120
const SCORE_BOOSTER := 250
const SCORE_REMAINING_MOVE := 150

var state: State = State.IDLE
var level: LevelData
var rows: int = 8
var cols: int = 8
var grid: Array = []
var moves_left: int = 20
var moves_used: int = 0
var score: int = 0
var cascade_step: int = 0
var bought_extra_moves: bool = false
var super_booster_used: bool = false
var weed_destroyed_this_turn: bool = false
var goals: Array[Dictionary] = []
var available_moves: Array = []
var _rng := RandomNumberGenerator.new()
var _pending_combo: Dictionary = {}
var _pending_triggers: Array[Dictionary] = []
var _last_swap_cells: Array[Vector2i] = []


func in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < cols and pos.y >= 0 and pos.y < rows


func get_cell(pos: Vector2i) -> CellData:
	if not in_bounds(pos):
		return null
	return grid[pos.y][pos.x] as CellData


func are_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) + absi(a.y - b.y) == 1


func setup(level_data: LevelData, seed_val: int = 0) -> void:
	if level_data == null:
		state = State.IDLE
		return

	if seed_val != 0:
		_rng.seed = seed_val
	else:
		_rng.randomize()

	level = level_data
	rows = level_data.rows
	cols = level_data.cols
	moves_left = level_data.moves
	moves_used = 0
	score = 0
	cascade_step = 0
	bought_extra_moves = false
	super_booster_used = false
	weed_destroyed_this_turn = false
	_pending_combo = {}
	_pending_triggers.clear()
	_last_swap_cells.clear()

	grid = []
	for r in range(rows):
		var row_cells: Array = []
		for c in range(cols):
			var token := "1"
			if r < level_data.layout.size() and level_data.layout[r] is Array:
				var layout_row: Array = level_data.layout[r]
				if c < layout_row.size():
					token = str(layout_row[c])
			row_cells.append(LevelData.parse_cell_token(token))
		grid.append(row_cells)

	for r in range(rows):
		for c in range(cols):
			var cell := grid[r][c] as CellData
			if cell.is_active and cell.entity_type == "empty":
				cell.entity_type = "gem"
				cell.gem_color = _pick_initial_color(c, r)

	goals.clear()
	for raw_goal in level_data.goals:
		var goal_type := str(raw_goal.get("type", "gem"))
		var goal_id := str(raw_goal.get("id", ""))
		var goal_color := int(raw_goal.get("color", -1))
		var count := int(raw_goal.get("count", 0))
		if count <= 0 and goal_type == "floor":
			count = _count_floor_cells(goal_id)
		var target := maxi(1, count)
		goals.append({
			"type": goal_type,
			"color": goal_color,
			"id": goal_id,
			"target": target,
			"remaining": target,
		})

	_ensure_playable_start()
	state = State.IDLE


func _count_floor_cells(goal_id: String) -> int:
	var total := 0
	for r in range(rows):
		for c in range(cols):
			var cell := grid[r][c] as CellData
			if not cell.is_active or cell.floor_hp <= 0:
				continue
			if goal_id.is_empty() or cell.floor_type == goal_id:
				total += 1
	return total


func _is_frog_enabled() -> bool:
	return level != null and level.biome == 2


func _pick_initial_color(c: int, r: int) -> int:
	var color_count := maxi(2, level.gem_colors_count)
	var forbidden: Array[int] = []

	var left_1 := get_cell(Vector2i(c - 1, r))
	var left_2 := get_cell(Vector2i(c - 2, r))
	if (
		left_1 != null
		and left_2 != null
		and left_1.can_match_gem()
		and left_2.can_match_gem()
		and left_1.gem_color == left_2.gem_color
	):
		forbidden.append(left_1.gem_color)

	var up_1 := get_cell(Vector2i(c, r - 1))
	var up_2 := get_cell(Vector2i(c, r - 2))
	if (
		up_1 != null
		and up_2 != null
		and up_1.can_match_gem()
		and up_2.can_match_gem()
		and up_1.gem_color == up_2.gem_color
	):
		if not forbidden.has(up_1.gem_color):
			forbidden.append(up_1.gem_color)

	if _is_frog_enabled() and c >= 1 and r >= 1:
		var sq_left := get_cell(Vector2i(c - 1, r))
		var sq_up := get_cell(Vector2i(c, r - 1))
		var sq_diag := get_cell(Vector2i(c - 1, r - 1))
		if (
			sq_left != null
			and sq_up != null
			and sq_diag != null
			and sq_left.can_match_gem()
			and sq_up.can_match_gem()
			and sq_diag.can_match_gem()
			and sq_left.gem_color == sq_up.gem_color
			and sq_left.gem_color == sq_diag.gem_color
		):
			if not forbidden.has(sq_left.gem_color):
				forbidden.append(sq_left.gem_color)

	var candidates: Array[int] = []
	for color in range(color_count):
		if not forbidden.has(color):
			candidates.append(color)
	if candidates.is_empty():
		return _rng.randi_range(0, color_count - 1)
	return candidates[_rng.randi_range(0, candidates.size() - 1)]


func find_match_groups() -> Array[Dictionary]:
	var runs: Array[Dictionary] = []

	for r in range(rows):
		var c := 0
		while c < cols:
			var cell := grid[r][c] as CellData
			if not cell.can_match_gem():
				c += 1
				continue
			var color := cell.gem_color
			var cells: Array[Vector2i] = []
			while c < cols:
				var next_cell := grid[r][c] as CellData
				if next_cell.can_match_gem() and next_cell.gem_color == color:
					cells.append(Vector2i(c, r))
					c += 1
				else:
					break
			if cells.size() >= 3:
				runs.append({"color": color, "cells": cells, "orientation": "h"})

	for c in range(cols):
		var r := 0
		while r < rows:
			var cell := grid[r][c] as CellData
			if not cell.can_match_gem():
				r += 1
				continue
			var color := cell.gem_color
			var cells: Array[Vector2i] = []
			while r < rows:
				var next_cell := grid[r][c] as CellData
				if next_cell.can_match_gem() and next_cell.gem_color == color:
					cells.append(Vector2i(c, r))
					r += 1
				else:
					break
			if cells.size() >= 3:
				runs.append({"color": color, "cells": cells, "orientation": "v"})

	if _is_frog_enabled():
		for r in range(rows - 1):
			for c in range(cols - 1):
				var cell_00 := grid[r][c] as CellData
				var cell_10 := grid[r][c + 1] as CellData
				var cell_01 := grid[r + 1][c] as CellData
				var cell_11 := grid[r + 1][c + 1] as CellData
				if (
					cell_00.can_match_gem()
					and cell_10.can_match_gem()
					and cell_01.can_match_gem()
					and cell_11.can_match_gem()
					and cell_00.gem_color == cell_10.gem_color
					and cell_00.gem_color == cell_01.gem_color
					and cell_00.gem_color == cell_11.gem_color
				):
					var sq_color := cell_00.gem_color
					var sq_cells: Array[Vector2i] = [
						Vector2i(c, r),
						Vector2i(c + 1, r),
						Vector2i(c, r + 1),
						Vector2i(c + 1, r + 1),
					]
					var sq_set: Dictionary = {}
					for sq_pos in sq_cells:
						sq_set[sq_pos] = true
					runs.append({
						"orientation": "sq",
						"color": sq_color,
						"cells": sq_cells,
						"cell_set": sq_set,
					})

	if runs.is_empty():
		var empty_result: Array[Dictionary] = []
		return empty_result

	var run_sets: Array[Dictionary] = []
	for run in runs:
		var cells_set: Dictionary = {}
		var run_cells: Array = run["cells"]
		for pos in run_cells:
			cells_set[pos] = true
		run_sets.append(cells_set)

	var parent: Array[int] = []
	for i in range(runs.size()):
		parent.append(i)

	for i in range(runs.size()):
		for j in range(i + 1, runs.size()):
			if int(runs[i]["color"]) != int(runs[j]["color"]):
				continue
			if _dictionaries_intersect(run_sets[i], run_sets[j]):
				_uf_union(parent, i, j)

	var groups: Array[Dictionary] = []
	var group_index: Dictionary = {}
	for i in range(runs.size()):
		var root := _uf_find(parent, i)
		if not group_index.has(root):
			group_index[root] = groups.size()
			groups.append({"runs": []})
		var group_pos: int = group_index[root]
		var group_runs: Array = groups[group_pos]["runs"]
		group_runs.append(i)

	var result: Array[Dictionary] = []
	for group in groups:
		var group_runs: Array = group["runs"]
		var seen: Dictionary = {}
		var all_cells: Array[Vector2i] = []
		var group_color := -1
		var max_h_run := 0
		var max_v_run := 0
		var has_sq := false
		var longest_cells: Array[Vector2i] = []
		var h_cells: Dictionary = {}
		var v_cells: Dictionary = {}

		for run_index in group_runs:
			var run: Dictionary = runs[run_index]
			group_color = int(run["color"])
			var run_cells: Array = run["cells"]
			var orientation := str(run["orientation"])
			if orientation == "h":
				max_h_run = maxi(max_h_run, run_cells.size())
				for pos in run_cells:
					h_cells[pos] = true
			elif orientation == "v":
				max_v_run = maxi(max_v_run, run_cells.size())
				for pos in run_cells:
					v_cells[pos] = true
			elif orientation == "sq":
				has_sq = true
			if run_cells.size() > longest_cells.size():
				longest_cells.clear()
				for pos in run_cells:
					longest_cells.append(pos)
			for pos in run_cells:
				if not seen.has(pos):
					seen[pos] = true
					all_cells.append(pos)

		var has_h := max_h_run >= 3
		var has_v := max_v_run >= 3
		var spawn_booster := "none"
		if max_h_run >= 5 or max_v_run >= 5:
			spawn_booster = "multiball"
		elif has_h and has_v:
			spawn_booster = "bomb"
		elif max_h_run == 4:
			spawn_booster = "rocket_h"
		elif max_v_run == 4:
			spawn_booster = "rocket_v"
		elif has_sq:
			spawn_booster = "frog"

		var prefer_pos: Vector2i = all_cells[0]
		var found_intersection := false
		for pos in h_cells.keys():
			if v_cells.has(pos):
				prefer_pos = pos
				found_intersection = true
				break
		if not found_intersection and not longest_cells.is_empty():
			prefer_pos = longest_cells[longest_cells.size() / 2]

		result.append({
			"color": group_color,
			"cells": all_cells,
			"spawn_booster": spawn_booster,
			"prefer_pos": prefer_pos,
		})
	return result


func _dictionaries_intersect(a: Dictionary, b: Dictionary) -> bool:
	if a.size() > b.size():
		var tmp := a
		a = b
		b = tmp
	for key in a.keys():
		if b.has(key):
			return true
	return false


func _uf_find(parent: Array, index: int) -> int:
	var root := index
	while int(parent[root]) != root:
		root = int(parent[root])
	var node := index
	while int(parent[node]) != root:
		var next_node := int(parent[node])
		parent[node] = root
		node = next_node
	return root


func _uf_union(parent: Array, a: int, b: int) -> void:
	var root_a := _uf_find(parent, a)
	var root_b := _uf_find(parent, b)
	if root_a != root_b:
		parent[root_b] = root_a


func _has_match_at(pos: Vector2i) -> bool:
	var cell := get_cell(pos)
	if cell == null or not cell.can_match_gem():
		return false
	var color := cell.gem_color

	var horizontal := 1
	var x := pos.x - 1
	while x >= 0:
		var left_cell := grid[pos.y][x] as CellData
		if left_cell.can_match_gem() and left_cell.gem_color == color:
			horizontal += 1
			x -= 1
		else:
			break
	x = pos.x + 1
	while x < cols:
		var right_cell := grid[pos.y][x] as CellData
		if right_cell.can_match_gem() and right_cell.gem_color == color:
			horizontal += 1
			x += 1
		else:
			break
	if horizontal >= 3:
		return true

	var vertical := 1
	var y := pos.y - 1
	while y >= 0:
		var up_cell := grid[y][pos.x] as CellData
		if up_cell.can_match_gem() and up_cell.gem_color == color:
			vertical += 1
			y -= 1
		else:
			break
	y = pos.y + 1
	while y < rows:
		var down_cell := grid[y][pos.x] as CellData
		if down_cell.can_match_gem() and down_cell.gem_color == color:
			vertical += 1
			y += 1
		else:
			break
	if vertical >= 3:
		return true

	if _is_frog_enabled():
		for dx in [-1, 0]:
			for dy in [-1, 0]:
				var sq_top_left := Vector2i(pos.x + dx, pos.y + dy)
				var sq_matches := true
				for ox in range(2):
					for oy in range(2):
						var sq_pos := Vector2i(sq_top_left.x + ox, sq_top_left.y + oy)
						if not in_bounds(sq_pos):
							sq_matches = false
							break
						var sq_cell := get_cell(sq_pos)
						if (
							sq_cell == null
							or not sq_cell.can_match_gem()
							or sq_cell.gem_color != color
						):
							sq_matches = false
							break
					if not sq_matches:
						break
				if sq_matches:
					return true
	return false


func refresh_available_moves() -> Array:
	available_moves.clear()

	for r in range(rows):
		for c in range(cols):
			var pos := Vector2i(c, r)
			_append_swap_if_valid(pos, Vector2i(c + 1, r))
			_append_swap_if_valid(pos, Vector2i(c, r + 1))

	# Тап по бонусу добавляется в конец, чтобы подсказка сначала предлагала обмен.
	for r in range(rows):
		for c in range(cols):
			var cell := grid[r][c] as CellData
			if cell.is_active and cell.overlay_hp <= 0 and cell.entity_type == "booster":
				available_moves.append([Vector2i(c, r), Vector2i(c, r)])

	return available_moves


func _append_swap_if_valid(a: Vector2i, b: Vector2i) -> void:
	if not in_bounds(b):
		return
	var cell_a := get_cell(a)
	var cell_b := get_cell(b)
	if cell_a == null or cell_b == null:
		return
	if not cell_a.can_swap() or not cell_b.can_swap():
		return

	if cell_a.entity_type == "booster" or cell_b.entity_type == "booster":
		available_moves.append([a, b])
		return

	if cell_a.gem_color == cell_b.gem_color:
		return

	var a_type := cell_a.entity_type
	var a_color := cell_a.gem_color
	var a_booster := cell_a.booster_type
	cell_a.entity_type = cell_b.entity_type
	cell_a.gem_color = cell_b.gem_color
	cell_a.booster_type = cell_b.booster_type
	cell_b.entity_type = a_type
	cell_b.gem_color = a_color
	cell_b.booster_type = a_booster

	var creates_match := _has_match_at(a) or _has_match_at(b)

	cell_b.entity_type = cell_a.entity_type
	cell_b.gem_color = cell_a.gem_color
	cell_b.booster_type = cell_a.booster_type
	cell_a.entity_type = a_type
	cell_a.gem_color = a_color
	cell_a.booster_type = a_booster

	if creates_match:
		available_moves.append([a, b])


func get_hint_move() -> Array:
	if available_moves.is_empty():
		return []
	return available_moves[0]


func shuffle_board(max_attempts: int = 30) -> bool:
	var positions: Array[Vector2i] = []
	var colors: Array[int] = []
	for r in range(rows):
		for c in range(cols):
			var cell := grid[r][c] as CellData
			if (
				cell.is_active
				and cell.is_movable
				and cell.overlay_hp <= 0
				and cell.entity_type == "gem"
			):
				positions.append(Vector2i(c, r))
				colors.append(cell.gem_color)

	if positions.size() < 2:
		return false

	var original_colors: Array[int] = []
	for color in colors:
		original_colors.append(color)

	for _attempt in range(max_attempts):
		_shuffle_array(colors)
		_apply_colors(positions, colors)
		if not find_match_groups().is_empty():
			continue
		refresh_available_moves()
		if not available_moves.is_empty():
			return true

	# Резерв: локальные обмены цветов между парами клеток.
	_apply_colors(positions, original_colors)
	var local_attempts := maxi(max_attempts * 4, 40)
	for _attempt in range(local_attempts):
		if positions.size() < 2:
			break
		var index_a := _rng.randi_range(0, positions.size() - 1)
		var index_b := _rng.randi_range(0, positions.size() - 1)
		if index_a == index_b:
			continue
		var pos_a: Vector2i = positions[index_a]
		var pos_b: Vector2i = positions[index_b]
		var cell_a := get_cell(pos_a)
		var cell_b := get_cell(pos_b)
		var swap_color := cell_a.gem_color
		cell_a.gem_color = cell_b.gem_color
		cell_b.gem_color = swap_color
		if find_match_groups().is_empty():
			refresh_available_moves()
			if not available_moves.is_empty():
				return true
		var revert_color := cell_a.gem_color
		cell_a.gem_color = cell_b.gem_color
		cell_b.gem_color = revert_color

	_apply_colors(positions, original_colors)
	refresh_available_moves()
	return false


func _shuffle_array(values: Array) -> void:
	for i in range(values.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp: Variant = values[i]
		values[i] = values[j]
		values[j] = tmp


func _apply_colors(positions: Array[Vector2i], colors: Array) -> void:
	for i in range(positions.size()):
		var cell := get_cell(positions[i])
		if cell != null:
			cell.gem_color = int(colors[i])


func _ensure_playable_start() -> void:
	refresh_available_moves()
	var guard := 0
	while guard < 12:
		guard += 1
		var has_matches := not find_match_groups().is_empty()
		refresh_available_moves()
		if not has_matches and not available_moves.is_empty():
			return
		if has_matches:
			if shuffle_board():
				return
			_clear_matches_silently()
			apply_gravity_and_refill()
			refresh_available_moves()
			continue
		if shuffle_board():
			return
		_nudge_board()
		refresh_available_moves()


func _clear_matches_silently() -> void:
	for group in find_match_groups():
		var group_cells: Array = group["cells"]
		for pos in group_cells:
			var cell := get_cell(pos)
			if cell == null:
				continue
			cell.entity_type = "empty"
			cell.gem_color = -1
			cell.booster_type = "none"


func _nudge_board() -> void:
	var positions: Array[Vector2i] = []
	for r in range(rows):
		for c in range(cols):
			var cell := grid[r][c] as CellData
			if (
				cell.is_active
				and cell.is_movable
				and cell.overlay_hp <= 0
				and cell.entity_type == "gem"
			):
				positions.append(Vector2i(c, r))
	if positions.size() < 2:
		return
	for _i in range(3):
		var index_a := _rng.randi_range(0, positions.size() - 1)
		var index_b := _rng.randi_range(0, positions.size() - 1)
		if index_a == index_b:
			continue
		var cell_a := get_cell(positions[index_a])
		var cell_b := get_cell(positions[index_b])
		var swap_color := cell_a.gem_color
		cell_a.gem_color = cell_b.gem_color
		cell_b.gem_color = swap_color


func apply_gravity_and_refill() -> Dictionary:
	var origin_grid := _make_origin_grid()
	_settle_falls(origin_grid)

	var spawn_serial: Dictionary = {}
	var guard := 0
	var max_guard := rows * cols * 3 + 64
	while _has_empty_playable() and guard < max_guard:
		guard += 1
		var spawned_any := false
		for c in range(cols):
			var target_row := _spawn_target_in_column(c)
			if target_row >= 0:
				spawn_serial[c] = int(spawn_serial.get(c, 0)) + 1
				_spawn_tracked(origin_grid, Vector2i(c, target_row), -int(spawn_serial[c]))
				spawned_any = true
		if not spawned_any:
			# Изолированные пустые клетки: спавн прямо в них.
			for c in range(cols):
				for r in range(rows):
					var pos := Vector2i(c, r)
					if get_cell(pos).is_empty_playable():
						spawn_serial[c] = int(spawn_serial.get(c, 0)) + 1
						_spawn_tracked(origin_grid, pos, -int(spawn_serial[c]))
						spawned_any = true
						break
		if not spawned_any:
			break
		_settle_falls(origin_grid)

	var moved: Array[Dictionary] = []
	var spawned: Array[Dictionary] = []
	for r in range(rows):
		for c in range(cols):
			var pos := Vector2i(c, r)
			var cell := grid[r][c] as CellData
			if cell.entity_type != "gem" and cell.entity_type != "booster":
				continue
			var origin: Variant = origin_grid[r][c]
			if typeof(origin) == TYPE_VECTOR2I:
				if origin != pos:
					moved.append({"from": origin, "to": pos})
			elif typeof(origin) == TYPE_INT:
				spawned.append({
					"pos": pos,
					"color": cell.gem_color,
					"from_row": int(origin),
				})

	return {"moved": moved, "spawned": spawned}


func _make_origin_grid() -> Array:
	var origin_grid: Array = []
	for r in range(rows):
		var origin_row: Array = []
		for c in range(cols):
			origin_row.append(Vector2i(c, r))
		origin_grid.append(origin_row)
	return origin_grid


func _settle_falls(origin_grid: Array) -> void:
	var moved_any := true
	var guard := 0
	var max_guard := rows * cols * 4 + 64
	while moved_any and guard < max_guard:
		guard += 1
		moved_any = false

		for r in range(rows - 2, -1, -1):
			for c in range(cols):
				var from_pos := Vector2i(c, r)
				var cell := get_cell(from_pos)
				if cell == null or not cell.can_fall():
					continue
				var below_pos := Vector2i(c, r + 1)
				var below := get_cell(below_pos)
				if below != null and below.is_empty_playable():
					_move_tracked(origin_grid, from_pos, below_pos)
					moved_any = true

		if moved_any:
			continue
		if not _has_empty_playable():
			break

		var diagonal_moved := false
		for r in range(rows - 1, 0, -1):
			if diagonal_moved:
				break
			for c in range(cols):
				var pos := Vector2i(c, r)
				var cell := get_cell(pos)
				if not cell.is_empty_playable():
					continue
				if not _blocked_above(c, r):
					continue
				var cand_a := Vector2i(c - 1, r - 1)
				var cand_b := Vector2i(c + 1, r - 1)
				var candidates: Array[Vector2i] = [cand_a, cand_b]
				if _rng.randi() % 2 != 0:
					candidates.reverse()
				for cand in candidates:
					if not in_bounds(cand):
						continue
					var cand_cell := get_cell(cand)
					if cand_cell.can_fall():
						_move_tracked(origin_grid, cand, pos)
						diagonal_moved = true
						moved_any = true
						break
				if diagonal_moved:
					break


func _blocked_above(c: int, r: int) -> bool:
	var above_pos := Vector2i(c, r - 1)
	if not in_bounds(above_pos):
		return true
	var above := get_cell(above_pos)
	if not above.is_active:
		return true
	if above.can_fall():
		return false
	if above.is_empty_playable():
		return false
	return true


func _move_tracked(origin_grid: Array, from_pos: Vector2i, to_pos: Vector2i) -> void:
	var origin: Variant = origin_grid[from_pos.y][from_pos.x]
	var from_cell := get_cell(from_pos)
	var to_cell := get_cell(to_pos)
	to_cell.entity_type = from_cell.entity_type
	to_cell.gem_color = from_cell.gem_color
	to_cell.booster_type = from_cell.booster_type
	from_cell.entity_type = "empty"
	from_cell.gem_color = -1
	from_cell.booster_type = "none"
	origin_grid[to_pos.y][to_pos.x] = origin
	origin_grid[from_pos.y][from_pos.x] = from_pos


func _has_empty_playable() -> bool:
	for r in range(rows):
		for c in range(cols):
			var cell := grid[r][c] as CellData
			if cell.is_empty_playable():
				return true
	return false


func _spawn_target_in_column(c: int) -> int:
	var segment_start := true
	for r in range(rows):
		var cell := grid[r][c] as CellData
		if not cell.is_active:
			segment_start = true
			continue
		if segment_start and cell.is_empty_playable():
			return r
		segment_start = false
	return -1


func _spawn_tracked(origin_grid: Array, pos: Vector2i, from_row: int) -> void:
	var cell := get_cell(pos)
	cell.entity_type = "gem"
	cell.gem_color = _rng.randi_range(0, maxi(0, level.gem_colors_count - 1))
	cell.booster_type = "none"
	origin_grid[pos.y][pos.x] = from_row


func are_all_goals_complete() -> bool:
	for goal in goals:
		if int(goal["remaining"]) > 0:
			return false
	return true


func _decrement_goal(goal_type: String, id_or_color: Variant) -> void:
	for goal in goals:
		if str(goal["type"]) != goal_type:
			continue
		var matches := false
		if goal_type == "gem":
			matches = int(id_or_color) == int(goal["color"])
		else:
			matches = str(id_or_color) == str(goal["id"])
		if matches:
			goal["remaining"] = maxi(0, int(goal["remaining"]) - 1)


func _swap_entities(ca: CellData, cb: CellData) -> void:
	var type_tmp := ca.entity_type
	var color_tmp := ca.gem_color
	var booster_tmp := ca.booster_type
	ca.entity_type = cb.entity_type
	ca.gem_color = cb.gem_color
	ca.booster_type = cb.booster_type
	cb.entity_type = type_tmp
	cb.gem_color = color_tmp
	cb.booster_type = booster_tmp


func try_swap(a: Vector2i, b: Vector2i) -> Dictionary:
	if state != State.IDLE or not are_adjacent(a, b):
		return {"valid": false, "kind": "invalid"}

	var ca := get_cell(a)
	var cb := get_cell(b)
	if ca == null or cb == null or not ca.can_swap() or not cb.can_swap():
		return {"valid": false, "kind": "invalid"}

	var a_was_booster := ca.entity_type == "booster"
	var b_was_booster := cb.entity_type == "booster"

	_swap_entities(ca, cb)

	# Типы читаются после обмена: в `a` теперь лежат данные из `b`, и наоборот.
	var type_a := ca.booster_type
	var type_b := cb.booster_type

	if a_was_booster and b_was_booster:
		moves_left = maxi(0, moves_left - 1)
		moves_used += 1
		cascade_step = 0
		weed_destroyed_this_turn = false
		_last_swap_cells = [a, b]
		_pending_combo = {"a": a, "b": b, "type_a": type_a, "type_b": type_b}
		state = State.RESOLVING_EFFECTS
		return {"valid": true, "kind": "booster_combo"}

	if a_was_booster or b_was_booster:
		moves_left = maxi(0, moves_left - 1)
		moves_used += 1
		cascade_step = 0
		weed_destroyed_this_turn = false
		_last_swap_cells = [a, b]
		# После обмена бустер лежит на клетке, где до свайпа была фишка.
		var booster_pos := a
		var gem_pos := b
		if get_cell(a).entity_type != "booster":
			booster_pos = b
			gem_pos = a
		var booster_type := get_cell(booster_pos).booster_type
		var target_color := -1
		if booster_type == "multiball":
			target_color = get_cell(gem_pos).gem_color
		_pending_triggers.append({
			"pos": booster_pos,
			"booster_type": booster_type,
			"target_color": target_color,
		})
		state = State.RESOLVING_EFFECTS
		return {"valid": true, "kind": "booster_swap"}

	if find_match_groups().is_empty():
		_swap_entities(ca, cb)
		return {"valid": false, "kind": "invalid"}

	moves_left = maxi(0, moves_left - 1)
	moves_used += 1
	cascade_step = 0
	weed_destroyed_this_turn = false
	# Целевая клетка свайпа идёт первой: бонус за ход спавнится в ней.
	_last_swap_cells = [b, a]
	state = State.MATCHING
	return {"valid": true, "kind": "match"}


func try_tap_cell(pos: Vector2i) -> Dictionary:
	if state != State.IDLE:
		return {"valid": false, "kind": "invalid"}

	var cell := get_cell(pos)
	if (
		cell == null
		or not cell.is_active
		or cell.overlay_hp > 0
		or cell.entity_type != "booster"
	):
		return {"valid": false, "kind": "invalid"}

	moves_left = maxi(0, moves_left - 1)
	moves_used += 1
	cascade_step = 0
	weed_destroyed_this_turn = false
	_last_swap_cells.clear()

	var target_color := -1
	if cell.booster_type == "multiball":
		target_color = _most_common_gem_color()
	_pending_triggers.append({
		"pos": pos,
		"booster_type": cell.booster_type,
		"target_color": target_color,
	})
	state = State.RESOLVING_EFFECTS
	return {"valid": true, "kind": "booster_tap"}


func _is_rocket(booster_type: String) -> bool:
	return booster_type == "rocket_h" or booster_type == "rocket_v"


func _most_common_gem_color() -> int:
	var counts: Dictionary = {}
	for r in range(rows):
		for c in range(cols):
			var cell := grid[r][c] as CellData
			if cell.is_active and cell.entity_type == "gem" and cell.gem_color >= 0:
				var color := cell.gem_color
				counts[color] = int(counts.get(color, 0)) + 1

	var color_limit := 6
	if level != null:
		color_limit = maxi(6, level.gem_colors_count)

	var best_color := -1
	var best_count := 0
	for color in range(color_limit):
		var count := int(counts.get(color, 0))
		if count > best_count:
			best_count = count
			best_color = color
	return best_color


func _orthogonal_neighbors(pos: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var candidates: Array[Vector2i] = [
		Vector2i(pos.x, pos.y - 1),
		Vector2i(pos.x, pos.y + 1),
		Vector2i(pos.x - 1, pos.y),
		Vector2i(pos.x + 1, pos.y),
	]
	for candidate in candidates:
		if in_bounds(candidate):
			result.append(candidate)
	return result


func _clear_cell_at(pos: Vector2i) -> void:
	var cell := get_cell(pos)
	if cell == null:
		return
	cell.entity_type = "empty"
	cell.gem_color = -1
	cell.booster_type = "none"


func _clear_gem_at(pos: Vector2i, cleared_set: Dictionary) -> void:
	var cell := get_cell(pos)
	if cell == null:
		return
	if cell.entity_type == "gem":
		_decrement_goal("gem", cell.gem_color)
	cell.entity_type = "empty"
	cell.gem_color = -1
	cell.booster_type = "none"
	cleared_set[pos] = true


func _apply_effect_hit(
	pos: Vector2i,
	activated_boosters: Dictionary,
	cleared_set: Dictionary,
	damaged_set: Dictionary
) -> void:
	var cell := get_cell(pos)
	if cell == null or not cell.is_active:
		return

	if cell.overlay_hp > 0:
		var old_overlay := cell.overlay_type
		cell.overlay_hp -= 1
		if cell.overlay_hp <= 0:
			cell.overlay_type = "none"
		_decrement_goal("overlay", old_overlay)
		score += SCORE_LAYER
		damaged_set[pos] = true
		return

	if cell.entity_type == "obstacle":
		_damage_obstacle_at(pos)
		damaged_set[pos] = true
		return

	if cell.entity_type == "booster":
		if not activated_boosters.has(pos):
			_pending_triggers.append({
				"pos": pos,
				"booster_type": cell.booster_type,
				"target_color": -1,
			})
		return

	if cell.entity_type == "gem":
		_decrement_goal("gem", cell.gem_color)
		cell.entity_type = "empty"
		cell.gem_color = -1
		cell.booster_type = "none"
		score += int(round(float(SCORE_GEM) * (1.0 + 0.25 * float(cascade_step))))
		cleared_set[pos] = true
		if cell.floor_hp > 0:
			var old_floor := cell.floor_type
			cell.floor_type = "none"
			cell.floor_hp = 0
			_decrement_goal("floor", old_floor)
			score += SCORE_LAYER
		return

	if cell.entity_type == "empty" and cell.floor_hp > 0:
		var old_floor := cell.floor_type
		cell.floor_type = "none"
		cell.floor_hp = 0
		_decrement_goal("floor", old_floor)
		score += SCORE_LAYER
		damaged_set[pos] = true


func _damage_obstacle_at(pos: Vector2i) -> bool:
	var cell := get_cell(pos)
	if cell == null or not cell.is_active or cell.entity_type != "obstacle":
		return false

	cell.obstacle_hp -= 1
	score += SCORE_LAYER
	if cell.obstacle_hp <= 0:
		var old_obstacle := cell.obstacle_type
		if old_obstacle == "weed":
			weed_destroyed_this_turn = true
		_decrement_goal("obstacle", old_obstacle)
		cell.entity_type = "empty"
		cell.obstacle_type = "none"
		cell.obstacle_hp = 0
		cell.obstacle_max_hp = 0
		cell.is_movable = true
		_sync_weed_goal()
	return true


func _count_obstacles(obstacle_type: String) -> int:
	var total := 0
	for r in range(rows):
		for c in range(cols):
			var cell := grid[r][c] as CellData
			if (
				cell.is_active
				and cell.entity_type == "obstacle"
				and cell.obstacle_type == obstacle_type
			):
				total += 1
	return total


func _sync_weed_goal() -> void:
	for goal in goals:
		if str(goal["type"]) == "obstacle" and str(goal["id"]) == "weed":
			goal["remaining"] = _count_obstacles("weed")


func _pick_spawn_pos(group: Dictionary) -> Vector2i:
	var group_cells: Array = group["cells"]
	for swap_pos in _last_swap_cells:
		if not group_cells.has(swap_pos):
			continue
		var swap_cell := get_cell(swap_pos)
		if swap_cell != null and swap_cell.overlay_hp <= 0:
			return swap_pos

	var prefer_pos: Vector2i = group["prefer_pos"]
	var prefer_cell := get_cell(prefer_pos)
	if prefer_cell != null and prefer_cell.overlay_hp <= 0:
		return prefer_pos

	for pos in group_cells:
		var cell := get_cell(pos)
		if cell != null and cell.overlay_hp <= 0:
			return pos
	return Vector2i(-1, -1)


func _pick_frog_target(excluded: Dictionary = {}) -> Vector2i:
	var best_tier := 99
	var best_hp := 999999
	var candidates: Array[Vector2i] = []

	for r in range(rows):
		for c in range(cols):
			var pos := Vector2i(c, r)
			if excluded.has(pos):
				continue
			var cell := get_cell(pos)
			if cell == null or not cell.is_active:
				continue
			if (
				cell.entity_type == "empty"
				and cell.floor_hp <= 0
				and cell.overlay_hp <= 0
			):
				continue

			var tier := -1
			var hp_score := 0

			for goal in goals:
				if int(goal["remaining"]) <= 0:
					continue
				var goal_type := str(goal["type"])
				var matched_goal := false
				var goal_hp := 0
				if goal_type == "obstacle":
					if (
						cell.entity_type == "obstacle"
						and cell.obstacle_type == str(goal["id"])
					):
						matched_goal = true
						goal_hp = maxi(1, cell.obstacle_hp)
				elif goal_type == "overlay":
					if (
						cell.overlay_hp > 0
						and cell.overlay_type == str(goal["id"])
					):
						matched_goal = true
						goal_hp = maxi(1, cell.overlay_hp)
				elif goal_type == "floor":
					if (
						cell.floor_hp > 0
						and cell.floor_type == str(goal["id"])
					):
						matched_goal = true
						goal_hp = maxi(1, cell.floor_hp)
						if cell.overlay_hp > 0:
							goal_hp += cell.overlay_hp
						if cell.entity_type == "obstacle":
							goal_hp += cell.obstacle_hp
				elif goal_type == "gem":
					if (
						cell.entity_type == "gem"
						and cell.gem_color == int(goal["color"])
					):
						matched_goal = true
						goal_hp = 1 + maxi(0, cell.overlay_hp)
				if matched_goal:
					if tier != 0 or goal_hp < hp_score:
						tier = 0
						hp_score = goal_hp

			if tier < 0:
				if cell.entity_type == "obstacle":
					tier = 1
					hp_score = maxi(1, cell.obstacle_hp)
				elif cell.overlay_hp > 0:
					tier = 1
					hp_score = maxi(1, cell.overlay_hp)
				elif cell.floor_hp > 0:
					tier = 1
					hp_score = maxi(1, cell.floor_hp)
				elif cell.entity_type == "gem":
					tier = 2
					hp_score = 1

			if tier < 0:
				continue

			if tier < best_tier or (tier == best_tier and hp_score < best_hp):
				best_tier = tier
				best_hp = hp_score
				candidates.clear()
				candidates.append(pos)
			elif tier == best_tier and hp_score == best_hp:
				candidates.append(pos)

	if candidates.is_empty():
		return Vector2i(-1, -1)
	return candidates[_rng.randi_range(0, candidates.size() - 1)]


func resolve_step() -> Dictionary:
	var activated_boosters: Dictionary = {}
	var cleared_set: Dictionary = {}
	var damaged_set: Dictionary = {}
	var fx_list: Array[Dictionary] = []
	var spawned_boosters: Array[Dictionary] = []
	var had_changes := false
	var had_effect_branch := not _pending_combo.is_empty() or not _pending_triggers.is_empty()

	if not _pending_combo.is_empty():
		var combo := _pending_combo
		_pending_combo = {}
		var combo_a: Vector2i = combo["a"]
		var combo_b: Vector2i = combo["b"]
		var type_a := str(combo["type_a"])
		var type_b := str(combo["type_b"])

		activated_boosters[combo_a] = true
		activated_boosters[combo_b] = true
		_clear_cell_at(combo_a)
		_clear_cell_at(combo_b)
		cleared_set[combo_a] = true
		cleared_set[combo_b] = true
		score += SCORE_BOOSTER * 2
		had_changes = true

		var both_rockets := _is_rocket(type_a) and _is_rocket(type_b)
		var rocket_bomb := (
			(_is_rocket(type_a) and type_b == "bomb")
			or (type_a == "bomb" and _is_rocket(type_b))
		)
		var both_bombs := type_a == "bomb" and type_b == "bomb"
		var multi_with_rocket := (
			(type_a == "multiball" and _is_rocket(type_b))
			or (type_b == "multiball" and _is_rocket(type_a))
		)
		var multi_with_bomb := (
			(type_a == "multiball" and type_b == "bomb")
			or (type_b == "multiball" and type_a == "bomb")
		)
		var both_multiballs := type_a == "multiball" and type_b == "multiball"
		var both_frogs := type_a == "frog" and type_b == "frog"
		var frog_with_rocket := (
			(type_a == "frog" and _is_rocket(type_b))
			or (type_b == "frog" and _is_rocket(type_a))
		)
		var frog_with_bomb := (
			(type_a == "frog" and type_b == "bomb")
			or (type_b == "frog" and type_a == "bomb")
		)
		var multi_with_frog := (
			(type_a == "multiball" and type_b == "frog")
			or (type_b == "multiball" and type_a == "frog")
		)

		if both_rockets:
			fx_list.append({"kind": "cross", "center": combo_b})
			var cross_hits: Dictionary = {}
			for c in range(cols):
				cross_hits[Vector2i(c, combo_b.y)] = true
			for r in range(rows):
				cross_hits[Vector2i(combo_b.x, r)] = true
			for hit_pos in cross_hits.keys():
				_apply_effect_hit(hit_pos, activated_boosters, cleared_set, damaged_set)
		elif rocket_bomb:
			fx_list.append({"kind": "mega_cross", "center": combo_b})
			var mega_hits: Dictionary = {}
			for dy in range(-1, 2):
				for c in range(cols):
					var row_pos := Vector2i(c, combo_b.y + dy)
					if in_bounds(row_pos):
						mega_hits[row_pos] = true
			for dx in range(-1, 2):
				for r in range(rows):
					var col_pos := Vector2i(combo_b.x + dx, r)
					if in_bounds(col_pos):
						mega_hits[col_pos] = true
			for hit_pos in mega_hits.keys():
				_apply_effect_hit(hit_pos, activated_boosters, cleared_set, damaged_set)
		elif both_bombs:
			fx_list.append({"kind": "blast", "center": combo_b, "radius": 2})
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var blast_pos := Vector2i(combo_b.x + dx, combo_b.y + dy)
					if in_bounds(blast_pos):
						_apply_effect_hit(
							blast_pos, activated_boosters, cleared_set, damaged_set
						)
		elif both_frogs:
			var excluded_frogs: Dictionary = {}
			excluded_frogs[combo_a] = true
			excluded_frogs[combo_b] = true
			for _i in range(3):
				var frog_target := _pick_frog_target(excluded_frogs)
				if not in_bounds(frog_target):
					continue
				excluded_frogs[frog_target] = true
				fx_list.append({
					"kind": "frog",
					"origin": combo_b,
					"target": frog_target,
					"payload": "",
				})
				_apply_effect_hit(
					frog_target, activated_boosters, cleared_set, damaged_set
				)
		elif frog_with_rocket:
			var rocket_kind := type_b if _is_rocket(type_b) else type_a
			var rocket_excluded: Dictionary = {}
			rocket_excluded[combo_a] = true
			rocket_excluded[combo_b] = true
			var rocket_target := _pick_frog_target(rocket_excluded)
			if in_bounds(rocket_target):
				fx_list.append({
					"kind": "frog",
					"origin": combo_b,
					"target": rocket_target,
					"payload": rocket_kind,
				})
				fx_list.append({"kind": rocket_kind, "center": rocket_target})
				if rocket_kind == "rocket_h":
					for c in range(cols):
						_apply_effect_hit(
							Vector2i(c, rocket_target.y),
							activated_boosters,
							cleared_set,
							damaged_set
						)
				else:
					for r in range(rows):
						_apply_effect_hit(
							Vector2i(rocket_target.x, r),
							activated_boosters,
							cleared_set,
							damaged_set
						)
		elif frog_with_bomb:
			var bomb_excluded: Dictionary = {}
			bomb_excluded[combo_a] = true
			bomb_excluded[combo_b] = true
			var bomb_target := _pick_frog_target(bomb_excluded)
			if in_bounds(bomb_target):
				fx_list.append({
					"kind": "frog",
					"origin": combo_b,
					"target": bomb_target,
					"payload": "bomb",
				})
				fx_list.append({"kind": "blast", "center": bomb_target, "radius": 1})
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var frog_blast_pos := Vector2i(
							bomb_target.x + dx, bomb_target.y + dy
						)
						if in_bounds(frog_blast_pos):
							_apply_effect_hit(
								frog_blast_pos,
								activated_boosters,
								cleared_set,
								damaged_set
							)
		elif multi_with_rocket or multi_with_bomb or multi_with_frog:
			var convert_to := ""
			if multi_with_frog:
				convert_to = "frog"
			elif multi_with_bomb:
				convert_to = "bomb"
			var target_color := _most_common_gem_color()
			var targets: Array[Vector2i] = []
			if target_color >= 0:
				for r in range(rows):
					for c in range(cols):
						var cell := grid[r][c] as CellData
						if (
							not cell.is_active
							or cell.entity_type != "gem"
							or cell.gem_color != target_color
							or cell.overlay_hp > 0
						):
							continue
						var new_type := convert_to
						if new_type.is_empty():
							new_type = "rocket_h" if _rng.randi() % 2 == 0 else "rocket_v"
						var cell_pos := Vector2i(c, r)
						cell.entity_type = "booster"
						cell.booster_type = new_type
						cell.gem_color = -1
						targets.append(cell_pos)
						spawned_boosters.append({
							"pos": cell_pos,
							"booster_type": new_type,
						})
						_pending_triggers.append({
							"pos": cell_pos,
							"booster_type": new_type,
							"target_color": -1,
						})
			fx_list.append({"kind": "multiball", "origin": combo_b, "targets": targets})
		elif both_multiballs:
			fx_list.append({"kind": "screen_clear", "center": combo_b})
			for r in range(rows):
				for c in range(cols):
					var cell := grid[r][c] as CellData
					if cell.is_active:
						_apply_effect_hit(
							Vector2i(c, r), activated_boosters, cleared_set, damaged_set
						)

	while not _pending_triggers.is_empty():
		var trigger: Dictionary = _pending_triggers.pop_front()
		var trigger_pos: Vector2i = trigger["pos"]
		var booster_type := str(trigger["booster_type"])
		var target_color := int(trigger["target_color"])

		if activated_boosters.has(trigger_pos):
			continue
		activated_boosters[trigger_pos] = true

		var trigger_cell := get_cell(trigger_pos)
		if (
			trigger_cell != null
			and trigger_cell.is_active
			and trigger_cell.entity_type == "booster"
		):
			trigger_cell.entity_type = "empty"
			trigger_cell.gem_color = -1
			trigger_cell.booster_type = "none"
			cleared_set[trigger_pos] = true
		score += SCORE_BOOSTER
		had_changes = true

		match booster_type:
			"rocket_h":
				fx_list.append({"kind": "rocket_h", "center": trigger_pos})
				for c in range(cols):
					_apply_effect_hit(
						Vector2i(c, trigger_pos.y), activated_boosters, cleared_set, damaged_set
					)
			"rocket_v":
				fx_list.append({"kind": "rocket_v", "center": trigger_pos})
				for r in range(rows):
					_apply_effect_hit(
						Vector2i(trigger_pos.x, r), activated_boosters, cleared_set, damaged_set
					)
			"bomb":
				fx_list.append({"kind": "blast", "center": trigger_pos, "radius": 1})
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var blast_pos := Vector2i(trigger_pos.x + dx, trigger_pos.y + dy)
						if in_bounds(blast_pos):
							_apply_effect_hit(
								blast_pos, activated_boosters, cleared_set, damaged_set
							)
			"multiball":
				if target_color < 0:
					target_color = _most_common_gem_color()
				var targets: Array[Vector2i] = []
				for r in range(rows):
					for c in range(cols):
						var cell := grid[r][c] as CellData
						if (
							cell.is_active
							and cell.entity_type == "gem"
							and cell.gem_color == target_color
						):
							targets.append(Vector2i(c, r))
				fx_list.append({
					"kind": "multiball",
					"origin": trigger_pos,
					"targets": targets,
				})
				for target in targets:
					_apply_effect_hit(
						target, activated_boosters, cleared_set, damaged_set
					)
			"frog":
				var trigger_excluded: Dictionary = {}
				trigger_excluded[trigger_pos] = true
				var trigger_frog_target := _pick_frog_target(trigger_excluded)
				if in_bounds(trigger_frog_target):
					fx_list.append({
						"kind": "frog",
						"origin": trigger_pos,
						"target": trigger_frog_target,
						"payload": "",
					})
					_apply_effect_hit(
						trigger_frog_target, activated_boosters, cleared_set, damaged_set
					)
			_:
				pass

	if had_effect_branch:
		_last_swap_cells.clear()

	if not had_effect_branch:
		var groups := find_match_groups()
		if not groups.is_empty():
			had_changes = true
			var cascade_mul := 1.0 + 0.25 * float(cascade_step)
			for group in groups:
				var group_cells: Array = group["cells"]
				var spawn_booster := str(group["spawn_booster"])
				var spawn_pos := Vector2i(-1, -1)
				if spawn_booster != "none":
					spawn_pos = _pick_spawn_pos(group)

				var neighbor_set: Dictionary = {}
				for p in group_cells:
					for neighbor_pos in _orthogonal_neighbors(p):
						neighbor_set[neighbor_pos] = true

				for p in group_cells:
					var cell := get_cell(p)
					if cell == null:
						continue
					if cell.overlay_hp > 0:
						# Совпадение снимает верхний слой и освобождает фишку.
						var old_overlay := cell.overlay_type
						cell.overlay_hp -= 1
						if cell.overlay_hp <= 0:
							cell.overlay_type = "none"
						_decrement_goal("overlay", old_overlay)
						score += SCORE_LAYER
						damaged_set[p] = true
						continue

					_clear_gem_at(p, cleared_set)
					score += int(round(float(SCORE_GEM) * cascade_mul))
					if cell.floor_hp > 0:
						var old_floor := cell.floor_type
						cell.floor_type = "none"
						cell.floor_hp = 0
						_decrement_goal("floor", old_floor)
						score += SCORE_LAYER

				if spawn_pos != Vector2i(-1, -1):
					var spawn_cell := get_cell(spawn_pos)
					if (
						spawn_cell != null
						and spawn_cell.is_active
						and spawn_cell.overlay_hp <= 0
						and spawn_cell.entity_type == "empty"
					):
						spawn_cell.entity_type = "booster"
						spawn_cell.booster_type = spawn_booster
						spawn_cell.gem_color = -1
						spawned_boosters.append({
							"pos": spawn_pos,
							"booster_type": spawn_booster,
						})

				for neighbor_pos in neighbor_set.keys():
					var neighbor_cell := get_cell(neighbor_pos)
					if (
						neighbor_cell != null
						and neighbor_cell.is_active
						and neighbor_cell.entity_type == "obstacle"
					):
						_damage_obstacle_at(neighbor_pos)

			_last_swap_cells.clear()
			cascade_step += 1

	var cleared_cells: Array[Vector2i] = []
	for pos in cleared_set.keys():
		cleared_cells.append(pos)
	var damaged_cells: Array[Vector2i] = []
	for pos in damaged_set.keys():
		damaged_cells.append(pos)

	return {
		"had_changes": had_changes,
		"cleared": cleared_cells,
		"damaged": damaged_cells,
		"spawned_boosters": spawned_boosters,
		"fx": fx_list,
		"score": score,
	}


func _apply_super_hit_at(pos: Vector2i, triggered_boosters: Dictionary) -> void:
	var cell := get_cell(pos)
	if cell == null or not cell.is_active:
		return

	if cell.overlay_hp > 0:
		var old_overlay := cell.overlay_type
		cell.overlay_hp -= 1
		if cell.overlay_hp <= 0:
			cell.overlay_type = "none"
		_decrement_goal("overlay", old_overlay)
		score += SCORE_LAYER
		return

	if cell.entity_type == "obstacle":
		_damage_obstacle_at(pos)
		return

	if cell.entity_type == "booster":
		if not triggered_boosters.has(pos):
			triggered_boosters[pos] = true
			var target_color := -1
			if cell.booster_type == "multiball":
				target_color = _most_common_gem_color()
			_pending_triggers.append({
				"pos": pos,
				"booster_type": cell.booster_type,
				"target_color": target_color,
			})
		return

	if cell.entity_type == "gem":
		_decrement_goal("gem", cell.gem_color)
		cell.entity_type = "empty"
		cell.gem_color = -1
		cell.booster_type = "none"
		score += SCORE_GEM
		if cell.floor_hp > 0:
			var old_floor := cell.floor_type
			cell.floor_type = "none"
			cell.floor_hp = 0
			_decrement_goal("floor", old_floor)
			score += SCORE_LAYER
		return

	if cell.entity_type == "empty" and cell.floor_hp > 0:
		var old_floor := cell.floor_type
		cell.floor_type = "none"
		cell.floor_hp = 0
		_decrement_goal("floor", old_floor)
		score += SCORE_LAYER


func _collect_super_cross_cells(center: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for r in range(rows):
		for c in range(cols):
			var pos := Vector2i(c, r)
			var cell := get_cell(pos)
			if cell == null or not cell.is_active:
				continue
			if abs(r - center.y) <= 1 or abs(c - center.x) <= 1:
				result.append(pos)
	return result


func _collect_super_bomb_cells(center: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var pos := Vector2i(center.x + dx, center.y + dy)
			var cell := get_cell(pos)
			if cell != null and cell.is_active:
				result.append(pos)
	return result


func _collect_super_swarm_cells(center: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var center_cell := get_cell(center)
	var target_color := -1
	if center_cell != null and center_cell.entity_type == "gem":
		target_color = center_cell.gem_color
	else:
		target_color = _most_common_gem_color()

	var extra_candidates: Array[Vector2i] = []
	for r in range(rows):
		for c in range(cols):
			var pos := Vector2i(c, r)
			var cell := get_cell(pos)
			if cell == null or not cell.is_active:
				continue
			if cell.entity_type == "gem" and target_color >= 0 and cell.gem_color == target_color:
				result.append(pos)
				continue
			var has_obstacle := cell.entity_type == "obstacle"
			var has_overlay := cell.overlay_hp > 0
			var has_floor := cell.floor_hp > 0
			if has_obstacle or has_overlay or has_floor:
				extra_candidates.append(pos)

	# Pick up to 3 random extra cells, excluding already selected.
	var picked_extra := 0
	while picked_extra < 3 and not extra_candidates.is_empty():
		var idx := _rng.randi_range(0, extra_candidates.size() - 1)
		var picked: Vector2i = extra_candidates[idx]
		extra_candidates.remove_at(idx)
		if not result.has(picked):
			result.append(picked)
			picked_extra += 1
	return result


func _begin_super_booster() -> void:
	super_booster_used = true
	cascade_step = 0
	weed_destroyed_this_turn = false
	_last_swap_cells.clear()


func apply_super_cross(pos: Vector2i) -> Dictionary:
	if state != State.IDLE or super_booster_used or not in_bounds(pos):
		return {"applied": false, "pos": pos, "cells": []}
	var affected := _collect_super_cross_cells(pos)
	if affected.is_empty():
		return {"applied": false, "pos": pos, "cells": []}
	_begin_super_booster()
	var triggered_boosters: Dictionary = {}
	for cell_pos in affected:
		_apply_super_hit_at(cell_pos, triggered_boosters)
	state = State.RESOLVING_EFFECTS
	return {"applied": true, "pos": pos, "cells": affected}


func apply_super_bomb(pos: Vector2i) -> Dictionary:
	if state != State.IDLE or super_booster_used or not in_bounds(pos):
		return {"applied": false, "pos": pos, "cells": []}
	var affected := _collect_super_bomb_cells(pos)
	if affected.is_empty():
		return {"applied": false, "pos": pos, "cells": []}
	_begin_super_booster()
	var triggered_boosters: Dictionary = {}
	for cell_pos in affected:
		_apply_super_hit_at(cell_pos, triggered_boosters)
	state = State.RESOLVING_EFFECTS
	return {"applied": true, "pos": pos, "cells": affected}


func apply_super_swarm(pos: Vector2i) -> Dictionary:
	if state != State.IDLE or super_booster_used or not in_bounds(pos):
		return {"applied": false, "pos": pos, "cells": []}
	var affected := _collect_super_swarm_cells(pos)
	if affected.is_empty():
		return {"applied": false, "pos": pos, "cells": []}
	_begin_super_booster()
	var triggered_boosters: Dictionary = {}
	for cell_pos in affected:
		_apply_super_hit_at(cell_pos, triggered_boosters)
	state = State.RESOLVING_EFFECTS
	return {"applied": true, "pos": pos, "cells": affected}


func apply_hammer(pos: Vector2i) -> Dictionary:
	if state != State.IDLE or not in_bounds(pos):
		return {"applied": false, "triggered_booster": false, "pos": pos}

	var cell := get_cell(pos)
	if cell == null or not cell.is_active:
		return {"applied": false, "triggered_booster": false, "pos": pos}
	if cell.entity_type == "empty" and cell.floor_hp <= 0 and cell.overlay_hp <= 0:
		return {"applied": false, "triggered_booster": false, "pos": pos}

	cascade_step = 0
	weed_destroyed_this_turn = false
	_last_swap_cells.clear()

	if cell.overlay_hp > 0:
		var old_overlay := cell.overlay_type
		cell.overlay_hp -= 1
		if cell.overlay_hp <= 0:
			cell.overlay_type = "none"
		_decrement_goal("overlay", old_overlay)
		score += SCORE_LAYER
		state = State.RESOLVING_EFFECTS
		return {"applied": true, "triggered_booster": false, "pos": pos}

	if cell.entity_type == "obstacle":
		_damage_obstacle_at(pos)
		state = State.RESOLVING_EFFECTS
		return {"applied": true, "triggered_booster": false, "pos": pos}

	if cell.entity_type == "booster":
		var target_color := -1
		if cell.booster_type == "multiball":
			target_color = _most_common_gem_color()
		_pending_triggers.append({
			"pos": pos,
			"booster_type": cell.booster_type,
			"target_color": target_color,
		})
		state = State.RESOLVING_EFFECTS
		return {"applied": true, "triggered_booster": true, "pos": pos}

	if cell.entity_type == "gem":
		_decrement_goal("gem", cell.gem_color)
		cell.entity_type = "empty"
		cell.gem_color = -1
		cell.booster_type = "none"
		score += SCORE_GEM
		if cell.floor_hp > 0:
			var old_floor := cell.floor_type
			cell.floor_type = "none"
			cell.floor_hp = 0
			_decrement_goal("floor", old_floor)
			score += SCORE_LAYER
		state = State.RESOLVING_EFFECTS
		return {"applied": true, "triggered_booster": false, "pos": pos}

	if cell.floor_hp > 0:
		var old_floor := cell.floor_type
		cell.floor_type = "none"
		cell.floor_hp = 0
		_decrement_goal("floor", old_floor)
		score += SCORE_LAYER

	state = State.RESOLVING_EFFECTS
	return {"applied": true, "triggered_booster": false, "pos": pos}


func apply_glove(a: Vector2i, b: Vector2i) -> Dictionary:
	if state != State.IDLE or not are_adjacent(a, b):
		return {"applied": false, "a": a, "b": b}

	var ca := get_cell(a)
	var cb := get_cell(b)
	if ca == null or cb == null or not ca.can_swap() or not cb.can_swap():
		return {"applied": false, "a": a, "b": b}

	var a_was_booster := ca.entity_type == "booster"
	var b_was_booster := cb.entity_type == "booster"

	cascade_step = 0
	weed_destroyed_this_turn = false
	_last_swap_cells = [b, a]
	_swap_entities(ca, cb)

	var type_a := ca.booster_type
	var type_b := cb.booster_type

	if a_was_booster and b_was_booster:
		_pending_combo = {"a": a, "b": b, "type_a": type_a, "type_b": type_b}
		state = State.RESOLVING_EFFECTS
	elif a_was_booster or b_was_booster:
		var booster_pos := a
		var gem_pos := b
		if get_cell(a).entity_type != "booster":
			booster_pos = b
			gem_pos = a
		var booster_type := get_cell(booster_pos).booster_type
		var target_color := -1
		if booster_type == "multiball":
			target_color = get_cell(gem_pos).gem_color
		_pending_triggers.append({
			"pos": booster_pos,
			"booster_type": booster_type,
			"target_color": target_color,
		})
		state = State.RESOLVING_EFFECTS
	else:
		state = State.MATCHING

	return {"applied": true, "a": a, "b": b}


func compute_stars() -> int:
	if not are_all_goals_complete():
		return 0
	var stars := 1
	if level != null:
		var total_moves: int = maxi(1, level.moves)
		var two_star_moves: int = maxi(5, ceili(float(total_moves) * 0.25))
		var three_star_moves: int = maxi(9, ceili(float(total_moves) * 0.45))
		if moves_left >= two_star_moves:
			stars = 2
		if moves_left >= three_star_moves:
			stars = 3
	if bought_extra_moves:
		stars = mini(stars, 2)
	return stars


func _spread_weed_if_needed() -> Vector2i:
	var has_weed := false
	var seen: Dictionary = {}
	var candidates: Array[Vector2i] = []

	for r in range(rows):
		for c in range(cols):
			var cell := grid[r][c] as CellData
			if (
				not cell.is_active
				or cell.entity_type != "obstacle"
				or cell.obstacle_type != "weed"
			):
				continue
			has_weed = true
			for neighbor_pos in _orthogonal_neighbors(Vector2i(c, r)):
				if seen.has(neighbor_pos):
					continue
				var neighbor_cell := get_cell(neighbor_pos)
				if neighbor_cell == null or not neighbor_cell.is_active:
					continue
				if neighbor_cell.entity_type != "gem":
					continue
				if neighbor_cell.overlay_hp > 0 or not neighbor_cell.is_movable:
					continue
				seen[neighbor_pos] = true
				candidates.append(neighbor_pos)

	if not has_weed or weed_destroyed_this_turn or candidates.is_empty():
		return Vector2i(-1, -1)

	var pick := candidates[_rng.randi_range(0, candidates.size() - 1)]
	var target := get_cell(pick)
	target.entity_type = "obstacle"
	target.gem_color = -1
	target.booster_type = "none"
	target.obstacle_type = "weed"
	target.obstacle_hp = 1
	target.is_movable = false
	_sync_weed_goal()
	return pick


func finalize_turn_tick() -> Dictionary:
	if are_all_goals_complete():
		var moves_bonus := moves_left * SCORE_REMAINING_MOVE
		score += moves_bonus
		var stars := compute_stars()
		state = State.WON
		return {
			"outcome": "won",
			"stars": stars,
			"score": score,
			"moves_bonus": moves_bonus,
			"weed_spread": Vector2i(-1, -1),
			"shuffled": false,
		}

	var weed_spread := _spread_weed_if_needed()

	if moves_left <= 0:
		state = State.LOST
		return {"outcome": "lost", "weed_spread": weed_spread, "shuffled": false}

	refresh_available_moves()
	var shuffled := false
	if available_moves.is_empty():
		shuffle_board()
		shuffled = true

	state = State.IDLE
	return {"outcome": "continue", "weed_spread": weed_spread, "shuffled": shuffled}


func grant_extra_moves(count: int = 5) -> bool:
	if bought_extra_moves:
		return false
	bought_extra_moves = true
	moves_left += maxi(1, count)
	state = State.IDLE
	refresh_available_moves()
	return true
