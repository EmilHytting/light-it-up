extends Control
class_name InventoryView

signal close_requested
signal character_requested
signal slot_pressed(index: int, item_id: String)
signal inventory_slot_dropped(from_index: int, to_index: int)
signal equipment_to_inventory_dropped(slot_name: String, to_index: int)

@export var slot_scene: PackedScene
@export_range(1, 64, 1) var slot_count := 15
@export_range(1, 12, 1) var columns := 5
@export_group("Status Colors")
@export var health_status_color: Color = Color(0.48, 0.95, 0.58, 1.0)
@export var stamina_status_color: Color = Color(0.27, 0.82, 0.96, 1.0)
@export var food_status_color: Color = Color(0.97, 0.72, 0.28, 1.0)
@export var water_status_color: Color = Color(0.39, 0.71, 1.0, 1.0)

@onready var title_label: Label = _find_label([
	"PanelContainer/MarginContainer/VBoxContainer/HeaderRow/TitleBadge/TitleMargin/TitleLabel",
	"HeaderRow/TitleBadge/TitleMargin/TitleLabel",
	"TitleBadge/TitleMargin/TitleLabel",
	"PanelContainer/MarginContainer/VBoxContainer/HeaderRow/TitelLabel",
	"HeaderRow/TitelLabel",
	"TitelLabel",
	"TitleLabel"
], [
	"TitleLabel",
	"TitelLabel"
])
@onready var grid: GridContainer = _find_grid([
	"PanelContainer/MarginContainer/VBoxContainer/GridContainer",
	"GridContainer"
], [
	"GridContainer"
])
@onready var health_status_bar: ProgressBar = _find_progress_bar([
	"StatusPanel/HealthBar",
	"PanelContainer/MarginContainer/VBoxContainer/StatusPanel/HealthBar",
	"HealthBar"
], [
	"HealthBar"
])
@onready var health_status_label: Label = _find_label([
	"StatusPanel/HealthValue",
	"StatusPanel/HealthLabel",
	"PanelContainer/MarginContainer/VBoxContainer/StatusPanel/HealthValue",
	"PanelContainer/MarginContainer/VBoxContainer/StatusPanel/HealthLabel",
	"HealthValue",
	"HealthLabel"
], [
	"HealthValue",
	"HealthLabel"
])
@onready var stamina_status_bar: ProgressBar = _find_progress_bar([
	"StatusPanel/StaminaBar",
	"PanelContainer/MarginContainer/VBoxContainer/StatusPanel/StaminaBar",
	"StaminaBar"
], [
	"StaminaBar"
])
@onready var stamina_status_label: Label = _find_label([
	"StatusPanel/StaminaValue",
	"StatusPanel/StaminaLabel",
	"PanelContainer/MarginContainer/VBoxContainer/StatusPanel/StaminaValue",
	"PanelContainer/MarginContainer/VBoxContainer/StatusPanel/StaminaLabel",
	"StaminaValue",
	"StaminaLabel"
], [
	"StaminaValue",
	"StaminaLabel"
])
@onready var food_status_bar: ProgressBar = _find_progress_bar([
	"StatusPanel/FoodBar",
	"PanelContainer/MarginContainer/VBoxContainer/StatusPanel/FoodBar",
	"FoodBar"
], [
	"FoodBar",
	"HungerBar"
])
@onready var food_status_label: Label = _find_label([
	"StatusPanel/FoodValue",
	"StatusPanel/FoodLabel",
	"PanelContainer/MarginContainer/VBoxContainer/StatusPanel/FoodValue",
	"PanelContainer/MarginContainer/VBoxContainer/StatusPanel/FoodLabel",
	"FoodValue",
	"FoodLabel"
], [
	"FoodValue",
	"FoodLabel",
	"HungerValue",
	"HungerLabel"
])
@onready var water_status_bar: ProgressBar = _find_progress_bar([
	"StatusPanel/WaterBar",
	"PanelContainer/MarginContainer/VBoxContainer/StatusPanel/WaterBar",
	"WaterBar"
], [
	"WaterBar",
	"HydrationBar"
])
@onready var water_status_label: Label = _find_label([
	"StatusPanel/WaterValue",
	"StatusPanel/WaterLabel",
	"PanelContainer/MarginContainer/VBoxContainer/StatusPanel/WaterValue",
	"PanelContainer/MarginContainer/VBoxContainer/StatusPanel/WaterLabel",
	"WaterValue",
	"WaterLabel"
], [
	"WaterValue",
	"WaterLabel",
	"HydrationValue",
	"HydrationLabel"
])
@onready var close_button: Button = _find_button([
	"Close/MenuBadge/MenuButton",
	"MenuBadge/MenuButton",
	"PanelContainer/MarginContainer/VBoxContainer/HeaderRow/MenuButton",
	"HeaderRow/MenuButton",
	"MenuButton"
], [
	"MenuButton"
])
@onready var character_button: Button = _find_button([
	"PanelContainer/MarginContainer/VBoxContainer/HeaderRow/CharacterButton",
	"HeaderRow/CharacterButton",
	"CharacterButton",
	"CharacterToggleButton",
	"CharacterSectionButton",
	"MenuContainer/CharacterButton",
	"Header/CharacterButton"
], [
	"CharacterButton",
	"CharacterToggleButton",
	"CharacterSectionButton"
])

