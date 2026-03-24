extends PanelContainer
class_name InventorySlot

signal pressed(slot: InventorySlot)
signal drop_received(slot: InventorySlot, data: Dictionary)

@export var empty_text := ""

@onready var icon: TextureRect = $Icon
@onready var quantity_label: Label = $QuantityLabel

var item_id := ""
var quantity := 0
var _source_kind := ""
var _source_key = null
var _mouse_down := false
var _drag_started := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quantity_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clear_slot()


func set_drag_context(source_kind: String, source_key) -> void:
	_source_kind = source_kind
	_source_key = source_key


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_mouse_down = true
			_drag_started = false
		else:
			if _mouse_down and not _drag_started:
				pressed.emit(self)
			_mouse_down = false


func _get_drag_data(_at_position: Vector2) -> Variant:
	if is_empty():
		return null

	_drag_started = true

	var preview := Control.new()
	preview.custom_minimum_size = Vector2(72, 72)

	var preview_icon := TextureRect.new()
	preview_icon.texture = icon.texture
	preview_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_icon.anchor_right = 1.0
	preview_icon.anchor_bottom = 1.0
	preview_icon.offset_left = 8
	preview_icon.offset_top = 8
	preview_icon.offset_right = -8
	preview_icon.offset_bottom = -8
	preview.add_child(preview_icon)

	set_drag_preview(preview)

	return {
		"item_id": item_id,
		"quantity": quantity,
		"source_kind": _source_kind,
		"source_key": _source_key
	}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY:
		return false

	var drag_data := data as Dictionary
	if str(drag_data.get("item_id", "")) == "":
		return false

	return not (
		str(drag_data.get("source_kind", "")) == _source_kind
		and drag_data.get("source_key", null) == _source_key
	)


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if typeof(data) != TYPE_DICTIONARY:
		return

	drop_received.emit(self, data as Dictionary)


func set_item(texture: Texture2D, new_item_id: String, new_quantity: int = 1) -> void:
	item_id = new_item_id
	quantity = maxi(new_quantity, 1)
	icon.texture = texture
	icon.visible = texture != null
	quantity_label.text = "x%d" % quantity if quantity > 1 else empty_text
	tooltip_text = item_id


func clear_slot() -> void:
	item_id = ""
	quantity = 0
	icon.texture = null
	icon.visible = false
	quantity_label.text = empty_text
	tooltip_text = ""


func is_empty() -> bool:
	return item_id == ""
