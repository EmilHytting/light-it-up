extends CanvasLayer

@export_group("Colors")
@export var healthy_color: Color = Color(0.48, 0.95, 0.58, 1.0)
@export var warning_color: Color = Color(1.0, 0.82, 0.29, 1.0)
@export var danger_color: Color = Color(1.0, 0.39, 0.39, 1.0)
@export var stamina_color: Color = Color(0.27, 0.82, 0.96, 1.0)
@export var stamina_low_color: Color = Color(0.09, 0.55, 0.87, 1.0)
@export var active_slot_color: Color = Color(0.263, 0.651, 0.651, 1.0)
@export var inactive_slot_color: Color = Color(0.65, 0.65, 0.65, 1.0)
@export var hidden_slot_color: Color = Color(0.42, 0.42, 0.42, 0.55)

@export_group("Labels")
@export var fists_label := "1 Fists"
@export var pistol_label := "2 Pistol"
@export var empty_ammo_text := ""
@export var fists_icon: Texture2D

@export_group("Inventory")
@export var inventory_scene: PackedScene

var health_bar: ProgressBar
var health_label: Label
var stamina_bar: ProgressBar
var stamina_label: Label
var ammo_panel: Control
var ammo_label: Label
var money_label: Label
var equipped_slot: Control
var equipped_icon: TextureRect
var equipped_label: Label
var slot_1: Control
var slot_1_label: Label
var slot_2: Control
var slot_2_label: Label

var pickup_prompt_panel: Control
var pickup_prompt_label: Label

var crafting_slot: Control
var inventory_host: Control
var inventory_panel: InventoryPanel
var inventory_open := false

var _last_health := -1
var _last_max_health := -1
var _last_stamina := -1
var _last_max_stamina := -1
var _last_money := -2147483648
var _last_ammo_has_pistol := false
var _last_mag := -1
var _last_mag_size := -1
var _last_reserve := -1
var _last_slot_has_pistol := false
var _last_is_armed := false
var _equipped_weapon_item: Dictionary = {}
var _last_preview_item_id := "__unset__"
var _active_item_id := "fists"


func _ready() -> void:
	_cache_nodes()

	_report_missing_nodes()

	if health_bar != null:
		health_bar.show_percentage = false
	if stamina_bar != null:
		stamina_bar.show_percentage = false
	if health_label != null:
		health_label.visible = false
	if stamina_label != null:
		stamina_label.visible = false
	set_health(100, 100)
	set_stamina(100, 100)
	set_money(0)
	set_ammo(false, 0, 0, 0)
	set_slots(false, false)
	hide_pickup_prompt()
	_setup_inventory()


func set_health(current: int, maximum: int) -> void:
	if health_bar == null:
		return

	var safe_maximum := maxi(maximum, 1)
	var safe_current := clampi(current, 0, safe_maximum)
	if safe_current == _last_health and safe_maximum == _last_max_health:
		return

	_last_health = safe_current
	_last_max_health = safe_maximum

	health_bar.max_value = safe_maximum
	health_bar.value = safe_current
	var health_color := _get_health_color(safe_current, safe_maximum)
	_set_control_modulate_if_changed(health_bar, health_color)


func set_stamina(current: int, maximum: int) -> void:
	if stamina_bar == null and stamina_label == null:
		return

	var safe_maximum := maxi(maximum, 1)
	var safe_current := clampi(current, 0, safe_maximum)
	if safe_current == _last_stamina and safe_maximum == _last_max_stamina:
		return

	_last_stamina = safe_current
	_last_max_stamina = safe_maximum

	if stamina_bar != null:
		stamina_bar.max_value = safe_maximum
		stamina_bar.value = safe_current
		_set_control_modulate_if_changed(stamina_bar, _get_stamina_color(safe_current, safe_maximum))


func set_money(amount: int) -> void:
	if money_label == null:
		return

	if amount == _last_money:
		return

	_last_money = amount
	_set_label_text_if_changed(money_label, "$%s" % _format_number(amount))


