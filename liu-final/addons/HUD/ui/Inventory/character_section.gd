extends Control
class_name CharacterSection

signal equipment_slot_pressed(slot_name: String, item_id: String)
signal equipment_slot_dropped(slot_name: String, data: Dictionary)

@export var hint_color: Color = Color(0.55, 0.6, 0.68, 0.72)
@export var start_hidden: bool = true
@export var fist_icon: Texture2D
@export var fist_item_id: String = "fists"

@onready var weapon_slot: InventorySlot = _find_slot([
	"WeaponRow/WeaponSlot",
	"PanelContainer/WeaponRow/WeaponText/WeaponSlot",
	"PanelContainer/WeaponRow/WeaponSlot",
	"PanelContainer/MarginContainer/VBoxContainer/WeaponRow/WeaponSlot",
	"PanelContainer/MarginContainer/VBoxContainer/HolsterRow/HolsterSlot"
])
@onready var fist_slot: InventorySlot = _find_slot([
	"FistRow/FistsSlot",
	"FistRow/FistSlot",
	"FistsRow/FistsSlot",
	"FistsRow/FistSlot",
	"FistsRow/FistText/FistSlot",
	"FistRow/FistText/FistSlot",
	"PanelContainer/FistsRow/FistText/FistSlot",
	"PanelContainer/FistRow/FistText/FistSlot",
	"PanelContainer/FistRow/FistSlot",
	"PanelContainer/MarginContainer/VBoxContainer/FistRow/FistSlot"
])
@onready var head_slot: InventorySlot = _find_slot([
	"HeadRow/HeadSlot",
	"PanelContainer/HeadRow/HeadSlot",
	"PanelContainer/MarginContainer/VBoxContainer/HeadRow/HeadSlot"
])
@onready var body_slot: InventorySlot = _find_slot([
	"BodyRow/BodySlot",
	"PanelContainer/BodyRow/BodySlot",
	"PanelContainer/MarginContainer/VBoxContainer/BodyRow/BodySlot"
])
@onready var legs_slot: InventorySlot = _find_slot([
	"LegsRow/LegsSlot",
	"PanelContainer/LegsRow/LegsSlot",
	"PanelContainer/MarginContainer/VBoxContainer/LegsRow/LegsSlot"
])
@onready var feet_slot: InventorySlot = _find_slot([
	"FeetRow/FeetSlot",
	"PanelContainer/FeetRow/FeetSlot",
	"PanelContainer/MarginContainer/VBoxContainer/FeetRow/FeetSlot"
])
@onready var weapon_hint: Label = _find_label([
	"WeaponRow/WeaponSlot/WeaponHint",
	"PanelContainer/WeaponRow/WeaponText/WeaponSlot/WeaponHint",
	"PanelContainer/WeaponRow/WeaponSlot/WeaponHint",
	"PanelContainer/MarginContainer/VBoxContainer/WeaponRow/WeaponSlot/WeaponHint",
	"PanelContainer/MarginContainer/VBoxContainer/HolsterRow/HolsterSlot/HolsterHint"
])
@onready var fist_hint: Label = _find_label([
	"FistRow/FistsSlot/WeaponHint",
	"FistRow/FistsSlot/FistHint",
	"FistRow/FistSlot/WeaponHint",
	"FistRow/FistSlot/FistHint",
	"FistsRow/FistsSlot/WeaponHint",
	"FistsRow/FistsSlot/FistHint",
	"FistsRow/FistSlot/WeaponHint",
	"FistsRow/FistSlot/FistHint",
	"FistsRow/FistText/FistSlot/WeaponHint",
	"FistsRow/FistText/FistSlot/FistHint",
	"FistRow/FistText/FistSlot/WeaponHint",
	"FistRow/FistText/FistSlot/FistHint",
	"PanelContainer/FistsRow/FistText/FistSlot/WeaponHint",
	"PanelContainer/FistsRow/FistText/FistSlot/FistHint",
	"PanelContainer/FistRow/FistText/FistSlot/WeaponHint",
	"PanelContainer/FistRow/FistText/FistSlot/FistHint",
	"PanelContainer/FistRow/FistSlot/WeaponHint",
	"PanelContainer/FistRow/FistSlot/FistHint",
	"PanelContainer/MarginContainer/VBoxContainer/FistRow/FistSlot/WeaponHint",
	"PanelContainer/MarginContainer/VBoxContainer/FistRow/FistSlot/FistHint"
])

