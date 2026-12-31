extends Control

const BIOME_SELECT_PATH := "res://scenes/world_map/BiomeSelect.tscn"
const MEADOW_PATH := "res://scenes/meadow/MeadowScene.tscn"
const GAMEPLAY_PATH := "res://scenes/gameplay/GameplayScene.tscn"
const DRAWER_OPEN_POPUP_SCRIPT := preload("res://scenes/common/DrawerOpenPopup.gd")
const DRAWER_TIER_ICON_PATHS := {
	"common": "res://assets/ui/drawers/drawer_common.webp",
	"star": "res://assets/ui/drawers/drawer_star.webp",
	"boss": "res://assets/ui/drawers/drawer_boss.webp",
}

const DEFAULT_LEVEL_COUNT := 200
const LEVELS_PER_PAGE := 25
const BOSS_INTERVAL := 25
const VISIBLE_TABS := 4
const BIOME_NAMES := {
	1: "Луга",
	2: "Джунгли",
	3: "Зима",
	4: "Пустыня",
}

const TRACK_MILESTONES := [
	{ "stars": 10, "title": "Стартовый запас", "reward_text": "+60 серебра", "silver": 60, "decor": 0, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 25, "title": "Шуфлядка мастера", "reward_text": "+1 Молоток, +30 декора", "silver": 0, "decor": 30, "booster_id": "hammer", "booster_count": 1, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 30, "title": "Гость лужайки", "reward_text": "Новое существо для лужайки, +60 серебра", "silver": 60, "decor": 0, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "umerchik" },
	{ "stars": 50, "title": "Большая шкатулка", "reward_text": "Редкий сюрприз для лужайки, +1 Перчатка, +50 декора", "silver": 0, "decor": 50, "booster_id": "glove", "booster_count": 1, "unlock_biome": 0, "is_super": true, "rare_slot_pool": "cafe", "unlock_creature": "" },
	{ "stars": 70, "title": "Луговая шкатулка", "reward_text": "+100 серебра, +40 декора", "silver": 100, "decor": 40, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 90, "title": "Гость лужайки", "reward_text": "Новое существо для лужайки, +1 Молоток", "silver": 0, "decor": 0, "booster_id": "hammer", "booster_count": 1, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "nebus" },
	{ "stars": 100, "title": "Супер-Шуфлядка I", "reward_text": "+1 Супер-крест, +120 серебра, +60 декора", "silver": 120, "decor": 60, "booster_id": "super_cross", "booster_count": 1, "unlock_biome": 0, "is_super": true, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 125, "title": "Садовый запас", "reward_text": "+1 Перчатка, +50 декора", "silver": 0, "decor": 50, "booster_id": "glove", "booster_count": 1, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 150, "title": "Звёздная шуфлядка", "reward_text": "+120 серебра, +60 декора", "silver": 120, "decor": 60, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 160, "title": "Гость лужайки", "reward_text": "Новое существо для лужайки, +1 Молоток", "silver": 0, "decor": 0, "booster_id": "hammer", "booster_count": 1, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "sherstehod" },
	{ "stars": 180, "title": "Луговой тайник", "reward_text": "+120 серебра, +60 декора", "silver": 120, "decor": 60, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 200, "title": "Супер-Шуфлядка II", "reward_text": "+1 Мега-бомба, +150 серебра, +80 декора", "silver": 150, "decor": 80, "booster_id": "super_bomb_5x5", "booster_count": 1, "unlock_biome": 0, "is_super": true, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 225, "title": "Ящик фермера", "reward_text": "+1 Перчатка, +60 декора", "silver": 0, "decor": 60, "booster_id": "glove", "booster_count": 1, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 240, "title": "Гость лужайки", "reward_text": "Новое существо для лужайки, +120 серебра", "silver": 120, "decor": 0, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "pyltsehvost" },
	{ "stars": 250, "title": "Путь в Джунгли", "reward_text": "Открывает Биом 2: Джунгли!, +150 серебра, +70 декора", "silver": 150, "decor": 70, "booster_id": "", "booster_count": 0, "unlock_biome": 2, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 275, "title": "Набор садовода", "reward_text": "+1 Молоток, +60 декора", "silver": 0, "decor": 60, "booster_id": "hammer", "booster_count": 1, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 300, "title": "Супер-Шуфлядка III", "reward_text": "+1 Пчелиный рой, +150 серебра, +90 декора", "silver": 150, "decor": 90, "booster_id": "super_swarm", "booster_count": 1, "unlock_biome": 0, "is_super": true, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 330, "title": "Гость лужайки", "reward_text": "Новое существо для лужайки, +120 серебра, +50 декора", "silver": 120, "decor": 50, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "sonechka" },
	{ "stars": 365, "title": "Шуфлядка урожая", "reward_text": "+1 Молоток, +70 декора", "silver": 0, "decor": 70, "booster_id": "hammer", "booster_count": 1, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 400, "title": "Супер-Шуфлядка IV", "reward_text": "+1 Супер-крест, +180 серебра, +100 декора", "silver": 180, "decor": 100, "booster_id": "super_cross", "booster_count": 1, "unlock_biome": 0, "is_super": true, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 450, "title": "Гость лужайки", "reward_text": "Новое существо для лужайки, +200 серебра, +80 декора", "silver": 200, "decor": 80, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "fufachka" },
	{ "stars": 500, "title": "Супер-Шуфлядка V", "reward_text": "+1 Мега-бомба, +200 серебра, +100 декора", "silver": 200, "decor": 100, "booster_id": "super_bomb_5x5", "booster_count": 1, "unlock_biome": 0, "is_super": true, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 550, "title": "Гость лужайки", "reward_text": "Новое существо для лужайки, +200 серебра, +90 декора", "silver": 200, "decor": 90, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "shuflyak" },
	{ "stars": 600, "title": "Главный трофей Лугов", "reward_text": "Мастер Лугов (600/600★), +300 серебра, +160 декора", "silver": 300, "decor": 160, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": true, "rare_slot_pool": "", "unlock_creature": "" },
]

const TRACK_MILESTONES_JUNGLE := [
	{ "stars": 10, "title": "Тропический старт", "reward_text": "Новое существо для лужайки, +60 серебра", "silver": 60, "decor": 0, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "kuvshinchik" },
	{ "stars": 25, "title": "Шуфлядка мастера джунглей", "reward_text": "+1 Молоток, +30 декора", "silver": 0, "decor": 30, "booster_id": "hammer", "booster_count": 1, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 30, "title": "Гость джунглей", "reward_text": "Новое существо для лужайки, +60 сереbra", "silver": 60, "decor": 0, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "chop_chop" },
	{ "stars": 50, "title": "Лиановая шкатулка", "reward_text": "Редкий сюрприз для лужайки, +1 Перчатка, +50 декора", "silver": 0, "decor": 50, "booster_id": "glove", "booster_count": 1, "unlock_biome": 0, "is_super": true, "rare_slot_pool": "jungle_feast", "unlock_creature": "" },
	{ "stars": 70, "title": "Шкатулка джунглей", "reward_text": "+100 серебра, +40 декора", "silver": 100, "decor": 40, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 90, "title": "Гость джунглей", "reward_text": "Новое существо для лужайки, +1 Молоток", "silver": 0, "decor": 0, "booster_id": "hammer", "booster_count": 1, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "kaplun" },
	{ "stars": 100, "title": "Супер-Шуфлядка джунглей I", "reward_text": "+1 Супер-крест, +120 серебра, +60 декора", "silver": 120, "decor": 60, "booster_id": "super_cross", "booster_count": 1, "unlock_biome": 0, "is_super": true, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 125, "title": "Запас джунглей", "reward_text": "+1 Перчатка, +50 декора", "silver": 0, "decor": 50, "booster_id": "glove", "booster_count": 1, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 150, "title": "Звёздная шуфлядка джунглей", "reward_text": "+120 серебра, +60 декора", "silver": 120, "decor": 60, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 160, "title": "Гость джунглей", "reward_text": "Новое существо для лужайки, +1 Молоток", "silver": 0, "decor": 0, "booster_id": "hammer", "booster_count": 1, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "pleten" },
	{ "stars": 180, "title": "Тайник джунглей", "reward_text": "+120 серебра, +60 декора", "silver": 120, "decor": 60, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 200, "title": "Супер-Шуфлядка джунглей II", "reward_text": "+1 Мега-бомба, +150 серебра, +80 декора", "silver": 150, "decor": 80, "booster_id": "super_bomb_5x5", "booster_count": 1, "unlock_biome": 0, "is_super": true, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 225, "title": "Ящик джунглей", "reward_text": "+1 Перчатка, +60 декора", "silver": 0, "decor": 60, "booster_id": "glove", "booster_count": 1, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 240, "title": "Гость джунглей", "reward_text": "Новое существо для лужайки, +120 серебра", "silver": 120, "decor": 0, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "bormotun" },
	{ "stars": 250, "title": "Путь в Зиму", "reward_text": "Открывает Биом 3: Зима!, +150 серебра, +70 декора", "silver": 150, "decor": 70, "booster_id": "", "booster_count": 0, "unlock_biome": 3, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 275, "title": "Тропический набор", "reward_text": "+1 Молоток, +60 декора", "silver": 0, "decor": 60, "booster_id": "hammer", "booster_count": 1, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 300, "title": "Супер-Шуфлядка джунглей III", "reward_text": "+1 Пчелиный рой, +150 серебра, +90 декора", "silver": 150, "decor": 90, "booster_id": "super_swarm", "booster_count": 1, "unlock_biome": 0, "is_super": true, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 330, "title": "Гость джунглей", "reward_text": "Новое существо для лужайки, +120 серебра, +50 декора", "silver": 120, "decor": 50, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "shishko_klyuv" },
	{ "stars": 365, "title": "Шуфлядка урожая джунглей", "reward_text": "+1 Молоток, +70 декора", "silver": 0, "decor": 70, "booster_id": "hammer", "booster_count": 1, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 400, "title": "Супер-Шуфлядка джунглей IV", "reward_text": "+1 Супер-крест, +180 серебра, +100 декора", "silver": 180, "decor": 100, "booster_id": "super_cross", "booster_count": 1, "unlock_biome": 0, "is_super": true, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 450, "title": "Гость джунглей", "reward_text": "Новое существо для лужайки, +200 серебра, +80 декора", "silver": 200, "decor": 80, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "barabanych" },
	{ "stars": 500, "title": "Супер-Шуфлядка джунглей V", "reward_text": "+1 Мега-бомба, +200 серебра, +100 декора", "silver": 200, "decor": 100, "booster_id": "super_bomb_5x5", "booster_count": 1, "unlock_biome": 0, "is_super": true, "rare_slot_pool": "", "unlock_creature": "" },
	{ "stars": 550, "title": "Гость джунглей", "reward_text": "Новое существо для лужайки, +200 серебра, +90 декора", "silver": 200, "decor": 90, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": false, "rare_slot_pool": "", "unlock_creature": "tumannik" },
	{ "stars": 600, "title": "Главный трофей Джунглей", "reward_text": "Мастер Джунглей (600/600★), +300 серебра, +160 декора", "silver": 300, "decor": 160, "booster_id": "", "booster_count": 0, "unlock_biome": 0, "is_super": true, "rare_slot_pool": "", "unlock_creature": "" },
]

const RARE_BUILDING_NAMES := {
	"cafe:0": "Столовая: Самовар и ягоды",
	"cafe:1": "Столовая: Тележка-пекарня",
	"cafe:2": "Столовая: Грибной стол",
	"wonder_plaza:0": "Площадь чудес: Автомат шариков",
	"wonder_plaza:1": "Площадь чудес: Сказочная карусель",
	"wonder_plaza:2": "Площадь чудес: Музыкальная шкатулка",
	"bathhouse:0": "Купель: Деревянная купель",
	"bathhouse:1": "Купель: Каменный источник",
	"bathhouse:2": "Купель: Ракушечная купель",
	"jungle_feast:0": "Трапезная: Бамбуковая беседка",
	"jungle_feast:1": "Трапезная: Каменный пир",
	"jungle_feast:2": "Трапезная: Дерево изобилия",
	"jungle_fun:0": "Площадь забав: Автомат майя",
	"jungle_fun:1": "Площадь забав: Сцена барабанов",
	"jungle_fun:2": "Площадь забав: Карусель джунглей",
	"jungle_bath:0": "Купель: Деревянная купель",
	"jungle_bath:1": "Купель: Источник ягуара",
	"jungle_bath:2": "Купель: Лесной водопад",
}

const CREATURE_NAMES := {
	"pushelepen": "Пушелепень",
	"umerchik": "Умерчик",
	"nebus": "Небус",
	"sherstehod": "Шерстеход",
	"pyltsehvost": "Пыльцехвост",
	"sonechka": "Сапун",
	"fufachka": "Фуфачка",
	"shuflyak": "Шуфляк",
	"kuvshinchik": "Кувшинчик",
	"chop_chop": "Чоп-Чоп",
	"kaplun": "Каплун",
	"pleten": "Плетень",
	"bormotun": "Бормотун",
	"shishko_klyuv": "Шишко-Клюв",
	"barabanych": "Барабаныч",
	"tumannik": "Туманник",
}

const BG_PATHS := {
	1: "res://assets/ui/backgrounds/card_biome_1_meadows.webp",
	2: "res://assets/ui/backgrounds/card_biome_2_jungle.webp",
	3: "res://assets/ui/backgrounds/card_biome_3_winter.webp",
	4: "res://assets/ui/backgrounds/card_biome_4_desert.webp",
}

const TABS := ["1–25", "26–50", "51–75", "76–100", "101–125", "126–150", "151–175", "176–200"]

var _biome_id: int = 1
var _level_count: int = DEFAULT_LEVEL_COUNT
var _current_level_id: int = 1
var _current_page: int = 0
var _tab_window_start: int = 0
var _time: float = 0.0

var _stars_button: Button
var _stars_label: Label
var _stars_badge: PanelContainer = null
var _stars_badge_label: Label = null
var _stars_badge_tween: Tween = null
var _current_button: Button = null
var _tab_buttons: Array[Button] = []
var _drawer_grid: GridContainer

var _track_overlay: Control
var _track_scroll: ScrollContainer
var _track_list: VBoxContainer
var _track_progress_fill: Control
var _track_progress_label: Label
var _shop_overlay: Control
var _shop_silver_label: Label
var _shop_rows: Array = []


func _ready() -> void:
	_biome_id = _resolve_selected_biome_id()
	AudioManager.play_menu_music(_biome_id)
	_level_count = _get_biome_level_count(_biome_id)
	_current_level_id = _resolve_current_level()
	_current_page = clampi((_current_level_id - 1) / LEVELS_PER_PAGE, 0, TABS.size() - 1)
	_tab_window_start = clampi(_current_page - (VISIBLE_TABS - 1), 0, maxi(0, TABS.size() - VISIBLE_TABS))
	_build_background()
	if _biome_id != 1 and _biome_id != 2:
		_build_unavailable_state()
		return
	_build_ui()
	_build_track_modal()
	_build_shop_modal()
	GameManager.currencies_changed.connect(_on_currencies_changed)
	GameManager.booster_count_changed.connect(_on_booster_count_changed)
	GameManager.biome_stars_changed.connect(_on_biome_stars_changed)
	GameManager.biome_unlocked.connect(_on_biome_unlocked)
	_refresh_hud()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _track_overlay != null and _track_overlay.visible:
			_close_track_modal()
		elif _shop_overlay != null and _shop_overlay.visible:
			_close_shop_modal()
		else:
			_on_back_to_biomes()


func _resolve_selected_biome_id() -> int:
	var biome_id: int = 1
	if "selected_biome_id" in GameManager:
		biome_id = int(GameManager.selected_biome_id)
	if biome_id < 1:
		biome_id = 1
	return biome_id


func _get_biome_name(biome_id: int) -> String:
	return str(BIOME_NAMES.get(biome_id, "Биом %d" % biome_id))


func _get_track_milestones() -> Array:
	return TRACK_MILESTONES_JUNGLE if _biome_id == 2 else TRACK_MILESTONES


func _ls_tex_path(filename: String) -> String:
	if _biome_id == 2:
		return "res://assets/level_select/jungle/" + filename
	return "res://assets/level_select/" + filename


func _apply_tex_button(btn: Button, tex_path: String) -> void:
	btn.add_theme_stylebox_override("normal", _make_texture_style(tex_path))
	btn.add_theme_stylebox_override("hover", _make_texture_style(tex_path, Color(1.06, 1.05, 1.02, 1.0)))
	btn.add_theme_stylebox_override("pressed", _make_texture_style(tex_path, Color(0.90, 0.87, 0.82, 1.0)))
	btn.add_theme_stylebox_override("disabled", _make_texture_style(tex_path, Color(0.75, 0.75, 0.75, 0.85)))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _get_biome_level_count(biome_id: int) -> int:
	if biome_id == 1:
		return DEFAULT_LEVEL_COUNT
	var count: int = 0
	for level_id in range(1, DEFAULT_LEVEL_COUNT + 1):
		var path := "res://data/levels/biome_%d/level_%03d.json" % [biome_id, level_id]
		if ResourceLoader.exists(path):
			count += 1
		else:
			break
	return count


func _resolve_current_level() -> int:
	var current_level := 1
	for level_id in range(1, _level_count + 1):
		var stars := GameManager.get_level_stars(_biome_id, level_id)
		var unlocked := (level_id == 1) or (GameManager.get_level_stars(_biome_id, level_id - 1) > 0)
		if unlocked:
			current_level = level_id
			if stars == 0:
				break
	return current_level


func _build_background() -> void:
	var bg := TextureRect.new()
	bg.name = "Background"
	bg.texture = UiTheme.load_tex(str(BG_PATHS.get(_biome_id, BG_PATHS[1])))
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)


func _build_unavailable_state() -> void:
	var layer := Control.new()
	layer.name = "UnavailableLayer"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(layer)

	var center := CenterContainer.new()
	center.name = "UnavailableCenter"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "UnavailablePanel"
	panel.custom_minimum_size = Vector2(860.0, 0.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UiTheme.make_framed_parchment_panel())
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	panel.add_child(vbox)

	var biome_name := _get_biome_name(_biome_id)
	var title := Label.new()
	title.text = biome_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.style_label(title, 52, UiTheme.COL_TEXT_DARK)
	vbox.add_child(title)

	var message := Label.new()
	message.text = "Уровни для биома «%s» готовятся.\nСкоро здесь появится новая карта." % biome_name
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.style_label(message, 32, UiTheme.COL_WOOD_DARK)
	vbox.add_child(message)

	var back_btn := Button.new()
	back_btn.custom_minimum_size = Vector2(440.0, 106.0)
	back_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(back_btn, true, 34)
	UiTheme.attach_back_label(back_btn, "К выбору биома", true, 34)
	back_btn.pressed.connect(_on_back_to_biomes)
	vbox.add_child(back_btn)


func _build_ui() -> void:
	var safe := MarginContainer.new()
	safe.name = "SafeArea"
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var insets := UiTheme.get_safe_insets(get_viewport())
	safe.add_theme_constant_override("margin_left", int(insets["left"]))
	safe.add_theme_constant_override("margin_right", int(insets["right"]))
	safe.add_theme_constant_override("margin_top", int(insets["top"]))
	safe.add_theme_constant_override("margin_bottom", int(insets["bottom"]))
	add_child(safe)

	var main_vbox := VBoxContainer.new()
	main_vbox.name = "MainVBox"
	main_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.add_theme_constant_override("separation", 0)
	main_vbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	safe.add_child(main_vbox)

	_build_header(main_vbox)

	var spacer_top := Control.new()
	spacer_top.custom_minimum_size = Vector2(0.0, 16.0)
	spacer_top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer_top.size_flags_stretch_ratio = 0.6
	spacer_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.add_child(spacer_top)

	_build_tabs(main_vbox)
	_build_drawer(main_vbox)

	var spacer_bottom := Control.new()
	spacer_bottom.custom_minimum_size = Vector2(0.0, 10.0)
	spacer_bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer_bottom.size_flags_stretch_ratio = 0.4
	spacer_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.add_child(spacer_bottom)

	_build_bottom_bar(main_vbox)


func _build_header(parent: VBoxContainer) -> void:
	var header := HBoxContainer.new()
	header.name = "Header"
	header.custom_minimum_size = Vector2(0.0, 152.0)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 12)
	parent.add_child(header)

	var left_slot := Control.new()
	left_slot.name = "LeftSlot"
	left_slot.custom_minimum_size = Vector2(204.0, 152.0)
	left_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(left_slot)

	var back_btn := Button.new()
	back_btn.name = "BackButton"
	back_btn.size = Vector2(144.0, 144.0)
	back_btn.position = Vector2(0.0, 4.0)
	if _biome_id == 2:
		back_btn.text = ""
		back_btn.focus_mode = Control.FOCUS_NONE
		back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_apply_tex_button(back_btn, _ls_tex_path("btn_back_wood.webp"))
	else:
		UiTheme.style_back_button(back_btn, 144.0)
	back_btn.pressed.connect(_on_back_to_biomes)
	left_slot.add_child(back_btn)

	var center := Control.new()
	center.name = "BannerCenter"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.custom_minimum_size = Vector2(0.0, 152.0)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(center)

	var banner := TextureRect.new()
	banner.name = "BannerRibbon"
	banner.texture = UiTheme.load_tex(_ls_tex_path("banner_ribbon.webp"))
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_child(banner)

	var ribbon_row := HBoxContainer.new()
	ribbon_row.name = "RibbonRow"
	ribbon_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ribbon_row.add_theme_constant_override("separation", 18)
	ribbon_row.anchor_left = 0.0
	ribbon_row.anchor_top = 0.0
	ribbon_row.anchor_right = 1.0
	ribbon_row.anchor_bottom = 1.0
	ribbon_row.offset_left = 0.0
	ribbon_row.offset_top = -18.0
	ribbon_row.offset_right = 0.0
	ribbon_row.offset_bottom = -18.0
	center.add_child(ribbon_row)

	var leaf_l := TextureRect.new()
	leaf_l.name = "LeafL"
	leaf_l.texture = UiTheme.load_tex("res://assets/level_select/ribbon_leaf_l.webp")
	leaf_l.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	leaf_l.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	leaf_l.custom_minimum_size = Vector2(72.0, 44.0)
	leaf_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	leaf_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leaf_l.visible = (_biome_id != 2)
	ribbon_row.add_child(leaf_l)

	var title := Label.new()
	title.name = "BiomeTitle"
	title.text = _get_biome_name(_biome_id)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_font := UiTheme.get_title_font()
	if title_font != null:
		title.add_theme_font_override("font", title_font)
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color(0.99, 0.94, 0.78, 1.0))
	title.add_theme_color_override("font_outline_color", Color(0.28, 0.14, 0.05, 0.98))
	title.add_theme_constant_override("outline_size", 6)
	if _biome_id == 2:
		title.add_theme_color_override("font_color", Color("#3E200C"))
		title.add_theme_color_override("font_outline_color", Color(1.0, 0.96, 0.86, 0.92))
		title.add_theme_constant_override("outline_size", 4)
	ribbon_row.add_child(title)

	var leaf_r := TextureRect.new()
	leaf_r.name = "LeafR"
	leaf_r.texture = UiTheme.load_tex("res://assets/level_select/ribbon_leaf_r.webp")
	leaf_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	leaf_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	leaf_r.custom_minimum_size = Vector2(72.0, 44.0)
	leaf_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	leaf_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leaf_r.visible = (_biome_id != 2)
	ribbon_row.add_child(leaf_r)

	var right_slot := Control.new()
	right_slot.name = "RightSlot"
	right_slot.custom_minimum_size = Vector2(204.0, 152.0)
	right_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(right_slot)

	_stars_button = Button.new()
	_stars_button.name = "StarsButton"
	_stars_button.text = ""
	_stars_button.custom_minimum_size = Vector2(204.0, 114.0)
	_stars_button.position = Vector2(0.0, 19.0)
	_stars_button.size = Vector2(204.0, 114.0)
	_stars_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stars_button.focus_mode = Control.FOCUS_NONE
	_stars_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _biome_id == 2:
		_apply_tex_button(_stars_button, _ls_tex_path("star_pill.webp"))
	else:
		UiTheme.style_nav_button(_stars_button, 38, false)
	_stars_button.pressed.connect(_open_track_modal)
	right_slot.add_child(_stars_button)

	_stars_badge = PanelContainer.new()
	_stars_badge.name = "UnclaimedBadge"
	_stars_badge.visible = false
	_stars_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stars_badge.custom_minimum_size = Vector2(46.0, 46.0)
	_stars_badge.size = Vector2(46.0, 46.0)
	_stars_badge.position = Vector2(164.0, 2.0)
	_stars_badge.pivot_offset = Vector2(23.0, 23.0)
	var stars_badge_style := StyleBoxFlat.new()
	stars_badge_style.bg_color = Color(0.88, 0.22, 0.18, 1.0)
	stars_badge_style.border_color = UiTheme.COL_TEXT_CREAM
	stars_badge_style.set_border_width_all(3)
	stars_badge_style.set_corner_radius_all(23)
	stars_badge_style.shadow_color = Color(0.18, 0.06, 0.04, 0.45)
	stars_badge_style.shadow_size = 5
	stars_badge_style.shadow_offset = Vector2(0, 2)
	_stars_badge.add_theme_stylebox_override("panel", stars_badge_style)

	_stars_badge_label = Label.new()
	_stars_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stars_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stars_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stars_badge_font := UiTheme.get_title_font()
	if stars_badge_font != null:
		_stars_badge_label.add_theme_font_override("font", stars_badge_font)
	_stars_badge_label.add_theme_font_size_override("font_size", 24)
	_stars_badge_label.add_theme_color_override("font_color", UiTheme.COL_TEXT_CREAM)
	_stars_badge_label.add_theme_color_override("font_outline_color", Color(0.28, 0.05, 0.04, 0.9))
	_stars_badge_label.add_theme_constant_override("outline_size", 3)
	_stars_badge.add_child(_stars_badge_label)
	right_slot.add_child(_stars_badge)

	var stars_row := HBoxContainer.new()
	stars_row.name = "StarsRow"
	stars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stars_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stars_row.add_theme_constant_override("separation", 10)
	_stars_button.add_child(stars_row)

	var star_icon := TextureRect.new()
	star_icon.texture = UiTheme.load_tex("res://assets/level_select/star_mini_full.webp")
	star_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star_icon.custom_minimum_size = Vector2(40.0, 40.0)
	star_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars_row.add_child(star_icon)

	_stars_label = Label.new()
	_stars_label.name = "StarsLabel"
	_stars_label.text = str(GameManager.get_biome_stars(_biome_id))
	_stars_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stars_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stars_font := UiTheme.get_button_font()
	if stars_font != null:
		_stars_label.add_theme_font_override("font", stars_font)
	_stars_label.add_theme_font_size_override("font_size", 38)
	_stars_label.add_theme_color_override("font_color", Color("#42240F"))
	stars_row.add_child(_stars_label)