func set_ammo(has_pistol: bool, mag: int, mag_size: int, reserve: int) -> void:
	if ammo_label == null:
		return

	var safe_mag := maxi(mag, 0)
	var safe_mag_size := maxi(mag_size, 0)
	var safe_reserve := maxi(reserve, 0)
	if has_pistol == _last_ammo_has_pistol and safe_mag == _last_mag and safe_mag_size == _last_mag_size and safe_reserve == _last_reserve:
		return

	_last_ammo_has_pistol = has_pistol
	_last_mag = safe_mag
	_last_mag_size = safe_mag_size
	_last_reserve = safe_reserve

	if ammo_panel != null:
		_set_visible_if_changed(ammo_panel, has_pistol)
	else:
		_set_visible_if_changed(ammo_label, has_pistol)

	if not has_pistol:
		_set_label_text_if_changed(ammo_label, empty_ammo_text)
		return

	_set_label_text_if_changed(ammo_label, "Mag: %d / %d  Reserve: %d" % [safe_mag, safe_mag_size, safe_reserve])


func set_slots(has_pistol: bool, is_armed: bool) -> void:
	if slot_1 == null or slot_1_label == null or slot_2 == null or slot_2_label == null:
		return

	_active_item_id = "pistol" if has_pistol and is_armed else "fists"

	if has_pistol == _last_slot_has_pistol and is_armed == _last_is_armed:
		_refresh_equipped_preview()
		return

	_last_slot_has_pistol = has_pistol
	_last_is_armed = is_armed

	_set_label_text_if_changed(slot_1_label, fists_label)
	_set_label_text_if_changed(slot_2_label, pistol_label)
	_set_visible_if_changed(slot_2, has_pistol)

	if not has_pistol:
		_set_control_modulate_if_changed(slot_1, active_slot_color)
		_set_control_modulate_if_changed(slot_2, hidden_slot_color)
		_refresh_equipped_preview()
		return

	_set_control_modulate_if_changed(slot_1, inactive_slot_color if is_armed else active_slot_color)
	_set_control_modulate_if_changed(slot_2, active_slot_color if is_armed else Color.WHITE)
	_refresh_equipped_preview()


func set_inventory_items(items: Array[Dictionary]) -> void:
	if inventory_panel != null:
		inventory_panel.set_inventory(items)


func set_equipment_items(items: Dictionary) -> void:
	if inventory_panel != null:
		inventory_panel.set_equipment(items)

	_equipped_weapon_item = items.get("weapon", {})
	_refresh_equipped_preview()


func show_pickup_prompt(text: String) -> void:
	if pickup_prompt_label != null:
		pickup_prompt_label.text = text

	if pickup_prompt_panel != null:
		pickup_prompt_panel.visible = true


func hide_pickup_prompt() -> void:
	if pickup_prompt_panel != null:
		pickup_prompt_panel.visible = false


func toggle_inventory() -> void:
	if inventory_panel == null:
		return

	inventory_panel.toggle()
	inventory_open = inventory_panel.visible
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if inventory_open else Input.MOUSE_MODE_CAPTURED)


func open_inventory() -> void:
	if inventory_panel == null:
		return

	inventory_panel.open()
	inventory_open = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func close_inventory() -> void:
	if inventory_panel == null:
		return

	inventory_panel.close()
	inventory_open = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func is_inventory_open() -> bool:
	return inventory_panel != null and inventory_panel.visible


func _on_crafting_slot_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		toggle_inventory()


func _on_inventory_closed() -> void:
	inventory_open = false


func _setup_inventory() -> void:
	if crafting_slot != null:
		crafting_slot.mouse_filter = Control.MOUSE_FILTER_STOP
		crafting_slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var crafting_callable := Callable(self, "_on_crafting_slot_gui_input")
		if not crafting_slot.gui_input.is_connected(crafting_callable):
			crafting_slot.gui_input.connect(crafting_callable)

	if inventory_panel == null and inventory_scene != null and inventory_host != null:
		var instance := inventory_scene.instantiate()
		if instance is InventoryPanel:
			inventory_panel = instance
			inventory_panel.name = "InventoryPanel"
			inventory_host.add_child(inventory_panel)
		else:
			push_error("inventory_scene skal have InventoryPanel som root.")
			return

	if inventory_panel != null:
		inventory_panel.visible = false
		inventory_open = false

		var closed_callable := Callable(self, "_on_inventory_closed")
		if not inventory_panel.closed.is_connected(closed_callable):
			inventory_panel.closed.connect(closed_callable)


