extends Control
class_name InventoryPanel

signal closed
signal slot_pressed(index: int, item_id: String)
signal equipment_slot_pressed(slot_name: String, item_id: String)
signal inventory_slot_dropped(from_index: int, to_index: int)
signal inventory_to_equipment_dropped(from_index: int, slot_name: String)
signal equipment_to_inventory_dropped(slot_name: String, to_index: int)

@onready var inventory: InventoryView = _find_inventory([
	"Inventory",
	"InventoryPanel"
])
@onready var character_section: CharacterSection = get_node_or_null("CharacterSection")


func _ready() -> void:
	if inventory == null:
		push_error("InventoryPanel: Inventory child blev ikke fundet eller mangler inventory.gd script.")
	else:
		var close_callable := Callable(self, "_on_inventory_close_requested")
		if not inventory.close_requested.is_connected(close_callable):
			inventory.close_requested.connect(close_callable)

		var character_callable := Callable(self, "_on_character_requested")
		if not inventory.character_requested.is_connected(character_callable):
			inventory.character_requested.connect(character_callable)

		var slot_callable := Callable(self, "_on_slot_pressed")
		if not inventory.slot_pressed.is_connected(slot_callable):
			inventory.slot_pressed.connect(slot_callable)

		var inventory_drop_callable := Callable(self, "_on_inventory_slot_dropped")
		if not inventory.inventory_slot_dropped.is_connected(inventory_drop_callable):
			inventory.inventory_slot_dropped.connect(inventory_drop_callable)

		var equipment_to_inventory_callable := Callable(self, "_on_equipment_to_inventory_dropped")
		if not inventory.equipment_to_inventory_dropped.is_connected(equipment_to_inventory_callable):
			inventory.equipment_to_inventory_dropped.connect(equipment_to_inventory_callable)

	if character_section != null:
		var equipment_pressed_callable := Callable(self, "_on_equipment_slot_pressed")
		if not character_section.equipment_slot_pressed.is_connected(equipment_pressed_callable):
			character_section.equipment_slot_pressed.connect(equipment_pressed_callable)

		var equipment_dropped_callable := Callable(self, "_on_equipment_slot_dropped")
		if not character_section.equipment_slot_dropped.is_connected(equipment_dropped_callable):
			character_section.equipment_slot_dropped.connect(equipment_dropped_callable)

	hide()


func open() -> void:
	show()


func close() -> void:
	if character_section != null:
		character_section.hide_section()
	hide()
	closed.emit()


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func set_inventory(items: Array[Dictionary]) -> void:
	if inventory != null:
		inventory.set_inventory(items)


func set_equipment(items: Dictionary) -> void:
	if character_section != null:
		character_section.set_equipment(items)


func set_status_values(health: int, max_health: int, stamina: int, max_stamina: int, food: int, max_food: int, water: int, max_water: int) -> void:
	if inventory != null and inventory.has_method("set_status_values"):
		inventory.set_status_values(health, max_health, stamina, max_stamina, food, max_food, water, max_water)


func get_slot(index: int) -> InventorySlot:
	if inventory == null:
		return null
	return inventory.get_slot(index)


func _on_inventory_close_requested() -> void:
	close()


func _on_character_requested() -> void:
	if character_section != null:
		character_section.toggle_section()


func _on_slot_pressed(index: int, item_id: String) -> void:
	slot_pressed.emit(index, item_id)


func _on_inventory_slot_dropped(from_index: int, to_index: int) -> void:
	inventory_slot_dropped.emit(from_index, to_index)


func _on_equipment_to_inventory_dropped(slot_name: String, to_index: int) -> void:
	equipment_to_inventory_dropped.emit(slot_name, to_index)


func _on_equipment_slot_pressed(slot_name: String, item_id: String) -> void:
	equipment_slot_pressed.emit(slot_name, item_id)


func _on_equipment_slot_dropped(slot_name: String, data: Dictionary) -> void:
	var source_kind := str(data.get("source_kind", ""))

	if source_kind == "inventory":
		var from_index := int(data.get("source_key", -1))
		if from_index >= 0:
			inventory_to_equipment_dropped.emit(from_index, slot_name)


func _find_inventory(paths: Array[String]) -> InventoryView:
	for path in paths:
		var node := get_node_or_null(path)
		if node is InventoryView:
			return node
	return null