func _is_boss_level(level_id: int) -> bool:
	return level_id > 0 and level_id % BOSS_INTERVAL == 0


func _is_page_unlocked(page_index: int) -> bool:
	if page_index <= 0:
		return true
	var prev_last_level := page_index * LEVELS_PER_PAGE
	if prev_last_level > _level_count:
		return false
	return GameManager.get_level_stars(_biome_id, prev_last_level) > 0


func _ensure_page_in_tab_window(page_index: int) -> void:
	if page_index < _tab_window_start:
		_tab_window_start = page_index
	elif page_index >= _tab_window_start + VISIBLE_TABS:
		_tab_window_start = page_index - VISIBLE_TABS + 1
	_tab_window_start = clampi(_tab_window_start, 0, maxi(0, TABS.size() - VISIBLE_TABS))


func _build_tabs(parent: VBoxContainer) -> void:
	var tabs_row := HBoxContainer.new()
	tabs_row.name = "TabsRow"
	tabs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs_row.custom_minimum_size = Vector2(0.0, 90.0)
	tabs_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabs_row.add_theme_constant_override("separation", 8)
	parent.add_child(tabs_row)

	var arrow_l := Button.new()
	arrow_l.name = "TabArrowLeft"
	arrow_l.text = ""
	arrow_l.custom_minimum_size = Vector2(72.0, 72.0)
	if _biome_id == 2:
		arrow_l.custom_minimum_size = Vector2(76.0, 76.0)
	arrow_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrow_l.focus_mode = Control.FOCUS_NONE
	var arrow_l_style := _make_texture_style(_ls_tex_path("tab_arrow_l.webp"))
	arrow_l.add_theme_stylebox_override("normal", arrow_l_style)
	arrow_l.add_theme_stylebox_override("hover", arrow_l_style)
	arrow_l.add_theme_stylebox_override("pressed", arrow_l_style)
	arrow_l.add_theme_stylebox_override("disabled", arrow_l_style)
	arrow_l.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UiTheme.attach_press_juice(arrow_l)
	arrow_l.pressed.connect(_on_tab_prev_pressed)
	tabs_row.add_child(arrow_l)

	_tab_buttons.clear()
	for slot in range(VISIBLE_TABS):
		var tab_btn := Button.new()
		tab_btn.name = "Tab%d" % slot
		tab_btn.size_flags_vertical = Control.SIZE_SHRINK_END
		tab_btn.focus_mode = Control.FOCUS_NONE
		tab_btn.clip_text = false
		tab_btn.pressed.connect(_on_tab_slot_pressed.bind(slot))
		tabs_row.add_child(tab_btn)
		_tab_buttons.append(tab_btn)

		var lock_center := CenterContainer.new()
		lock_center.name = "LockCenter"
		lock_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lock_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tab_btn.add_child(lock_center)

		var lock_icon := TextureRect.new()
		lock_icon.name = "LockIcon"
		lock_icon.texture = UiTheme.load_tex("res://assets/ui/kit/icon_lock.webp")
		lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_icon.custom_minimum_size = Vector2(60.0, 60.0)
		lock_icon.modulate = Color(1.0, 1.0, 1.0, 0.80)
		lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock_center.add_child(lock_icon)

		var tab_lbl := Label.new()
		tab_lbl.name = "LockedTabLabel"
		tab_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tab_lbl.offset_top = 12.0
		tab_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tab_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tab_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tab_font := UiTheme.get_button_font()
		if tab_font != null:
			tab_lbl.add_theme_font_override("font", tab_font)
		UiTheme.style_label(tab_lbl, 24, Color(1.0, 0.97, 0.88, 0.96), 4, Color(0.22, 0.12, 0.04, 0.96))
		tab_btn.add_child(tab_lbl)

	var arrow_r := Button.new()
	arrow_r.name = "TabArrowRight"
	arrow_r.text = ""
	arrow_r.custom_minimum_size = Vector2(72.0, 72.0)
	if _biome_id == 2:
		arrow_r.custom_minimum_size = Vector2(76.0, 76.0)
	arrow_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrow_r.focus_mode = Control.FOCUS_NONE
	var arrow_r_style := _make_texture_style(_ls_tex_path("tab_arrow_r.webp"))
	arrow_r.add_theme_stylebox_override("normal", arrow_r_style)
	arrow_r.add_theme_stylebox_override("hover", arrow_r_style)
	arrow_r.add_theme_stylebox_override("pressed", arrow_r_style)
	arrow_r.add_theme_stylebox_override("disabled", arrow_r_style)
	arrow_r.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UiTheme.attach_press_juice(arrow_r)
	arrow_r.pressed.connect(_on_tab_next_pressed)
	tabs_row.add_child(arrow_r)

	_refresh_tabs()


