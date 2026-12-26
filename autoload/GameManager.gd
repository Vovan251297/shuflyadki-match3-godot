extends Node

const DEFAULT_SILVER: int = 100
const DEFAULT_DECOR_CURRENCY: int = 50
const MEADOW_GIFT_BIOME_ID: int = 1
const MEADOW_GIFT_ID: String = "sheep"
const MEADOW_GIFT_LEVEL_ID: int = 3
const BOSS_INTERVAL: int = 25
const DEFAULT_SILVER_PER_NEW_STAR: int = 10
const DEFAULT_DECOR_PER_NEW_STAR: int = 8
const BOSS_FIRST_CLEAR_SILVER: int = 100
const BOSS_FIRST_CLEAR_DECOR: int = 40

signal currencies_changed(silver: int, decor_currency: int)
signal booster_count_changed(booster_id: String, new_count: int)
signal biome_stars_changed(biome_id: int, total_stars: int)
signal biome_unlocked(biome_id: int)
signal meadow_updated(biome_id: int)
signal track_reward_claimed(biome_id: int, milestone_stars: int)

var silver: int = DEFAULT_SILVER
var decor_currency: int = DEFAULT_DECOR_CURRENCY
var boosters: Dictionary = { "hammer": 2, "glove": 2 }
var unlocked_biomes: Array[int] = [1]
var level_records: Dictionary = {}
var biome_stars: Dictionary = { 1: 0, 2: 0, 3: 0, 4: 0 }
var claimed_track_rewards: Dictionary = { 1: [], 2: [], 3: [], 4: [] }
var claimed_map_drawers: Dictionary = { 1: [], 2: [], 3: [], 4: [] }
var rare_trophies: Dictionary = { 1: [], 2: [], 3: [], 4: [] }
var meadow_gift_received: bool = false
var meadow_tutorial_completed: bool = false
var pending_meadow_gift: String = ""
var meadows: Dictionary = _default_meadows()
var selected_biome_id: int = 1
var selected_level_id: int = 1


func _ready() -> void:
	get_tree().quit_on_go_back = false
	load_game()


static func _default_meadows() -> Dictionary:
	return {
		"meadow_1_meadows": { "unlocked_buildings": [], "unlocked_animals": [] },
		"meadow_2_jungle": { "unlocked_buildings": [], "unlocked_animals": [] },
		"meadow_3_winter": { "unlocked_buildings": [], "unlocked_animals": [] },
		"meadow_4_desert": { "unlocked_buildings": [], "unlocked_animals": [] },
	}


func make_level_key(biome_id: int, level_id: int) -> String:
	return "%d_%d" % [biome_id, level_id]


func get_level_stars(biome_id: int, level_id: int) -> int:
	return int(level_records.get(make_level_key(biome_id, level_id), 0))


func get_biome_stars(biome_id: int) -> int:
	return int(biome_stars.get(biome_id, 0))


func is_biome_unlocked(biome_id: int) -> bool:
	return biome_id in unlocked_biomes


func unlock_biome(biome_id: int) -> void:
	if biome_id >= 1 and not (biome_id in unlocked_biomes):
		unlocked_biomes.append(biome_id)
		save_game()
		biome_unlocked.emit(biome_id)


func is_track_reward_claimed(biome_id: int, milestone_stars: int) -> bool:
	var claimed: Array = claimed_track_rewards.get(biome_id, [])
	for value in claimed:
		if int(value) == milestone_stars:
			return true
	return false


func claim_track_reward(biome_id: int, milestone_stars: int, silver_reward: int = 0, decor_reward: int = 0, booster_id: String = "", booster_count: int = 0, unlock_next_biome_id: int = 0) -> bool:
	if get_biome_stars(biome_id) < milestone_stars or is_track_reward_claimed(biome_id, milestone_stars):
		return false
	var claimed: Array = claimed_track_rewards.get(biome_id, [])
	claimed.append(milestone_stars)
	claimed_track_rewards[biome_id] = claimed
	var currencies_updated: bool = false
	if silver_reward > 0:
		silver += silver_reward
		currencies_updated = true
	if decor_reward > 0:
		decor_currency += decor_reward
		currencies_updated = true
	var booster_updated: bool = false
	if not booster_id.is_empty() and booster_count > 0:
		boosters[booster_id] = get_booster_count(booster_id) + booster_count
		booster_updated = true
	var unlocked_now: bool = false
	if unlock_next_biome_id >= 1 and not (unlock_next_biome_id in unlocked_biomes):
		unlocked_biomes.append(unlock_next_biome_id)
		unlocked_now = true
	save_game()
	track_reward_claimed.emit(biome_id, milestone_stars)
	if currencies_updated:
		currencies_changed.emit(silver, decor_currency)
	if booster_updated:
		booster_count_changed.emit(booster_id, get_booster_count(booster_id))
	if unlocked_now:
		biome_unlocked.emit(unlock_next_biome_id)
	return true