func _cache_nodes() -> void:
	health_bar = _find_control([
		"Root/TopLeft/TopMargin/TopVBox/HealthBar",
		"TopLeftPanel/HealthBar",
		"HealthBar"
	]) as ProgressBar

	health_label = _find_label([
		"Root/TopLeft/TopMargin/TopVBox/HealthLabel",
		"TopLeftPanel/HealthBar/HealthLabel",
		"TopLeftPanel/HealthLabel",
		"HealthBar/HealthLabel",
		"HealthLabel"
	])

	stamina_bar = _find_control([
		"Root/TopLeft/TopMargin/TopVBox/StaminaBar",
		"TopLeftPanel/StaminaBar",
		"StaminaBar"
	]) as ProgressBar

	stamina_label = _find_label([
		"Root/TopLeft/TopMargin/TopVBox/StaminaLabel",
		"TopLeftPanel/StaminaBar/StaminaLabel",
		"TopLeftPanel/StaminaLabel",
		"StaminaBar/StaminaLabel",
		"StaminaLabel"
	])

	ammo_panel = _find_control([
		"BottomRightPanel/AmmoPanel",
		"AmmoPanel"
	])

	ammo_label = _find_label([
		"Root/TopLeft/TopMargin/TopVBox/MetaRow/AmmoLabel",
		"BottomRightPanel/AmmoPanel/AmmoLabel",
		"BottomRightPanel/AmmoLabel",
		"AmmoLabel"
	])

	money_label = _find_label([
		"Root/TopLeft/TopMargin/TopVBox/MetaRow/MoneyLabel",
		"TopLeftPanel/MoneyRow/WalletIcon/MoneyLabel",
		"TopLeftPanel/MoneyRow/MoneyLabel",
		"MoneyRow/WalletIcon/MoneyLabel",
		"MoneyLabel"
	])

	equipped_slot = _find_control([
		"TopLeftPanel/EquippedSlot",
		"TopLeftPanel/EqiupedSlot",
		"BottomLeftPanel/EquippedSlot",
		"BottomLeftPanel/EqiupedSlot",
		"EquippedSlot",
		"EqiupedSlot",
	])

	equipped_icon = _find_texture_rect([
		"TopLeftPanel/EquippedSlot/EquippedIcon",
		"TopLeftPanel/EqiupedSlot/EquippedIcon",
		"BottomLeftPanel/EquippedSlot/EquippedIcon",
		"BottomLeftPanel/EqiupedSlot/EquippedIcon",
		"EquippedSlot/EquippedIcon",
		"EqiupedSlot/EquippedIcon",
		"EquippedIcon"
	])

	equipped_label = _find_label([
		"TopLeftPanel/EquippedSlot/EquippedLabel",
		"TopLeftPanel/EqiupedSlot/EquippedLabel",
		"BottomLeftPanel/EquippedSlot/EquippedLabel",
		"BottomLeftPanel/EqiupedSlot/EquippedLabel",
		"EquippedSlot/EquippedLabel",
		"EqiupedSlot/EquippedLabel",
		"EquippedLabel"
	])

	slot_1 = _find_control([
		"Root/BottomRight/BottomMargin/BottomVBox/SlotRow/Slot1",
		"BottomRightPanel/Slot1",
		"Slot1"
	])

	slot_1_label = _find_label([
		"Root/BottomRight/BottomMargin/BottomVBox/SlotRow/Slot1/Slot1Margin/Slot1Label",
		"BottomRightPanel/Slot1/Label",
		"Slot1/Label",
		"Slot1Label"
	])

	slot_2 = _find_control([
		"Root/BottomRight/BottomMargin/BottomVBox/SlotRow/Slot2",
		"BottomRightPanel/Slot2",
		"Slot2"
	])

	slot_2_label = _find_label([
		"Root/BottomRight/BottomMargin/BottomVBox/SlotRow/Slot2/Slot2Margin/Slot2Label",
		"BottomRightPanel/Slot2/Label",
		"Slot2/Label",
		"Slot2Label"
	])

	pickup_prompt_panel = _find_control([
		"CenterPrompt/PickupPrompt/Panel",
		"PickupPrompt/Panel"
	])
	pickup_prompt_label = _find_label([
		"CenterPrompt/PickupPrompt/Panel/Label",
		"PickupPrompt/Panel/Label"
	])

	crafting_slot = _find_control([
		"BottomRightPanel/CraftingSlot",
		"Root/BottomRight/BottomMargin/BottomVBox/CraftingSlot"
	])

	inventory_host = _find_control([
		"CenterPrompt",
		"Root"
	])

	var existing_inventory := _find_control([
		"CenterPrompt/InventoryPanel",
		"Root/InventoryPanel",
		"InventoryPanel"
	])
	if existing_inventory is InventoryPanel:
		inventory_panel = existing_inventory