func _style_tab_button(tab_btn: Button, is_active: bool, is_unlocked: bool) -> void:
	tab_btn.custom_minimum_size = Vector2(184.0, 90.0) if is_active else Vector2(184.0, 82.0)
	var tex_path := _ls_tex_path("tab_active.webp") if is_active else _ls_tex_path("tab_inactive.webp")
	var style := _make_texture_style(tex_path)
	if is_active:
		style.content_margin_bottom = 10.0
	tab_btn.add_theme_stylebox_override("normal", style)
	tab_btn.add_theme_stylebox_override("hover", style)
	tab_btn.add_theme_stylebox_override("pressed", style)
	tab_btn.add_theme_stylebox_override("disabled", style)
	tab_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var font := UiTheme.get_button_font()
	if font != null:
		tab_btn.add_theme_font_override("font", font)
	if is_active:
		var active_color := Color(0.99, 0.94, 0.76, 1.0)
		tab_btn.add_theme_font_size_override("font_size", 30)
		tab_btn.add_theme_color_override("font_color", active_color)
		tab_btn.add_theme_color_override("font_hover_color", active_color)
		tab_btn.add_theme_color_override("font_pressed_color", active_color)
		tab_btn.add_theme_color_override("font_focus_color", active_color)
		tab_btn.add_theme_color_override("font_disabled_color", active_color)
		tab_btn.add_theme_color_override("font_outline_color", Color(0.28, 0.14, 0.05, 0.98))
		tab_btn.add_theme_constant_override("outline_size", 4)
	else:
		var inactive_color := Color(0.32, 0.19, 0.09, 0.90)
		tab_btn.add_theme_font_size_override("font_size", 28)
		tab_btn.add_theme_color_override("font_color", inactive_color)
		tab_btn.add_theme_color_override("font_hover_color", inactive_color)
		tab_btn.add_theme_color_override("font_pressed_color", inactive_color)
		tab_btn.add_theme_color_override("font_focus_color", inactive_color)
		tab_btn.add_theme_color_override("font_disabled_color", inactive_color)
		tab_btn.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.0))
		tab_btn.add_theme_constant_override("outline_size", 0)
	tab_btn.disabled = false
	if not is_unlocked:
		tab_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _build_drawer(parent: VBoxContainer) -> void:
	var wrap := MarginContainer.new()
	wrap.name = "DrawerWrap"
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_theme_constant_override("margin_top", -16)
	wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(wrap)

	var drawer := Control.new()
	drawer.name = "Drawer"
	drawer.custom_minimum_size = Vector2(930.0, 1140.0)
	drawer.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(drawer)

	if _biome_id == 2:
		var frame := TextureRect.new()
		frame.name = "Frame"
		frame.texture = UiTheme.load_tex(_ls_tex_path("drawer_frame.webp"))
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_SCALE
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		drawer.add_child(frame)
	else:
		var parchment := TextureRect.new()
		parchment.name = "Parchment"
		parchment.texture = UiTheme.load_tex("res://assets/level_select/drawer_parchment.webp")
		parchment.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		parchment.stretch_mode = TextureRect.STRETCH_SCALE
		parchment.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parchment.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		parchment.offset_left = 50.0
		parchment.offset_top = 46.0
		parchment.offset_right = -50.0
		parchment.offset_bottom = -114.0
		drawer.add_child(parchment)

		_add_drawer_corner_vines(drawer)

	_drawer_grid = GridContainer.new()
	_drawer_grid.name = "LevelGrid"
	_drawer_grid.columns = 5
	_drawer_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drawer_grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _biome_id == 2:
		_drawer_grid.offset_left = 104.0
		_drawer_grid.offset_top = 104.0
		_drawer_grid.offset_right = -104.0
		_drawer_grid.offset_bottom = -170.0
	else:
		_drawer_grid.offset_left = 102.0
		_drawer_grid.offset_top = 96.0
		_drawer_grid.offset_right = -102.0
		_drawer_grid.offset_bottom = -164.0
	_drawer_grid.add_theme_constant_override("h_separation", 10)
	_drawer_grid.add_theme_constant_override("v_separation", 16)
	drawer.add_child(_drawer_grid)
	_rebuild_level_grid()

	if _biome_id != 2:
		var frame := TextureRect.new()
		frame.name = "Frame"
		frame.texture = UiTheme.load_tex(_ls_tex_path("drawer_frame.webp"))
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_SCALE
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		drawer.add_child(frame)


