extends Node
class_name InventoryComponent

signal inventory_changed(items: Array[Dictionary])
signal equipment_changed(items: Dictionary)
signal money_changed(amount: int)
signal reserve_ammo_changed(amount: int)

@export var pistol_icon: Texture2D
@export var pistol_ammo_icon: Texture2D
@export var start_money: int = 0
@export var pistol_start_reserve_ammo: int = 17

var inventory: Array[Dictionary] = []
var equipped_items := {
	"weapon": "",
	"head": "",
	"body": "",
	"legs": "",
	"feet": ""
}

var money: int = 0
var pistol_reserve_ammo: int = 0


func _ready() -> void:
	money = start_money
	pistol_reserve_ammo = pistol_start_reserve_ammo
	_emit_all()


func _get_item_data(item_id: String) -> Dictionary:
	match item_id:
		"pistol":
			return {
				"id": "pistol",
				"name": "Glock 17",
				"stackable": false,
				"equip_slot": "weapon",
				"texture": pistol_icon
			}
		"pistol_ammo":
			return {
				"id": "pistol_ammo",
				"name": "9mm Ammo",
				"stackable": true,
				"texture": pistol_ammo_icon
			}
		_:
			return {}


func add_item_to_inventory(item_id: String, amount: int = 1) -> void:
	if amount <= 0:
		return

	var item_data := _get_item_data(item_id)
	if item_data.is_empty():
		return

	if bool(item_data.get("stackable", false)):
		for i in range(inventory.size()):
			var item := inventory[i]
			if str(item.get("id", "")) == item_id:
				item["quantity"] = int(item.get("quantity", 0)) + amount
				inventory[i] = item
				_emit_inventory()
				return

		inventory.append({
			"id": item_id,
			"quantity": amount
		})
		_emit_inventory()
		return

	for _i in range(amount):
		inventory.append({
			"id": item_id,
			"quantity": 1
		})

	_emit_inventory()


func has_item(item_id: String) -> bool:
	for item in inventory:
		if str(item.get("id", "")) == item_id:
			return true
	return false


func equip_item(item_id: String) -> void:
	if not has_item(item_id):
		return

	var item_data := _get_item_data(item_id)
	var equip_slot := str(item_data.get("equip_slot", ""))
	if equip_slot == "":
		return

	equipped_items[equip_slot] = item_id
	_emit_equipment()
	_emit_inventory()


func equip_inventory_item(from_visible_index: int, slot_name: String) -> void:
	slot_name = _normalize_equipment_slot_name(slot_name)

	var raw_index := _get_raw_inventory_index(from_visible_index)
	if raw_index == -1:
		return

	var item_id := str(inventory[raw_index].get("id", ""))
	var item_data := _get_item_data(item_id)
	if str(item_data.get("equip_slot", "")) != slot_name:
		return

	equipped_items[slot_name] = item_id
	_emit_equipment()
	_emit_inventory()


func unequip_slot(slot_name: String) -> void:
	slot_name = _normalize_equipment_slot_name(slot_name)

	if not equipped_items.has(slot_name):
		return

	equipped_items[slot_name] = ""
	_emit_equipment()
	_emit_inventory()


func unequip_to_inventory(slot_name: String, _to_visible_index: int = -1) -> void:
	unequip_slot(slot_name)


func move_inventory_item(from_visible_index: int, to_visible_index: int) -> void:
	if from_visible_index == to_visible_index:
		return

	var raw_from := _get_raw_inventory_index(from_visible_index)
	if raw_from == -1:
		return

	var moved_item := inventory[raw_from]
	inventory.remove_at(raw_from)

	var visible_after_remove := _get_visible_inventory_index_map()
	if to_visible_index >= visible_after_remove.size():
		inventory.append(moved_item)
	else:
		var raw_to := visible_after_remove[to_visible_index]
		inventory.insert(raw_to, moved_item)

	_emit_inventory()


func get_holster_item_id() -> String:
	return str(equipped_items.get("weapon", ""))


func get_equipped_weapon_id() -> String:
	return get_holster_item_id()