func _find_label(paths: Array[String]) -> Label:
	for path in paths:
		var node := get_node_or_null(path)
		if node is Label:
			return node
	return null


func _find_control(paths: Array[String]) -> Control:
	for path in paths:
		var node := get_node_or_null(path)
		if node is Control:
			return node
	return null


func _find_texture_rect(paths: Array[String]) -> TextureRect:
	for path in paths:
		var node := get_node_or_null(path)
		if node is TextureRect:
			return node
	return null


func _report_missing_nodes() -> void:
	var missing: Array[String] = []

	if health_bar == null:
		missing.append("HealthBar")
	if health_label == null:
		missing.append("HealthLabel")
	if ammo_label == null:
		missing.append("AmmoLabel")
	if money_label == null:
		missing.append("MoneyLabel")

	if missing.is_empty():
		return

	push_warning("PlayerHUD mangler noder: %s" % ", ".join(missing))


func _format_number(value: int) -> String:
	var is_negative := value < 0
	var digits := str(abs(value))
	var parts: Array[String] = []

	while digits.length() > 3:
		parts.insert(0, digits.substr(digits.length() - 3, 3))
		digits = digits.substr(0, digits.length() - 3)

	parts.insert(0, digits)

	var formatted := ",".join(parts)
	return "-%s" % formatted if is_negative else formatted


func _get_health_color(current: int, maximum: int) -> Color:
	var health_ratio := float(current) / float(maxi(maximum, 1))
	if health_ratio <= 0.3:
		return danger_color
	if health_ratio <= 0.6:
		return warning_color
	return healthy_color


func _get_stamina_color(current: int, maximum: int) -> Color:
	var stamina_ratio := float(current) / float(maxi(maximum, 1))
	if stamina_ratio <= 0.3:
		return stamina_low_color
	return stamina_color


func _set_label_text_if_changed(label: Label, value: String) -> void:
	if label == null:
		return
	if label.text != value:
		label.text = value


func _set_visible_if_changed(control: Control, value: bool) -> void:
	if control == null:
		return
	if control.visible != value:
		control.visible = value


func _set_control_modulate_if_changed(control: CanvasItem, value: Color) -> void:
	if control == null:
		return
	if control.modulate != value:
		control.modulate = value


func _set_font_color_if_changed(label: Label, value: Color) -> void:
	if label == null:
		return
	label.add_theme_color_override("font_color", value)


func _refresh_equipped_preview() -> void:
	var item_id := _active_item_id
	var item_texture := fists_icon
	var label_text := "Fists"

	if item_id == "pistol" and not _equipped_weapon_item.is_empty():
		item_texture = _equipped_weapon_item.get("texture", null) as Texture2D
		label_text = str(_equipped_weapon_item.get("id", "Pistol")).capitalize()

	if item_id == _last_preview_item_id and equipped_icon != null and equipped_icon.texture == item_texture:
		return

	_last_preview_item_id = item_id

	if equipped_slot != null:
		equipped_slot.visible = item_texture != null or item_id != ""

	if equipped_icon != null:
		equipped_icon.texture = item_texture
		equipped_icon.visible = item_texture != null

	if equipped_label != null:
		equipped_label.text = label_text if item_texture != null or item_id != "" else ""
		equipped_label.visible = item_texture != null or item_id != ""