func _add_drawer_corner_vines(drawer: Control) -> void:
	var vines_tex := UiTheme.load_tex("res://assets/level_select/drawer_vines.webp")
	if vines_tex == null:
		return
	var tex_size := vines_tex.get_size()
	var hw := tex_size.x * 0.5
	var hh := tex_size.y * 0.5
	var corner_size := 240.0

	var vines_layer := Control.new()
	vines_layer.name = "Vines"
	vines_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vines_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vines_layer.offset_left = 86.0
	vines_layer.offset_top = 64.0
	vines_layer.offset_right = -86.0
	vines_layer.offset_bottom = -136.0
	drawer.add_child(vines_layer)

	var corners := [
		{ "name": "VineTL", "region": Rect2(0.0, 0.0, hw, hh), "preset": Control.PRESET_TOP_LEFT },
		{ "name": "VineTR", "region": Rect2(hw, 0.0, hw, hh), "preset": Control.PRESET_TOP_RIGHT },
		{ "name": "VineBL", "region": Rect2(0.0, hh, hw, hh), "preset": Control.PRESET_BOTTOM_LEFT },
		{ "name": "VineBR", "region": Rect2(hw, hh, hw, hh), "preset": Control.PRESET_BOTTOM_RIGHT },
	]
	for c in corners:
		var atlas := AtlasTexture.new()
		atlas.atlas = vines_tex
		atlas.region = c["region"]
		var rect := TextureRect.new()
		rect.name = str(c["name"])
		rect.texture = atlas
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.custom_minimum_size = Vector2(corner_size, corner_size)
		rect.size = Vector2(corner_size, corner_size)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.set_anchors_and_offsets_preset(int(c["preset"]), Control.PRESET_MODE_KEEP_SIZE)
		vines_layer.add_child(rect)


func _rebuild_level_grid() -> void:
	if _drawer_grid == null:
		return
	for child in _drawer_grid.get_children():
		_drawer_grid.remove_child(child)
		child.queue_free()
	_current_button = null

	var page_start := _current_page * LEVELS_PER_PAGE + 1
	for i in range(LEVELS_PER_PAGE):
		var level_id := page_start + i
		_drawer_grid.add_child(_make_level_cell(level_id))


func _make_level_cell(level_id: int) -> CenterContainer:
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var stars := 0
	var unlocked := false
	var is_current := false
	var is_boss := _is_boss_level(level_id)
	if level_id <= _level_count:
		stars = GameManager.get_level_stars(_biome_id, level_id)
		unlocked = (level_id == 1) or (GameManager.get_level_stars(_biome_id, level_id - 1) > 0)
		is_current = (level_id == _current_level_id) and unlocked

	var btn := Button.new()
	btn.name = "Level%d" % level_id
	btn.text = ""
	btn.focus_mode = Control.FOCUS_NONE
	btn.flat = false
	btn.clip_text = false
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var tex_path := ""
	var btn_size := Vector2(128.0, 136.0)
	var normal_mod := Color(1.0, 1.0, 1.0, 1.0)

	if is_boss:
		btn_size = Vector2(138.0, 144.0)
		tex_path = _ls_tex_path("tile_boss.webp")
		if not unlocked:
			normal_mod = Color(0.86, 0.86, 0.90, 0.96)
	elif is_current and not is_boss:
		btn_size = Vector2(136.0, 142.0)
		tex_path = _ls_tex_path("tile_current.webp")
	elif unlocked and not is_current and not is_boss:
		btn_size = Vector2(128.0, 136.0)
		tex_path = _ls_tex_path("tile_done.webp")
	else:
		btn_size = Vector2(128.0, 136.0)
		tex_path = _ls_tex_path("tile_locked.webp")

	btn.custom_minimum_size = btn_size
	btn.size = btn_size
	btn.pivot_offset = btn_size * 0.5

	var style := _make_texture_style(tex_path, normal_mod)
	var hover_mod := normal_mod
	var pressed_mod := normal_mod
	if unlocked:
		hover_mod = Color(normal_mod.r * 1.04, normal_mod.g * 1.04, normal_mod.b * 1.02, normal_mod.a)
		pressed_mod = Color(normal_mod.r * 0.92, normal_mod.g * 0.90, normal_mod.b * 0.86, normal_mod.a)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", _make_texture_style(tex_path, hover_mod))
	btn.add_theme_stylebox_override("pressed", _make_texture_style(tex_path, pressed_mod))
	btn.add_theme_stylebox_override("disabled", _make_texture_style(tex_path, normal_mod))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	if is_boss:
		_add_boss_content(btn, level_id, stars)
		if is_current:
			_current_button = btn
	elif is_current and not is_boss:
		_add_current_content(btn, level_id)
		_current_button = btn
	elif unlocked and not is_current and not is_boss:
		_add_done_content(btn, level_id, stars)
	else:
		_add_locked_content(btn, level_id)

	if unlocked:
		btn.pressed.connect(_on_level_pressed.bind(level_id))
		UiTheme.attach_press_juice(btn)
	else:
		btn.disabled = true
		btn.mouse_default_cursor_shape = Control.CURSOR_ARROW

	center.add_child(btn)
	return center