func recalculate_biome_stars(biome_id: int) -> int:
	var total: int = 0
	for k in level_records.keys():
		if str(k).begins_with("%d_" % biome_id):
			total += int(level_records[k])
	biome_stars[biome_id] = total
	return total


func record_level_victory(biome_id: int, level_id: int, raw_stars: int, bought_extra_moves: bool, silver_per_new_star: int = DEFAULT_SILVER_PER_NEW_STAR, decor_per_new_star: int = DEFAULT_DECOR_PER_NEW_STAR) -> Dictionary:
	var max_allowed: int = 2 if bought_extra_moves else 3
	var earned_stars: int = clampi(raw_stars, 1, max_allowed)
	var prev_stars: int = get_level_stars(biome_id, level_id)
	var new_stars: int = maxi(0, earned_stars - prev_stars)
	var silver_gained: int = 0
	var decor_gained: int = 0
	var boss_first_clear: bool = (level_id > 0 and level_id % BOSS_INTERVAL == 0 and prev_stars == 0 and earned_stars > 0)
	var boss_silver_bonus: int = 0
	var boss_decor_bonus: int = 0
	var boss_booster_id: String = ""
	if new_stars > 0:
		level_records[make_level_key(biome_id, level_id)] = earned_stars
		recalculate_biome_stars(biome_id)
		silver_gained = new_stars * maxi(0, silver_per_new_star)
		decor_gained = new_stars * maxi(0, decor_per_new_star)
		silver += silver_gained
		decor_currency += decor_gained
	if boss_first_clear:
		boss_silver_bonus = BOSS_FIRST_CLEAR_SILVER
		boss_decor_bonus = BOSS_FIRST_CLEAR_DECOR
		silver += boss_silver_bonus
		silver_gained += boss_silver_bonus
		decor_currency += boss_decor_bonus
		decor_gained += boss_decor_bonus
		var chapter: int = int(level_id / BOSS_INTERVAL)
		boss_booster_id = "hammer" if chapter % 2 == 1 else "glove"
		boosters[boss_booster_id] = get_booster_count(boss_booster_id) + 1
	var gift_triggered: bool = false
	if biome_id == MEADOW_GIFT_BIOME_ID and level_id >= MEADOW_GIFT_LEVEL_ID and not meadow_gift_received:
		_grant_starter_gift()
		gift_triggered = true
	save_game()
	if new_stars > 0:
		biome_stars_changed.emit(biome_id, get_biome_stars(biome_id))
		currencies_changed.emit(silver, decor_currency)
	if boss_first_clear and not boss_booster_id.is_empty():
		booster_count_changed.emit(boss_booster_id, get_booster_count(boss_booster_id))
	return {
		"earned_stars": earned_stars,
		"prev_stars": prev_stars,
		"new_stars": new_stars,
		"silver_gained": silver_gained,
		"decor_gained": decor_gained,
		"gift_triggered": gift_triggered,
		"boss_first_clear": boss_first_clear,
		"boss_silver_bonus": boss_silver_bonus,
		"boss_decor_bonus": boss_decor_bonus,
		"boss_booster_id": boss_booster_id,
	}


func _meadow_key_for_biome(biome_id: int) -> String:
	match biome_id:
		1:
			return "meadow_1_meadows"
		2:
			return "meadow_2_jungle"
		3:
			return "meadow_3_winter"
		4:
			return "meadow_4_desert"
	return ""


func _get_meadow_animals(meadow_key: String) -> Array:
	if meadow_key.is_empty() or not meadows.has(meadow_key):
		return []
	var meadow_value: Variant = meadows[meadow_key]
	if not (meadow_value is Dictionary):
		return []
	var meadow: Dictionary = meadow_value
	var animals_value: Variant = meadow.get("unlocked_animals", [])
	if animals_value is Array:
		return animals_value
	return []