var _slots: Dictionary = {}


func _ready() -> void:
	if weapon_slot == null:
		push_error("CharacterSection: WeaponSlot blev ikke fundet eller mangler InventorySlot-script.")

	if fist_slot == null:
		push_warning("CharacterSection: FistSlot blev ikke fundet eller mangler InventorySlot-script.")

	_slots = {
		"weapon": weapon_slot,
		"head": head_slot,
		"body": body_slot,
		"legs": legs_slot,
		"feet": feet_slot
	}
	_set_non_slot_controls_to_ignore(self)

	for slot_name in _slots.keys():
		var slot: InventorySlot = _slots[slot_name]
		if slot == null:
			continue

		slot.set_drag_context("equipment", slot_name)

		var pressed_callable := Callable(self, "_on_slot_pressed").bind(slot_name)
		if not slot.pressed.is_connected(pressed_callable):
			slot.pressed.connect(pressed_callable)

		var dropped_callable := Callable(self, "_on_slot_dropped").bind(slot_name)
		if not slot.drop_received.is_connected(dropped_callable):
			slot.drop_received.connect(dropped_callable)

	_setup_hints()
	_update_fist_slot()
	hide_section() if start_hidden else show_section()


func set_equipment(items: Dictionary) -> void:
	for slot_name in _slots.keys():
		var slot: InventorySlot = _slots[slot_name]
		var item: Dictionary = items.get(slot_name, {})

		if slot == null:
			continue

		slot.set_drag_context("equipment", slot_name)

		if item.is_empty():
			slot.clear_slot()
		else:
			slot.set_item(
				item.get("texture", null),
				str(item.get("id", "")),
				int(item.get("quantity", 1))
			)

	_update_hints()
	_update_fist_slot()


func _on_slot_pressed(slot: InventorySlot, slot_name: String) -> void:
	equipment_slot_pressed.emit(slot_name, slot.item_id)


func _on_slot_dropped(_slot: InventorySlot, data: Dictionary, slot_name: String) -> void:
	equipment_slot_dropped.emit(slot_name, data)


func _setup_hints() -> void:
	if weapon_hint != null:
		weapon_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		weapon_hint.add_theme_color_override("font_color", hint_color)
		weapon_hint.visible = weapon_slot == null or weapon_slot.is_empty()

	if fist_hint != null:
		fist_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fist_hint.add_theme_color_override("font_color", hint_color)
		fist_hint.visible = true


func _update_hints() -> void:
	if weapon_hint != null and weapon_slot != null:
		weapon_hint.visible = weapon_slot.is_empty()

	if fist_hint != null:
		fist_hint.visible = fist_slot == null or fist_slot.is_empty()


func _update_fist_slot() -> void:
	if fist_slot == null:
		return

	fist_slot.set_drag_context("default", fist_item_id)
	fist_slot.set_item(fist_icon, fist_item_id, 1)


func show_section() -> void:
	show()
	_set_slot_interaction(true)


func hide_section() -> void:
	hide()
	_set_slot_interaction(false)


func toggle_section() -> void:
	if visible:
		hide_section()
	else:
		show_section()


func _set_slot_interaction(enabled: bool) -> void:
	for slot in _slots.values():
		if slot == null:
			continue
		slot.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE

	if fist_slot != null:
		fist_slot.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE


func _set_non_slot_controls_to_ignore(node: Node) -> void:
	for child in node.get_children():
		if child is InventorySlot:
			continue

		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE

		_set_non_slot_controls_to_ignore(child)


func _find_slot(paths: Array[String]) -> InventorySlot:
	for path in paths:
		var node := get_node_or_null(path)
		if node is InventorySlot:
			return node
	return null


func _find_label(paths: Array[String]) -> Label:
	for path in paths:
		var node := get_node_or_null(path)
		if node is Label:
			return node
	return null
