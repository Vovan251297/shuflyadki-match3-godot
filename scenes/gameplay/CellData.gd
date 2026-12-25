class_name CellData
extends RefCounted
## Данные одной клетки игрового поля.

var is_active: bool = true
var floor_type: String = "none"
var floor_hp: int = 0
var entity_type: String = "empty"
var gem_color: int = -1
var booster_type: String = "none"
var obstacle_type: String = "none"
var obstacle_hp: int = 0
var obstacle_max_hp: int = 0
var is_movable: bool = true
var overlay_type: String = "none"
var overlay_hp: int = 0


func can_swap() -> bool:
	return is_active and is_movable and overlay_hp <= 0 and (
		entity_type == "gem" or entity_type == "booster"
	)


func can_fall() -> bool:
	return can_swap()


func can_match_gem() -> bool:
	return is_active and entity_type == "gem" and gem_color >= 0


func is_empty_playable() -> bool:
	return is_active and entity_type == "empty"


func clone() -> CellData:
	var copy := CellData.new()
	copy.is_active = is_active
	copy.floor_type = floor_type
	copy.floor_hp = floor_hp
	copy.entity_type = entity_type
	copy.gem_color = gem_color
	copy.booster_type = booster_type
	copy.obstacle_type = obstacle_type
	copy.obstacle_hp = obstacle_hp
	copy.obstacle_max_hp = obstacle_max_hp
	copy.is_movable = is_movable
	copy.overlay_type = overlay_type
	copy.overlay_hp = overlay_hp
	return copy