func _meadow_animal_index(meadow_key: String, animal_id: String) -> int:
	var animals: Array = _get_meadow_animals(meadow_key)
	for i in range(animals.size()):
		var item: Variant = animals[i]
		if item is Dictionary and str(item.get("id", "")) == animal_id:
			return i
	return -1


func _meadow_has_animal(meadow_key: String, animal_id: String) -> bool:
	return _meadow_animal_index(meadow_key, animal_id) >= 0


func _ensure_meadow_gift_animal_minimum() -> bool:
	var meadow_key: String = _meadow_key_for_biome(MEADOW_GIFT_BIOME_ID)
	if meadow_key.is_empty():
		return false
	if not meadows.has(meadow_key) or not (meadows[meadow_key] is Dictionary):
		meadows[meadow_key] = { "unlocked_buildings": [], "unlocked_animals": [] }
	var meadow: Dictionary = meadows[meadow_key]
	var animals: Array = []
	var animals_value: Variant = meadow.get("unlocked_animals", [])
	if animals_value is Array:
		animals = animals_value
	if _meadow_animal_index(meadow_key, MEADOW_GIFT_ID) >= 0:
		meadow["unlocked_animals"] = animals
		meadows[meadow_key] = meadow
		return false
	animals.append({ "id": MEADOW_GIFT_ID, "count": 1 })
	meadow["unlocked_animals"] = animals
	meadows[meadow_key] = meadow
	return true


func _add_meadow_gift_animal() -> bool:
	var meadow_key: String = _meadow_key_for_biome(MEADOW_GIFT_BIOME_ID)
	if meadow_key.is_empty():
		return false
	if not meadows.has(meadow_key) or not (meadows[meadow_key] is Dictionary):
		meadows[meadow_key] = { "unlocked_buildings": [], "unlocked_animals": [] }
	var meadow: Dictionary = meadows[meadow_key]
	var animals: Array = []
	var animals_value: Variant = meadow.get("unlocked_animals", [])
	if animals_value is Array:
		animals = animals_value
	var index: int = _meadow_animal_index(meadow_key, MEADOW_GIFT_ID)
	if index >= 0:
		var item_value: Variant = animals[index]
		var item: Dictionary = {}
		if item_value is Dictionary:
			item = (item_value as Dictionary).duplicate(true)
		item["id"] = MEADOW_GIFT_ID
		item["count"] = maxi(1, int(item.get("count", 1))) + 1
		animals[index] = item
		meadow["unlocked_animals"] = animals
		meadows[meadow_key] = meadow
		return true
	animals.append({ "id": MEADOW_GIFT_ID, "count": 1 })
	meadow["unlocked_animals"] = animals
	meadows[meadow_key] = meadow
	return true


func _grant_starter_gift() -> void:
	if meadow_gift_received:
		return
	var meadow_key: String = _meadow_key_for_biome(MEADOW_GIFT_BIOME_ID)
	if meadow_key.is_empty():
		return
	_add_meadow_gift_animal()
	meadow_gift_received = true
	pending_meadow_gift = MEADOW_GIFT_ID
	meadow_tutorial_completed = false


func get_pending_meadow_gift() -> String:
	return pending_meadow_gift


func confirm_meadow_gift_placement() -> bool:
	if pending_meadow_gift != MEADOW_GIFT_ID:
		return false
	if not meadow_gift_received:
		return false
	var meadow_key: String = _meadow_key_for_biome(MEADOW_GIFT_BIOME_ID)
	if not _meadow_has_animal(meadow_key, MEADOW_GIFT_ID):
		return false
	pending_meadow_gift = ""
	meadow_tutorial_completed = true
	save_game()
	meadow_updated.emit(MEADOW_GIFT_BIOME_ID)
	return true


func _has_meadow_gift_unlock_progress() -> bool:
	for key in level_records.keys():
		var level_key: String = str(key)
		if not level_key.begins_with("%d_" % MEADOW_GIFT_BIOME_ID):
			continue
		var parts: PackedStringArray = level_key.split("_")
		if parts.size() != 2:
			continue
		var level_id: int = int(parts[1])
		if level_id >= MEADOW_GIFT_LEVEL_ID and int(level_records[key]) > 0:
			return true
	return false