func _add_boss_content(btn: Button, level_id: int, stars: int) -> void:
	var boss_title := Label.new()
	boss_title.name = "BossTitle"
	boss_title.text = "БОСС"
	boss_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	boss_title.offset_top = 6.0
	boss_title.offset_bottom = 30.0
	boss_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	boss_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := UiTheme.get_button_font()
	if font != null:
		boss_title.add_theme_font_override("font", font)
	boss_title.add_theme_font_size_override("font_size", 15)
	boss_title.add_theme_color_override("font_color", Color("#42240F"))
	btn.add_child(boss_title)

	var boss_num := Label.new()
	boss_num.name = "BossNumber"
	boss_num.text = str(level_id)
	boss_num.set_anchors_preset(Control.PRESET_TOP_WIDE)
	boss_num.offset_top = 36.0
	boss_num.offset_bottom = 94.0
	boss_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	boss_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font != null:
		boss_num.add_theme_font_override("font", font)
	boss_num.add_theme_font_size_override("font_size", 40)
	boss_num.add_theme_color_override("font_color", Color("#FFF8E5"))
	boss_num.add_theme_color_override("font_outline_color", Color("#42240F"))
	boss_num.add_theme_constant_override("outline_size", 5)
	btn.add_child(boss_num)

	if stars > 0:
		var stars_row := HBoxContainer.new()
		stars_row.name = "BossStars"
		stars_row.set_anchors_preset(Control.PRESET_TOP_WIDE)
		stars_row.offset_top = 98.0
		stars_row.offset_bottom = 116.0
		stars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
		stars_row.add_theme_constant_override("separation", 2)
		btn.add_child(stars_row)
		for s_idx in range(1, 4):
			var star_name := "res://assets/level_select/star_mini_full.webp" if s_idx <= stars else "res://assets/level_select/star_mini_empty.webp"
			var star_rect := TextureRect.new()
			star_rect.texture = UiTheme.load_tex(star_name)
			star_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			star_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			star_rect.custom_minimum_size = Vector2(16.0, 16.0)
			star_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stars_row.add_child(star_rect)


func _add_current_content(btn: Button, level_id: int) -> void:
	var number := Label.new()
	number.name = "CurrentNumber"
	number.text = str(level_id)
	number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := UiTheme.get_button_font()
	if font != null:
		number.add_theme_font_override("font", font)
	number.add_theme_font_size_override("font_size", 48)
	number.add_theme_color_override("font_color", Color("#FFFDF5"))
	number.add_theme_color_override("font_outline_color", Color(0.14, 0.34, 0.12, 0.96))
	number.add_theme_constant_override("outline_size", 6)
	btn.add_child(number)


func _add_done_content(btn: Button, level_id: int, stars: int) -> void:
	var vbox := VBoxContainer.new()
	vbox.name = "DoneCenter"
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 4)
	btn.add_child(vbox)

	var number := Label.new()
	number.name = "DoneNumber"
	number.text = str(level_id)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := UiTheme.get_button_font()
	if font != null:
		number.add_theme_font_override("font", font)
	number.add_theme_font_size_override("font_size", 42)
	number.add_theme_color_override("font_color", Color("#42240F"))
	vbox.add_child(number)

	var stars_row := HBoxContainer.new()
	stars_row.name = "DoneStars"
	stars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stars_row.add_theme_constant_override("separation", 3)
	vbox.add_child(stars_row)
	for s_idx in range(1, 4):
		var star_path := "res://assets/level_select/star_mini_full.webp" if s_idx <= stars else "res://assets/level_select/star_mini_empty.webp"
		var star_rect := TextureRect.new()
		star_rect.texture = UiTheme.load_tex(star_path)
		star_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star_rect.custom_minimum_size = Vector2(24.0, 24.0)
		star_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stars_row.add_child(star_rect)


func _add_locked_content(btn: Button, level_id: int) -> void:
	var lock_center := CenterContainer.new()
	lock_center.name = "LockedCenter"
	lock_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lock_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(lock_center)

	var lock_icon := TextureRect.new()
	lock_icon.name = "LockIcon"
	lock_icon.texture = UiTheme.load_tex("res://assets/ui/kit/icon_lock.webp")
	lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock_icon.custom_minimum_size = Vector2(92.0, 92.0)
	lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_icon.modulate = Color(1.0, 1.0, 1.0, 0.80)
	lock_center.add_child(lock_icon)

	var number := Label.new()
	number.name = "LockedNumber"
	number.text = str(level_id)
	number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	number.offset_top = 24.0
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := UiTheme.get_button_font()
	if font != null:
		number.add_theme_font_override("font", font)
	UiTheme.style_label(number, 34, Color(1.0, 0.97, 0.88, 0.96), 5, Color(0.22, 0.12, 0.04, 0.96))
	btn.add_child(number)


func _build_bottom_bar(parent: VBoxContainer) -> void:
	var bottom := HBoxContainer.new()
	bottom.name = "BottomBar"
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.custom_minimum_size = Vector2(0.0, 146.0)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation", 28)
	parent.add_child(bottom)

	var meadow_btn := Button.new()
	meadow_btn.name = "MeadowButton"
	meadow_btn.text = ""
	meadow_btn.custom_minimum_size = Vector2(450.0, 138.0)
	if _biome_id == 2:
		meadow_btn.custom_minimum_size = Vector2(448.0, 184.0)
	meadow_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meadow_btn.focus_mode = Control.FOCUS_NONE
	if _biome_id == 2:
		_apply_tex_button(meadow_btn, _ls_tex_path("btn_bottom_left.webp"))
	else:
		UiTheme.style_button(meadow_btn, false, 50)
	meadow_btn.pressed.connect(_on_open_meadow)
	bottom.add_child(meadow_btn)

	var meadow_row := HBoxContainer.new()
	meadow_row.name = "MeadowRow"
	meadow_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	meadow_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meadow_row.alignment = BoxContainer.ALIGNMENT_CENTER
	meadow_row.add_theme_constant_override("separation", 14)
	if _biome_id == 2:
		meadow_row.offset_left = 48.0
		meadow_row.offset_right = -48.0
		meadow_row.offset_top = 4.0
		meadow_row.offset_bottom = -4.0
		meadow_row.add_theme_constant_override("separation", 10)
	meadow_btn.add_child(meadow_row)

	var meadow_icon := TextureRect.new()
	meadow_icon.name = "MeadowIcon"
	if _biome_id == 2:
		meadow_icon.texture = UiTheme.load_tex(_ls_tex_path("icon_pyramid.webp"))
	else:
		meadow_icon.texture = UiTheme.get_icon("meadow")
	meadow_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	meadow_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	meadow_icon.custom_minimum_size = Vector2(62.0, 62.0)
	if _biome_id == 2:
		meadow_icon.custom_minimum_size = Vector2(50.0, 50.0)
	meadow_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meadow_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meadow_row.add_child(meadow_icon)

	var meadow_label := Label.new()
	meadow_label.name = "MeadowLabel"
	meadow_label.text = "Лужайка"
	meadow_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	meadow_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nav_font := UiTheme.get_button_font()
	if nav_font != null:
		meadow_label.add_theme_font_override("font", nav_font)
	meadow_label.add_theme_font_size_override("font_size", 50)
	if _biome_id == 2:
		meadow_label.add_theme_font_size_override("font_size", 36)
	meadow_label.add_theme_color_override("font_color", Color("#42240F"))
	meadow_row.add_child(meadow_label)

	var shop_btn := Button.new()
	shop_btn.name = "ShopButton"
	shop_btn.text = ""
	shop_btn.custom_minimum_size = Vector2(450.0, 138.0)
	if _biome_id == 2:
		shop_btn.custom_minimum_size = Vector2(448.0, 184.0)
	shop_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shop_btn.focus_mode = Control.FOCUS_NONE
	if _biome_id == 2:
		_apply_tex_button(shop_btn, _ls_tex_path("btn_bottom_right.webp"))
	else:
		UiTheme.style_button(shop_btn, false, 50)
	shop_btn.pressed.connect(_open_shop_modal)
	bottom.add_child(shop_btn)

	var shop_row := HBoxContainer.new()
	shop_row.name = "ShopRow"
	shop_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shop_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_row.alignment = BoxContainer.ALIGNMENT_CENTER
	shop_row.add_theme_constant_override("separation", 14)
	if _biome_id == 2:
		shop_row.offset_left = 48.0
		shop_row.offset_right = -48.0
		shop_row.offset_top = 4.0
		shop_row.offset_bottom = -4.0
		shop_row.add_theme_constant_override("separation", 10)
	shop_btn.add_child(shop_row)

	var shop_icon := TextureRect.new()
	shop_icon.name = "ShopIcon"
	if _biome_id == 2:
		shop_icon.texture = UiTheme.load_tex(_ls_tex_path("icon_hammer.webp"))
	else:
		shop_icon.texture = UiTheme.get_icon("hammer")
	shop_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shop_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shop_icon.custom_minimum_size = Vector2(62.0, 62.0)
	if _biome_id == 2:
		shop_icon.custom_minimum_size = Vector2(50.0, 50.0)
	shop_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shop_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_row.add_child(shop_icon)

	var shop_label := Label.new()
	shop_label.name = "ShopLabel"
	shop_label.text = "Усиления"
	shop_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shop_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if nav_font != null:
		shop_label.add_theme_font_override("font", nav_font)
	shop_label.add_theme_font_size_override("font_size", 50)
	if _biome_id == 2:
		shop_label.add_theme_font_size_override("font_size", 36)
	shop_label.add_theme_color_override("font_color", Color("#42240F"))
	shop_row.add_child(shop_label)