var _slots: Array[InventorySlot] = []


func _ready() -> void:
	if grid == null:
		push_error("GridContainer blev ikke fundet paa Inventory/GridContainer")
		return

	grid.columns = columns

	var close_callable := Callable(self, "_on_close_pressed")
	if close_button != null and not close_button.pressed.is_connected(close_callable):
		close_button.pressed.connect(close_callable)

	var character_callable := Callable(self, "_on_character_pressed")
	if character_button != null and not character_button.pressed.is_connected(character_callable):
		character_button.pressed.connect(character_callable)

	_rebuild_slots()
	_configure_status_bar(health_status_bar)
	_configure_status_bar(stamina_status_bar)
	_configure_status_bar(food_status_bar)
	_configure_status_bar(water_status_bar)


func set_inventory(items: Array[Dictionary]) -> void:
	if _slots.size() != slot_count:
		_rebuild_slots()

	for i in range(_slots.size()):
		var slot := _slots[i]
		slot.set_drag_context("inventory", i)

		if i < items.size():
			var item := items[i]
			if item.is_empty():
				slot.clear_slot()
			else:
				slot.set_item(
					item.get("texture", null),
					str(item.get("id", "")),
					int(item.get("quantity", 1))
				)
		else:
			slot.clear_slot()


func get_slot(index: int) -> InventorySlot:
	if index < 0 or index >= _slots.size():
		return null
	return _slots[index]


func set_status_values(health: int, max_health: int, stamina: int, max_stamina: int, food: int, max_food: int, water: int, max_water: int) -> void:
	_update_status_widget(health_status_bar, health_status_label, "Health", health, max_health, health_status_color)
	_update_status_widget(stamina_status_bar, stamina_status_label, "Stamina", stamina, max_stamina, stamina_status_color)
	_update_status_widget(food_status_bar, food_status_label, "Hunger", food, max_food, food_status_color)
	_update_status_widget(water_status_bar, water_status_label, "Hydration", water, max_water, water_status_color)


func _rebuild_slots() -> void:
	if grid == null:
		return

	for child in grid.get_children():
		child.queue_free()

	_slots.clear()

	for i in range(slot_count):
		var slot := _instantiate_slot()
		if slot == null:
			continue

		grid.add_child(slot)
		slot.set_drag_context("inventory", i)
		slot.pressed.connect(Callable(self, "_on_slot_pressed").bind(i))
		slot.drop_received.connect(Callable(self, "_on_slot_drop_received").bind(i))
		_slots.append(slot)