func _normalize_meadow_gift_state() -> void:
	var meadow_key: String = _meadow_key_for_biome(MEADOW_GIFT_BIOME_ID)
	var has_gift_animal: bool = _meadow_has_animal(meadow_key, MEADOW_GIFT_ID)
	var changed: bool = false

	if meadow_tutorial_completed:
		if not pending_meadow_gift.is_empty():
			pending_meadow_gift = ""
			changed = true
		if meadow_gift_received and not has_gift_animal:
			if _ensure_meadow_gift_animal_minimum():
				has_gift_animal = true
				changed = true
		if changed:
			save_game()
		return

	if meadow_gift_received:
		if not has_gift_animal:
			if _ensure_meadow_gift_animal_minimum():
				has_gift_animal = true
				changed = true
		if pending_meadow_gift != MEADOW_GIFT_ID:
			pending_meadow_gift = MEADOW_GIFT_ID
			changed = true
		if changed:
			save_game()
		return

	if _has_meadow_gift_unlock_progress():
		_grant_starter_gift()
		save_game()


func get_booster_count(booster_id: String) -> int:
	return maxi(0, int(boosters.get(booster_id, 0)))


func add_booster(booster_id: String, count: int = 1) -> void:
	if count <= 0:
		return
	boosters[booster_id] = get_booster_count(booster_id) + count
	save_game()
	booster_count_changed.emit(booster_id, get_booster_count(booster_id))


func consume_booster(booster_id: String) -> bool:
	if get_booster_count(booster_id) < 1:
		return false
	boosters[booster_id] = get_booster_count(booster_id) - 1
	save_game()
	booster_count_changed.emit(booster_id, get_booster_count(booster_id))
	return true


func add_currencies(silver_delta: int = 0, decor_delta: int = 0) -> void:
	var changed: bool = false
	if silver_delta > 0:
		silver += silver_delta
		changed = true
	if decor_delta > 0:
		decor_currency += decor_delta
		changed = true
	if not changed:
		return
	save_game()
	currencies_changed.emit(silver, decor_currency)


func spend_silver(amount: int) -> bool:
	if amount < 0 or silver < amount:
		return false
	silver -= amount
	save_game()
	currencies_changed.emit(silver, decor_currency)
	return true


func spend_decor_currency(amount: int) -> bool:
	if amount < 0 or decor_currency < amount:
		return false
	decor_currency -= amount
	save_game()
	currencies_changed.emit(silver, decor_currency)
	return true


func grant_smart_drop_trophy(biome_id: int, candidate_pool: Array[String]) -> String:
	var owned: Array = rare_trophies.get(biome_id, [])
	var available: Array[String] = []
	for item_id in candidate_pool:
		if not owned.has(item_id):
			available.append(item_id)
	if available.is_empty():
		return ""
	var chosen: String = available.pick_random()
	owned.append(chosen)
	rare_trophies[biome_id] = owned
	save_game()
	return chosen


func to_dict() -> Dictionary:
	return {
		"silver": silver,
		"decor_currency": decor_currency,
		"boosters": boosters.duplicate(true),
		"unlocked_biomes": unlocked_biomes.duplicate(),
		"level_records": level_records.duplicate(true),
		"biome_stars": biome_stars.duplicate(true),
		"claimed_track_rewards": claimed_track_rewards.duplicate(true),
		"claimed_map_drawers": claimed_map_drawers.duplicate(true),
		"rare_trophies": rare_trophies.duplicate(true),
		"meadow_gift_received": meadow_gift_received,
		"meadow_tutorial_completed": meadow_tutorial_completed,
		"pending_meadow_gift": pending_meadow_gift,
		"meadows": meadows.duplicate(true),
	}


func save_game() -> bool:
	return SaveStore.save_section("game", to_dict())