func _make_texture_style(path: String, modulate: Color = Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = UiTheme.load_tex(path)
	sb.texture_margin_left = 0.0
	sb.texture_margin_top = 0.0
	sb.texture_margin_right = 0.0
	sb.texture_margin_bottom = 0.0
	sb.modulate_color = modulate
	return sb


func _on_tab_slot_pressed(slot: int) -> void:
	var page_index := _tab_window_start + slot
	if page_index < 0 or page_index >= TABS.size():
		return
	if page_index == _current_page:
		return
	if not _is_page_unlocked(page_index):
		var tab_btn: Button = _tab_buttons[slot] if slot < _tab_buttons.size() else null
		if tab_btn != null:
			_shake_control(tab_btn)
		return
	_current_page = page_index
	_ensure_page_in_tab_window(_current_page)
	_refresh_tabs()
	_rebuild_level_grid()


func _on_tab_prev_pressed() -> void:
	if _current_page > 0 and _is_page_unlocked(_current_page - 1):
		_current_page -= 1
		_ensure_page_in_tab_window(_current_page)
		_refresh_tabs()
		_rebuild_level_grid()
		return
	if _tab_window_start > 0:
		_tab_window_start -= 1
		_refresh_tabs()
		return
	var btn := _tab_buttons[0] if not _tab_buttons.is_empty() else null
	if btn != null:
		_shake_control(btn)


func _on_tab_next_pressed() -> void:
	var next_page := _current_page + 1
	if next_page < TABS.size() and _is_page_unlocked(next_page):
		_current_page = next_page
		_ensure_page_in_tab_window(_current_page)
		_refresh_tabs()
		_rebuild_level_grid()
		return
	var max_window := maxi(0, TABS.size() - VISIBLE_TABS)
	if _tab_window_start < max_window:
		_tab_window_start += 1
		_refresh_tabs()
		return
	var btn := _tab_buttons[_tab_buttons.size() - 1] if not _tab_buttons.is_empty() else null
	if btn != null:
		_shake_control(btn)


func _refresh_tabs() -> void:
	for slot in range(_tab_buttons.size()):
		var tab_btn := _tab_buttons[slot]
		if tab_btn == null:
			continue
		var page_index := _tab_window_start + slot
		if page_index >= TABS.size():
			tab_btn.visible = false
			continue
		tab_btn.visible = true
		var unlocked := _is_page_unlocked(page_index)
		var is_active := (page_index == _current_page)
		var label_text := str(TABS[page_index])
		tab_btn.text = label_text if unlocked else ""
		_style_tab_button(tab_btn, is_active, unlocked)

		var lock_center := tab_btn.get_node_or_null("LockCenter") as Control
		if lock_center != null:
			lock_center.visible = not unlocked
		var locked_lbl := tab_btn.get_node_or_null("LockedTabLabel") as Label
		if locked_lbl != null:
			locked_lbl.visible = not unlocked
			locked_lbl.text = label_text


func _shake_control(node: Control) -> void:
	if node == null or not is_instance_valid(node):
		return
	var tween := create_tween()
	var base_x := node.position.x
	tween.tween_property(node, "position:x", base_x - 6.0, 0.04)
	tween.tween_property(node, "position:x", base_x + 6.0, 0.06)
	tween.tween_property(node, "position:x", base_x - 4.0, 0.05)
	tween.tween_property(node, "position:x", base_x, 0.04)


func _process(delta: float) -> void:
	_time += delta
	_update_current_node_pulse()


func _update_current_node_pulse() -> void:
	if _current_button == null or not is_instance_valid(_current_button):
		return
	var s := 1.0 + sin(_time * 3.2) * 0.035
	_current_button.scale = Vector2(s, s)


func _count_unclaimed_track_rewards() -> int:
	var total_stars := GameManager.get_biome_stars(_biome_id)
	var count := 0
	for m in _get_track_milestones():
		if total_stars >= int(m.get("stars", 0)) and not GameManager.is_track_reward_claimed(_biome_id, int(m.get("stars", 0))):
			count += 1
	return count


func _refresh_unclaimed_badge() -> void:
	if _stars_badge == null or _stars_badge_label == null:
		return
	var unclaimed := _count_unclaimed_track_rewards()
	if unclaimed > 0:
		_stars_badge.visible = true
		_stars_badge_label.text = str(unclaimed)
		if _stars_badge_tween == null or not _stars_badge_tween.is_valid():
			_stars_badge_tween = create_tween().set_loops()
			_stars_badge_tween.tween_property(_stars_badge, "scale", Vector2(1.18, 1.18), 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			if _stars_button != null:
				_stars_badge_tween.parallel().tween_property(_stars_button, "modulate", Color(1.12, 1.07, 0.95, 1.0), 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_stars_badge_tween.tween_property(_stars_badge, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			if _stars_button != null:
				_stars_badge_tween.parallel().tween_property(_stars_button, "modulate", Color.WHITE, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_stars_badge_tween.tween_interval(0.35)
	else:
		_stars_badge.visible = false
		if _stars_badge_tween != null and _stars_badge_tween.is_valid():
			_stars_badge_tween.kill()
		_stars_badge_tween = null
		_stars_badge.scale = Vector2.ONE
		if _stars_button != null:
			_stars_button.modulate = Color.WHITE


func _refresh_hud() -> void:
	if _stars_label != null:
		_stars_label.text = str(GameManager.get_biome_stars(_biome_id))
	_refresh_unclaimed_badge()
	if _shop_overlay != null and _shop_overlay.visible:
		_refresh_shop()


func _build_track_modal() -> void:
	var overlay := ColorRect.new()
	overlay.name = "TrackModalOverlay"
	overlay.color = UiTheme.COL_OVERLAY
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_track_overlay = overlay

	var center := CenterContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.name = "TrackPanel"
	panel.custom_minimum_size = Vector2(930.0, 1280.0)
	var is_jungle: bool = (_biome_id == 2)
	var panel_tex := UiTheme.load_tex(
		"res://assets/reward_track/jungle/modal_panel.webp" if is_jungle
	else "res://assets/reward_track/modal_panel.webp"
	)
	if panel_tex != null:
		var psb := StyleBoxTexture.new()
		psb.texture = panel_tex
		if is_jungle:
			psb.texture_margin_left = 92.0
			psb.texture_margin_right = 92.0
			psb.texture_margin_top = 102.0
			psb.texture_margin_bottom = 92.0
			psb.content_margin_left = 54.0
			psb.content_margin_right = 54.0
			psb.content_margin_top = 48.0
			psb.content_margin_bottom = 52.0
		else:
			psb.texture_margin_left = 110.0
			psb.texture_margin_right = 110.0
			psb.texture_margin_top = 120.0
			psb.texture_margin_bottom = 80.0
			psb.content_margin_left = 48.0
			psb.content_margin_right = 44.0
			psb.content_margin_top = 56.0
			psb.content_margin_bottom = 48.0
		panel.add_theme_stylebox_override("panel", psb)
	else:
		panel.add_theme_stylebox_override("panel", UiTheme.make_framed_parchment_panel(30, 26))
	center.add_child(panel)
	panel.resized.connect(func() -> void:
		if is_instance_valid(panel):
			panel.pivot_offset = panel.size * 0.5
	)

	var root_vbox := VBoxContainer.new()
	root_vbox.name = "RootVBox"
	root_vbox.add_theme_constant_override("separation", 18)
	panel.add_child(root_vbox)

	if is_jungle:
		var title_wrap := Control.new()
		title_wrap.name = "TitleRibbonWrap"
		title_wrap.custom_minimum_size = Vector2(0.0, 134.0)
		title_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var ribbon := TextureRect.new()
		ribbon.texture = UiTheme.load_tex("res://assets/ui/jungle/modal_ribbon.webp")
		ribbon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ribbon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ribbon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_wrap.add_child(ribbon)

		var j_title := Label.new()
		j_title.name = "Title"
		j_title.text = "Дорожка наград Джунглей"
		j_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		j_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		j_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		j_title.offset_top = -6.0
		j_title.offset_bottom = -6.0
		j_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var j_title_font := UiTheme.get_title_font()
		if j_title_font != null:
			j_title.add_theme_font_override("font", j_title_font)
		UiTheme.style_label(j_title, 38, Color(0.24, 0.13, 0.05, 1.0))
		title_wrap.add_child(j_title)

		root_vbox.add_child(title_wrap)
	else:
		var title := Label.new()
		title.name = "Title"
		title.text = "Дорожка наград Лугов"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var title_font := UiTheme.get_title_font()
		if title_font != null:
			title.add_theme_font_override("font", title_font)
		UiTheme.style_label(title, 48, Color(0.24, 0.14, 0.06, 1.0))
		root_vbox.add_child(title)

	# Horizontal star progress bar
	var bar_wrap := Control.new()
	bar_wrap.name = "ProgressBarWrap"
	bar_wrap.custom_minimum_size = Vector2(640.0, 118.0)
	bar_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vbox.add_child(bar_wrap)

	var bar_bg := TextureRect.new()
	bar_bg.name = "BarBg"
	bar_bg.texture = UiTheme.load_tex("res://assets/reward_track/progress_bar_bg.webp")
	bar_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bar_bg.stretch_mode = TextureRect.STRETCH_SCALE
	bar_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_wrap.add_child(bar_bg)

	var fill_slot := Control.new()
	fill_slot.name = "FillSlot"
	fill_slot.clip_contents = true
	fill_slot.anchor_left = 0.09
	fill_slot.anchor_top = 0.25
	fill_slot.anchor_right = 0.945
	fill_slot.anchor_bottom = 0.74
	fill_slot.offset_left = 0.0
	fill_slot.offset_top = 0.0
	fill_slot.offset_right = 0.0
	fill_slot.offset_bottom = 0.0
	fill_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_wrap.add_child(fill_slot)

	var fill_rect := TextureRect.new()
	fill_rect.name = "FillRect"
	fill_rect.texture = UiTheme.load_tex("res://assets/reward_track/progress_bar_fill.webp")
	fill_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill_rect.stretch_mode = TextureRect.STRETCH_SCALE
	fill_rect.anchor_left = 0.0
	fill_rect.anchor_top = 0.0
	fill_rect.anchor_right = 0.0
	fill_rect.anchor_bottom = 1.0
	fill_rect.offset_left = 0.0
	fill_rect.offset_top = 0.0
	fill_rect.offset_right = 0.0
	fill_rect.offset_bottom = 0.0
	fill_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill_slot.add_child(fill_rect)
	_track_progress_fill = fill_rect

	var big_star := TextureRect.new()
	big_star.name = "BigStar"
	big_star.texture = UiTheme.load_tex("res://assets/reward_track/progress_star.webp")
	big_star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	big_star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	big_star.size = Vector2(104.0, 104.0)
	big_star.position = Vector2(6.0, 7.0)
	big_star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_wrap.add_child(big_star)

	var bar_text_row := HBoxContainer.new()
	bar_text_row.name = "BarTextRow"
	bar_text_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar_text_row.add_theme_constant_override("separation", 8)
	bar_text_row.anchor_left = 0.16
	bar_text_row.anchor_top = 0.0
	bar_text_row.anchor_right = 0.96
	bar_text_row.anchor_bottom = 1.0
	bar_text_row.offset_left = 0.0
	bar_text_row.offset_top = 0.0
	bar_text_row.offset_right = 0.0
	bar_text_row.offset_bottom = 0.0
	bar_text_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_wrap.add_child(bar_text_row)

	var mini_star := UiTheme.make_icon_rect("star_full", 28)
	mini_star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_text_row.add_child(mini_star)

	_track_progress_label = Label.new()
	_track_progress_label.name = "ProgressLabel"
	var milestones := _get_track_milestones()
	_track_progress_label.text = "0 / %d" % int(milestones[milestones.size() - 1].get("stars", 600))
	_track_progress_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_track_progress_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bold_font := UiTheme.get_button_font()
	if bold_font != null:
		_track_progress_label.add_theme_font_override("font", bold_font)
	UiTheme.style_label(_track_progress_label, 32, Color(1.0, 0.97, 0.88, 1.0), 4, Color(0.24, 0.12, 0.04, 0.96))
	bar_text_row.add_child(_track_progress_label)

	var scroll := ScrollContainer.new()
	scroll.name = "TrackScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_deadzone = 12
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(820.0, 760.0)
	root_vbox.add_child(scroll)
	_track_scroll = scroll

	_track_list = VBoxContainer.new()
	_track_list.name = "TrackList"
	_track_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_track_list.mouse_filter = Control.MOUSE_FILTER_PASS
	_track_list.add_theme_constant_override("separation", 16)
	scroll.add_child(_track_list)

	var close := Button.new()
	close.name = "CloseButton"
	close.text = "Закрыть"
	if is_jungle:
		close.custom_minimum_size = Vector2(390.0, 124.0)
		UiTheme.style_button(close, false, 34, 2)
	else:
		close.custom_minimum_size = Vector2(360.0, 112.0)
		UiTheme.style_button(close, false, 34, 1)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(_close_track_modal)
	root_vbox.add_child(close)


func _open_track_modal() -> void:
	AudioManager.play_sfx_id("drawer_open")
	_refresh_track_modal()
	if _track_scroll != null:
		_track_scroll.scroll_vertical = 0
	UiTheme.open_modal(_track_overlay)


func _close_track_modal() -> void:
	UiTheme.close_modal(_track_overlay)


func _refresh_track_modal() -> void:
	if _track_list == null:
		return
	for child in _track_list.get_children():
		_track_list.remove_child(child)
		child.queue_free()
	var milestones := _get_track_milestones()
	var total_stars := GameManager.get_biome_stars(_biome_id)
	var max_stars := 600
	if not milestones.is_empty():
		max_stars = int(milestones[milestones.size() - 1].get("stars", 600))
	if _track_progress_label != null:
		_track_progress_label.text = "%d / %d" % [total_stars, max_stars]
	if _track_progress_fill != null:
		var ratio := clampf(float(total_stars) / float(maxi(1, max_stars)), 0.0, 1.0)
		_track_progress_fill.anchor_right = ratio

	var total_count := milestones.size()
	for idx in range(total_count):
		var milestone: Dictionary = milestones[idx]
		var stars := int(milestone.get("stars", 0))
		var claimed := GameManager.is_track_reward_claimed(_biome_id, stars)
		var available := total_stars >= stars
		var next_reached := false
		if idx + 1 < total_count:
			next_reached = total_stars >= int(milestones[idx + 1].get("stars", 999))
		_track_list.add_child(_make_track_row(milestone, idx, total_count, claimed, available, next_reached))


func _resolve_milestone_icon(milestone: Dictionary) -> String:
	var booster_id := str(milestone.get("booster_id", ""))
	if booster_id == "super_cross" or booster_id == "super_bomb_5x5" or booster_id == "super_swarm":
		return booster_id
	if bool(milestone.get("is_super", false)):
		return "star_full"
	if booster_id == "hammer":
		return "hammer"
	if booster_id == "glove":
		return "glove"
	if int(milestone.get("unlock_biome", 0)) > 0:
		return "meadow"
	if int(milestone.get("silver", 0)) > 0:
		return "silver"
	return "star_full"


func _make_track_row(milestone: Dictionary, idx: int, total_count: int, claimed: bool, available: bool, next_reached: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "TrackRow_%d" % idx
	row.custom_minimum_size = Vector2(0.0, 134.0)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var stars_req := int(milestone.get("stars", 0))
	var is_special := int(milestone.get("unlock_biome", 0)) > 0 or bool(milestone.get("is_super", false))

	# Left vertical rail + star medal node
	var rail_col := Control.new()
	rail_col.name = "RailCol"
	rail_col.custom_minimum_size = Vector2(96.0, 134.0)
	rail_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(rail_col)

	var line_gold := UiTheme.load_tex("res://assets/reward_track/track_line_gold.webp")
	var line_dark := UiTheme.load_tex("res://assets/reward_track/track_line_dark.webp")

	if idx > 0:
		var top_line := TextureRect.new()
		top_line.texture = line_gold if available else line_dark
		top_line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		top_line.stretch_mode = TextureRect.STRETCH_SCALE
		top_line.anchor_left = 0.5
		top_line.anchor_right = 0.5
		top_line.anchor_top = 0.0
		top_line.anchor_bottom = 0.5
		top_line.offset_left = -12.0
		top_line.offset_right = 12.0
		top_line.offset_top = -18.0
		top_line.offset_bottom = 0.0
		top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rail_col.add_child(top_line)

	if idx < total_count - 1:
		var bot_line := TextureRect.new()
		bot_line.texture = line_gold if next_reached else line_dark
		bot_line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bot_line.stretch_mode = TextureRect.STRETCH_SCALE
		bot_line.anchor_left = 0.5
		bot_line.anchor_right = 0.5
		bot_line.anchor_top = 0.5
		bot_line.anchor_bottom = 1.0
		bot_line.offset_left = -12.0
		bot_line.offset_right = 12.0
		bot_line.offset_top = 0.0
		bot_line.offset_bottom = 18.0
		bot_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rail_col.add_child(bot_line)

	var medal := TextureRect.new()
	medal.name = "Medal"
	medal.texture = UiTheme.load_tex("res://assets/reward_track/node_medal.webp")
	medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	medal.anchor_left = 0.5
	medal.anchor_top = 0.5
	medal.anchor_right = 0.5
	medal.anchor_bottom = 0.5
	medal.offset_left = -44.0
	medal.offset_top = -44.0
	medal.offset_right = 44.0
	medal.offset_bottom = 44.0
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail_col.add_child(medal)

	var medal_num := Label.new()
	medal_num.text = str(stars_req)
	medal_num.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	medal_num.offset_top = 2.0
	medal_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	medal_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	medal_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bold_font := UiTheme.get_button_font()
	if bold_font != null:
		medal_num.add_theme_font_override("font", bold_font)
	UiTheme.style_label(medal_num, 26, Color(0.26, 0.14, 0.04, 1.0), 3, Color(1.0, 0.96, 0.80, 0.90))
	medal.add_child(medal_num)

	# Right speech-bubble reward card
	var card := PanelContainer.new()
	card.name = "RewardCard"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.custom_minimum_size = Vector2(0.0, 126.0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bubble_tex := UiTheme.load_tex("res://assets/reward_track/reward_card_bubble.webp")
	if bubble_tex != null:
		var bsb := StyleBoxTexture.new()
		bsb.texture = bubble_tex
		bsb.texture_margin_left = 44.0
		bsb.texture_margin_right = 32.0
		bsb.texture_margin_top = 24.0
		bsb.texture_margin_bottom = 24.0
		bsb.content_margin_left = 34.0
		bsb.content_margin_right = 18.0
		bsb.content_margin_top = 12.0
		bsb.content_margin_bottom = 12.0
		if is_special:
			bsb.modulate_color = Color(1.0, 0.94, 0.70, 1.0)
		elif claimed:
			bsb.modulate_color = Color(0.95, 0.99, 0.92, 1.0)
		card.add_theme_stylebox_override("panel", bsb)
	else:
		card.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.99, 0.95, 0.87, 1.0), Color(0.80, 0.70, 0.55, 1.0), 18, 3, 2, 18, 12))
	row.add_child(card)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(hbox)

	var tier := _resolve_milestone_tier(milestone)
	var icon := TextureRect.new()
	icon.name = "DrawerIcon"
	icon.texture = UiTheme.load_tex(str(DRAWER_TIER_ICON_PATHS.get(tier, DRAWER_TIER_ICON_PATHS["common"])))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(82.0, 74.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var creature_id := str(milestone.get("unlock_creature", ""))
	if creature_id != "" and claimed:
		var creature_tex := UiTheme.load_tex("res://assets/meadow/creatures/%s_idle.webp" % creature_id)
		if creature_tex == null:
			creature_tex = UiTheme.load_tex("res://assets/meadow/creatures/%s.webp" % creature_id)
		if creature_tex != null:
			icon.texture = creature_tex
			icon.custom_minimum_size = Vector2(92.0, 88.0)
	hbox.add_child(icon)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 2)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(info)

	var title := Label.new()
	title.text = str(milestone.get("title", ""))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bold_font != null:
		title.add_theme_font_override("font", bold_font)
	UiTheme.style_label(title, 28, Color(0.22, 0.13, 0.05, 1.0))
	info.add_child(title)

	var reward := Label.new()
	reward.text = str(milestone.get("reward_text", ""))
	reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(reward, 22, Color(0.45, 0.34, 0.22, 1.0))
	info.add_child(reward)

	if claimed:
		var claimed_rect := TextureRect.new()
		claimed_rect.texture = UiTheme.load_tex("res://assets/reward_track/btn_claimed.webp")
		claimed_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		claimed_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		claimed_rect.custom_minimum_size = Vector2(146.0, 78.0)
		claimed_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		claimed_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(claimed_rect)
	elif available:
		var claim := Button.new()
		claim.text = "Забрать"
		claim.custom_minimum_size = Vector2(160.0, 78.0)
		claim.focus_mode = Control.FOCUS_NONE
		claim.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		claim.mouse_filter = Control.MOUSE_FILTER_PASS
		claim.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var gold_path := "res://assets/reward_track/btn_gold.webp"
		claim.add_theme_stylebox_override("normal", _make_texture_style(gold_path))
		claim.add_theme_stylebox_override("hover", _make_texture_style(gold_path, Color(1.06, 1.05, 1.02, 1.0)))
		claim.add_theme_stylebox_override("pressed", _make_texture_style(gold_path, Color(0.90, 0.86, 0.80, 1.0)))
		claim.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		if bold_font != null:
			claim.add_theme_font_override("font", bold_font)
		claim.add_theme_font_size_override("font_size", 26)
		claim.add_theme_color_override("font_color", Color(0.26, 0.14, 0.04, 1.0))
		claim.add_theme_color_override("font_hover_color", Color(0.26, 0.14, 0.04, 1.0))
		claim.add_theme_color_override("font_pressed_color", Color(0.26, 0.14, 0.04, 1.0))
		UiTheme.attach_press_juice(claim)
		claim.pressed.connect(_on_claim_pressed.bind(milestone))
		hbox.add_child(claim)
	else:
		var pill_path := "res://assets/reward_track/btn_gold.webp" if is_special else "res://assets/reward_track/btn_locked.webp"
		var locked_box := PanelContainer.new()
		locked_box.custom_minimum_size = Vector2(146.0, 74.0)
		locked_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		locked_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		locked_box.add_theme_stylebox_override("panel", _make_texture_style(pill_path))
		hbox.add_child(locked_box)

		var req_row := HBoxContainer.new()
		req_row.alignment = BoxContainer.ALIGNMENT_CENTER
		req_row.add_theme_constant_override("separation", 5)
		req_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		locked_box.add_child(req_row)

		var req_lbl := Label.new()
		req_lbl.text = str(stars_req)
		req_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		req_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if bold_font != null:
			req_lbl.add_theme_font_override("font", bold_font)
		UiTheme.style_label(req_lbl, 28, Color(0.28, 0.18, 0.09, 1.0))
		req_row.add_child(req_lbl)

		var req_star := UiTheme.make_icon_rect("star_full", 24)
		req_star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		req_row.add_child(req_star)

	return row


func _resolve_milestone_tier(milestone: Dictionary) -> String:
	if int(milestone.get("unlock_biome", 0)) > 0 or int(milestone.get("stars", 0)) >= 500:
		return "boss"
	if bool(milestone.get("is_super", false)):
		return "star"
	return "common"


func _build_milestone_reward_lines(milestone: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var raw := str(milestone.get("reward_text", "")).strip_edges()
	if raw == "":
		return lines
	for part in raw.split(","):
		var clean := part.strip_edges()
		if clean != "":
			lines.append(clean)
	if lines.is_empty():
		lines.append(raw)
	return lines


func _reset_track_scroll_drag() -> void:
	if _track_scroll == null or not is_instance_valid(_track_scroll):
		return
	var saved_v: int = _track_scroll.scroll_vertical
	_track_scroll.visible = false
	_track_scroll.visible = true
	_track_scroll.scroll_vertical = saved_v


func _on_claim_pressed(milestone: Dictionary) -> void:
	var claimed := GameManager.claim_track_reward(
		_biome_id,
		int(milestone.get("stars", 0)),
		int(milestone.get("silver", 0)),
		int(milestone.get("decor", 0)),
		str(milestone.get("booster_id", "")),
		int(milestone.get("booster_count", 0)),
		int(milestone.get("unlock_biome", 0)),
		str(milestone.get("rare_slot_pool", "")),
		str(milestone.get("unlock_creature", ""))
	)
	if not claimed:
		return
	_reset_track_scroll_drag()
	_refresh_track_modal()
	_refresh_hud()
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_reset_track_scroll_drag()
	var popup: CanvasLayer = DRAWER_OPEN_POPUP_SCRIPT.new()
	add_child(popup)
	var title_text := str(milestone.get("title", "Награда получена"))
	var reward_lines := _build_milestone_reward_lines(milestone)
	if not GameManager.last_claimed_rare_building.is_empty():
		var drop_key: String = str(GameManager.last_claimed_rare_building.get("key", ""))
		if RARE_BUILDING_NAMES.has(drop_key):
			var rare_name: String = str(RARE_BUILDING_NAMES[drop_key])
			var replaced := false
			for i in range(reward_lines.size()):
				if str(reward_lines[i]) == "Редкий сюрприз для лужайки":
					reward_lines[i] = rare_name
					replaced = true
					break
			if not replaced:
				reward_lines.insert(0, rare_name)
	var unlocked_creature: String = str(milestone.get("unlock_creature", ""))
	if not unlocked_creature.is_empty() and CREATURE_NAMES.has(unlocked_creature):
		var creature_line: String = "Новое существо: %s!" % str(CREATURE_NAMES[unlocked_creature])
		var replaced_creature := false
		for i in range(reward_lines.size()):
			if str(reward_lines[i]) == "Новое существо для лужайки":
				reward_lines[i] = creature_line
				replaced_creature = true
				break
		if not replaced_creature:
			reward_lines.insert(0, creature_line)
	var tier := _resolve_milestone_tier(milestone)
	var card_path: String = ""
	if not unlocked_creature.is_empty():
		card_path = "res://assets/meadow/creatures/card_%s.webp" % unlocked_creature
		if not ResourceLoader.exists(card_path) and unlocked_creature == "sonechka":
			var legacy_card_path: String = "res://assets/meadow/creatures/card_sapun.webp"
			if ResourceLoader.exists(legacy_card_path):
				card_path = legacy_card_path
	var on_popup_closed := func() -> void:
		_refresh_track_modal()
		_refresh_hud()
		_reset_track_scroll_drag()
		call_deferred("_reset_track_scroll_drag")
	popup.show_reward(title_text, reward_lines, tier, on_popup_closed, "", card_path)


func _build_shop_modal() -> void:
	var shell := UiTheme.make_modal_shell(self, "Усиления", 820)
	_shop_overlay = shell["overlay"] as Control
	var content := shell["content"] as VBoxContainer

	var silver_row := HBoxContainer.new()
	silver_row.alignment = BoxContainer.ALIGNMENT_CENTER
	silver_row.add_theme_constant_override("separation", 10)
	content.add_child(silver_row)
	silver_row.add_child(UiTheme.make_icon_rect("silver", 34))
	_shop_silver_label = Label.new()
	_shop_silver_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.style_label(_shop_silver_label, 38, UiTheme.COL_TEXT_DARK)
	silver_row.add_child(_shop_silver_label)

	_add_shop_row(content, "hammer", "Молоток", "Разбивает один камень на поле", 80)
	_add_shop_row(content, "glove", "Перчатка", "Меняет местами два элемента", 100)

	var close := Button.new()
	close.text = "Закрыть"
	close.custom_minimum_size = Vector2(380.0, 118.0)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(close, false, 32)
	close.pressed.connect(_close_shop_modal)
	content.add_child(close)

	_refresh_shop()


func _add_shop_row(parent: VBoxContainer, booster_id: String, title_text: String, description: String, price: int) -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.99, 0.95, 0.87, 1.0), Color(0.80, 0.70, 0.55, 1.0), 18, 3, 2, 20, 14))
	parent.add_child(row)

	var card_vbox := VBoxContainer.new()
	card_vbox.add_theme_constant_override("separation", 12)
	row.add_child(card_vbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	card_vbox.add_child(top_row)

	var icon_wrap := CenterContainer.new()
	icon_wrap.custom_minimum_size = Vector2(64.0, 64.0)
	icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(icon_wrap)
	icon_wrap.add_child(UiTheme.make_icon_rect(booster_id, 56))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 4)
	top_row.add_child(info)

	var title := Label.new()
	title.text = title_text
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(title, 32, UiTheme.COL_TEXT_DARK)
	info.add_child(title)

	var desc := Label.new()
	desc.text = description
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(desc, 24, Color(0.45, 0.34, 0.20))
	info.add_child(desc)

	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 14)
	card_vbox.add_child(bottom_row)

	var stock := Label.new()
	stock.text = "В наличии: %d" % GameManager.get_booster_count(booster_id)
	stock.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	stock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(stock, 26, UiTheme.COL_TEXT_DARK)
	bottom_row.add_child(stock)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_row.add_child(spacer)

	var buy := Button.new()
	buy.text = "Купить (%d сер.)" % price
	buy.custom_minimum_size = Vector2(390.0, 94.0)
	buy.focus_mode = Control.FOCUS_NONE
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.style_button(buy, true, 28)
	buy.pressed.connect(_buy_booster.bind(booster_id, price))
	bottom_row.add_child(buy)

	_shop_rows.append({ "id": booster_id, "price": price, "stock": stock, "buy": buy })


func _open_shop_modal() -> void:
	SettingsManager.vibrate_light()
	_refresh_shop()
	UiTheme.open_modal(_shop_overlay)


func _close_shop_modal() -> void:
	UiTheme.close_modal(_shop_overlay)


func _refresh_shop() -> void:
	if _shop_silver_label != null:
		_shop_silver_label.text = "Серебро: %d" % GameManager.silver
	for row in _shop_rows:
		var data: Dictionary = row
		var booster_id := str(data.get("id", ""))
		var price := int(data.get("price", 0))
		var stock := data.get("stock") as Label
		var buy := data.get("buy") as Button
		if stock != null:
			stock.text = "В наличии: %d" % GameManager.get_booster_count(booster_id)
		if buy != null:
			buy.disabled = GameManager.silver < price


func _buy_booster(booster_id: String, price: int) -> void:
	if GameManager.silver < price:
		return
	if GameManager.spend_silver(price):
		GameManager.add_booster(booster_id, 1)
		SettingsManager.vibrate_light()
		_refresh_shop()


func _on_back_to_biomes() -> void:
	SettingsManager.vibrate_light()
	UiTheme.transition_to_scene(get_tree(), BIOME_SELECT_PATH)


func _on_open_meadow() -> void:
	SettingsManager.vibrate_light()
	UiTheme.transition_to_scene(get_tree(), MEADOW_PATH)


func _on_level_pressed(level_id: int) -> void:
	if level_id < 1 or level_id > _level_count:
		return
	SettingsManager.vibrate_light()
	GameManager.selected_biome_id = _biome_id
	GameManager.selected_level_id = level_id
	UiTheme.transition_to_scene(get_tree(), GAMEPLAY_PATH)


func _on_currencies_changed(_silver: int, _decor: int) -> void:
	_refresh_hud()


func _on_booster_count_changed(_booster_id: String, _new_count: int) -> void:
	_refresh_hud()


func _on_biome_stars_changed(_biome_id: int, _total_stars: int) -> void:
	_refresh_hud()


func _on_biome_unlocked(_biome_id: int) -> void:
	_refresh_hud()