func _instantiate_slot() -> InventorySlot:
	if slot_scene != null:
		var instance := slot_scene.instantiate()
		if instance is InventorySlot:
			return instance

	var fallback := InventorySlot.new()
	var fallback_icon := TextureRect.new()
	fallback_icon.name = "Icon"
	fallback_icon.anchor_right = 1.0
	fallback_icon.anchor_bottom = 1.0
	fallback_icon.offset_left = 8.0
	fallback_icon.offset_top = 8.0
	fallback_icon.offset_right = -8.0
	fallback_icon.offset_bottom = -20.0
	fallback_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fallback_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fallback.add_child(fallback_icon)

	var fallback_label := Label.new()
	fallback_label.name = "QuantityLabel"
	fallback_label.anchor_left = 1.0
	fallback_label.anchor_top = 1.0
	fallback_label.anchor_right = 1.0
	fallback_label.anchor_bottom = 1.0
	fallback_label.offset_left = -32.0
	fallback_label.offset_top = -20.0
	fallback_label.offset_right = -8.0
	fallback_label.offset_bottom = -4.0
	fallback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fallback_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	fallback.add_child(fallback_label)

	fallback.custom_minimum_size = Vector2(96.0, 96.0)
	return fallback


func _on_close_pressed() -> void:
	close_requested.emit()


func _on_character_pressed() -> void:
	character_requested.emit()


func _on_slot_pressed(slot: InventorySlot, index: int) -> void:
	slot_pressed.emit(index, slot.item_id)


func _on_slot_drop_received(_slot: InventorySlot, data: Dictionary, to_index: int) -> void:
	var source_kind := str(data.get("source_kind", ""))

	if source_kind == "inventory":
		var from_index := int(data.get("source_key", -1))
		if from_index >= 0 and from_index != to_index:
			inventory_slot_dropped.emit(from_index, to_index)
	elif source_kind == "equipment":
		var slot_name := str(data.get("source_key", ""))
		if slot_name != "":
			equipment_to_inventory_dropped.emit(slot_name, to_index)


func _configure_status_bar(bar: ProgressBar) -> void:
	if bar == null:
		return

	bar.show_percentage = false


func _update_status_widget(bar: ProgressBar, label: Label, label_name: String, current: int, maximum: int, color: Color) -> void:
	var safe_maximum := maxi(maximum, 1)
	var safe_current := clampi(current, 0, safe_maximum)
	var percentage := int(round((float(safe_current) / float(safe_maximum)) * 100.0))

	if bar != null:
		bar.max_value = safe_maximum
		bar.value = safe_current
		if bar.modulate != color:
			bar.modulate = color

	if label != null:
		label.text = "%s  %d%%" % [label_name, percentage]
		label.add_theme_color_override("font_color", color)


func _find_button(paths: Array[String], names: Array[String] = []) -> Button:
	for path in paths:
		var node := get_node_or_null(path)
		if node is Button:
			return node
	for name in names:
		var found := find_child(name, true, false)
		if found is Button:
			return found
	return null


func _find_label(paths: Array[String], names: Array[String] = []) -> Label:
	for path in paths:
		var node := get_node_or_null(path)
		if node is Label:
			return node
	for name in names:
		var found := find_child(name, true, false)
		if found is Label:
			return found
	return null


func _find_grid(paths: Array[String], names: Array[String] = []) -> GridContainer:
	for path in paths:
		var node := get_node_or_null(path)
		if node is GridContainer:
			return node
	for name in names:
		var found := find_child(name, true, false)
		if found is GridContainer:
			return found
	return null


func _find_progress_bar(paths: Array[String], names: Array[String] = []) -> ProgressBar:
	for path in paths:
		var node := get_node_or_null(path)
		if node is ProgressBar:
			return node
	for name in names:
		var found := find_child(name, true, false)
		if found is ProgressBar:
			return found
	return null