func load_game() -> void:
	var raw: Dictionary = SaveStore.get_section("game")
	if raw.is_empty():
		save_game()
		return

	if raw.has("silver"):
		silver = int(raw["silver"])
	if raw.has("decor_currency"):
		decor_currency = int(raw["decor_currency"])

	if raw.has("boosters") and raw["boosters"] is Dictionary:
		var raw_boosters: Dictionary = raw["boosters"]
		boosters = {}
		for k in raw_boosters.keys():
			boosters[str(k)] = maxi(0, int(raw_boosters[k]))

	if raw.has("unlocked_biomes") and raw["unlocked_biomes"] is Array:
		unlocked_biomes.clear()
		for b in raw["unlocked_biomes"]:
			var biome_id: int = int(b)
			if biome_id >= 1 and not (biome_id in unlocked_biomes):
				unlocked_biomes.append(biome_id)
	if not (1 in unlocked_biomes):
		unlocked_biomes.append(1)

	if raw.has("level_records") and raw["level_records"] is Dictionary:
		level_records = {}
		var raw_records: Dictionary = raw["level_records"]
		for k in raw_records.keys():
			level_records[str(k)] = clampi(int(raw_records[k]), 0, 3)

	biome_stars = { 1: 0, 2: 0, 3: 0, 4: 0 }
	for b in [1, 2, 3, 4]:
		recalculate_biome_stars(b)

	if raw.has("claimed_track_rewards") and raw["claimed_track_rewards"] is Dictionary:
		var raw_track: Dictionary = raw["claimed_track_rewards"]
		claimed_track_rewards = { 1: [], 2: [], 3: [], 4: [] }
		for k in raw_track.keys():
			var biome_id: int = int(k)
			if biome_id >= 1 and biome_id <= 4 and raw_track[k] is Array:
				var arr: Array = []
				for item in raw_track[k]:
					arr.append(int(item))
				claimed_track_rewards[biome_id] = arr

	if raw.has("claimed_map_drawers") and raw["claimed_map_drawers"] is Dictionary:
		var raw_drawers: Dictionary = raw["claimed_map_drawers"]
		claimed_map_drawers = { 1: [], 2: [], 3: [], 4: [] }
		for k in raw_drawers.keys():
			var biome_id: int = int(k)
			if biome_id >= 1 and biome_id <= 4 and raw_drawers[k] is Array:
				var arr: Array = []
				for item in raw_drawers[k]:
					arr.append(int(item))
				claimed_map_drawers[biome_id] = arr

	if raw.has("rare_trophies") and raw["rare_trophies"] is Dictionary:
		var raw_trophies: Dictionary = raw["rare_trophies"]
		rare_trophies = { 1: [], 2: [], 3: [], 4: [] }
		for k in raw_trophies.keys():
			var biome_id: int = int(k)
			if biome_id >= 1 and biome_id <= 4 and raw_trophies[k] is Array:
				var arr: Array = []
				for item in raw_trophies[k]:
					arr.append(str(item))
				rare_trophies[biome_id] = arr

	if raw.has("meadow_gift_received"):
		meadow_gift_received = bool(raw["meadow_gift_received"])
	if raw.has("meadow_tutorial_completed"):
		meadow_tutorial_completed = bool(raw["meadow_tutorial_completed"])
	if raw.has("pending_meadow_gift"):
		pending_meadow_gift = str(raw["pending_meadow_gift"])

	if raw.has("meadows") and raw["meadows"] is Dictionary:
		var raw_meadows: Dictionary = raw["meadows"]
		var defaults: Dictionary = _default_meadows()
		meadows = defaults
		for key in defaults.keys():
			if raw_meadows.has(key) and raw_meadows[key] is Dictionary:
				var raw_meadow: Dictionary = raw_meadows[key]
				var buildings: Array = []
				var animals: Array = []
				if raw_meadow.has("unlocked_buildings") and raw_meadow["unlocked_buildings"] is Array:
					for item in raw_meadow["unlocked_buildings"]:
						if item is Dictionary:
							var building_id: String = str(item.get("id", ""))
							if not building_id.is_empty():
								buildings.append({
									"id": building_id,
									"selected_style": int(item.get("selected_style", 0)),
								})
						elif item is String:
							buildings.append({ "id": str(item), "selected_style": 0 })
				if raw_meadow.has("unlocked_animals") and raw_meadow["unlocked_animals"] is Array:
					for item in raw_meadow["unlocked_animals"]:
						if item is Dictionary:
							var animal_id: String = str(item.get("id", ""))
							if not animal_id.is_empty():
								animals.append({
									"id": animal_id,
									"count": maxi(1, int(item.get("count", 1))),
								})
						elif item is String:
							animals.append({ "id": str(item), "count": 1 })
				meadows[key] = {
					"unlocked_buildings": buildings,
					"unlocked_animals": animals,
				}
	_normalize_meadow_gift_state()