func has_holstered_pistol() -> bool:
	return get_holster_item_id() == "pistol"


func has_equipped_pistol() -> bool:
	return has_holstered_pistol()


func add_money(amount: int) -> void:
	if amount <= 0:
		return

	money += amount
	money_changed.emit(money)


func spend_money(amount: int) -> bool:
	if amount <= 0:
		return true

	if money < amount:
		return false

	money -= amount
	money_changed.emit(money)
	return true


func get_money() -> int:
	return money


func add_pistol_reserve_ammo(amount: int) -> int:
	if amount <= 0:
		return 0

	pistol_reserve_ammo += amount
	reserve_ammo_changed.emit(pistol_reserve_ammo)
	return amount


func get_pistol_reserve_ammo() -> int:
	return pistol_reserve_ammo


func ensure_start_pistol_ammo() -> void:
	pistol_reserve_ammo = max(pistol_reserve_ammo, pistol_start_reserve_ammo)
	reserve_ammo_changed.emit(pistol_reserve_ammo)


func consume_pistol_reserve_for_reload(amount: int) -> void:
	pistol_reserve_ammo = max(pistol_reserve_ammo - amount, 0)
	reserve_ammo_changed.emit(pistol_reserve_ammo)


func build_inventory_ui_data() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var hidden_equipped_counts := _build_hidden_equipped_counts()

	for item in inventory:
		var item_id := str(item.get("id", ""))
		var quantity := int(item.get("quantity", 1))
		var item_data := _get_item_data(item_id)
		var is_stackable := bool(item_data.get("stackable", false))

		if not is_stackable:
			var hidden_count := int(hidden_equipped_counts.get(item_id, 0))
			if hidden_count > 0:
				hidden_equipped_counts[item_id] = hidden_count - 1
				continue

		result.append({
			"id": item_id,
			"quantity": quantity,
			"texture": item_data.get("texture", null)
		})

	return result


func build_equipment_ui_data() -> Dictionary:
	var result: Dictionary = {}

	for slot_name in equipped_items.keys():
		var item_id := str(equipped_items.get(slot_name, ""))

		if item_id == "":
			result[slot_name] = {}
			continue

		var item_data := _get_item_data(item_id)
		result[slot_name] = {
			"id": item_id,
			"quantity": 1,
			"texture": item_data.get("texture", null)
		}

	return result


func _get_visible_inventory_index_map() -> Array[int]:
	var result: Array[int] = []
	var hidden_equipped_counts := _build_hidden_equipped_counts()

	for i in range(inventory.size()):
		var item := inventory[i]
		var item_id := str(item.get("id", ""))
		var item_data := _get_item_data(item_id)
		var is_stackable := bool(item_data.get("stackable", false))

		if not is_stackable:
			var hidden_count := int(hidden_equipped_counts.get(item_id, 0))
			if hidden_count > 0:
				hidden_equipped_counts[item_id] = hidden_count - 1
				continue

		result.append(i)

	return result


func _get_raw_inventory_index(visible_index: int) -> int:
	var visible_map := _get_visible_inventory_index_map()
	if visible_index < 0 or visible_index >= visible_map.size():
		return -1
	return visible_map[visible_index]


func _build_hidden_equipped_counts() -> Dictionary:
	var hidden_equipped_counts: Dictionary = {}

	for slot_name in equipped_items.keys():
		var equipped_id := str(equipped_items.get(slot_name, ""))
		if equipped_id != "":
			hidden_equipped_counts[equipped_id] = int(hidden_equipped_counts.get(equipped_id, 0)) + 1

	return hidden_equipped_counts


func _normalize_equipment_slot_name(slot_name: String) -> String:
	if slot_name == "holster":
		return "weapon"
	return slot_name


func _emit_inventory() -> void:
	inventory_changed.emit(build_inventory_ui_data())


func _emit_equipment() -> void:
	equipment_changed.emit(build_equipment_ui_data())


func _emit_all() -> void:
	_emit_inventory()
	_emit_equipment()
	money_changed.emit(money)
	reserve_ammo_changed.emit(pistol_reserve_ammo)
