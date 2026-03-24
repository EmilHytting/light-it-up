extends CharacterBody3D

@onready var camera_socket: Node3D = get_node("Root Scene/RootNode/CharacterArmature/Skeleton3D/Head/CameraSocket")
@onready var camera: Camera3D = get_node("Root Scene/RootNode/CharacterArmature/Skeleton3D/Head/CameraSocket/Camera3D")
@onready var anim: AnimationPlayer = get_node("Root Scene/AnimationPlayer")
@onready var weapon_model: Node3D = get_node_or_null("Root Scene/RootNode/CharacterArmature/Skeleton3D/LowerArm_R/WeaponSocket/Glock_g17")
@onready var inventory_component: InventoryComponent = $InventoryComponent

@export var hud_path: NodePath
@export var max_health: int = 100
@export var max_stamina: float = 100.0
@export var max_food: int = 100
@export var max_water: int = 100
@export var stamina_drain_per_second: float = 20.0
@export var stamina_recover_per_second: float = 16.0
@export var stamina_recover_delay: float = 0.75
@export var hurt_cooldown: float = 0.4
@export var death_anim_name: String = "CharacterArmature|Death"
@export var inventory_toggle_action: StringName = &"inventory"

var hud: CanvasLayer = null
var inventory_panel: InventoryPanel = null

var health: int = 0
var stamina: float = 0.0
var food: int = 0
var water: int = 0
var money: int = 0
var pistol_reserve_ammo: int = 0
var equipped_weapon_id := ""

var is_dead := false
var can_take_damage := true
var is_aiming := false
var is_shooting := false
var is_attacking := false
var is_interacting := false
var owns_pistol := false
var has_pistol := false
var is_armed := false
var _stamina_recover_timer := 0.0


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	anim.animation_finished.connect(_on_animation_finished)
	anim.play("CharacterArmature|Idle")

	health = max_health
	stamina = max_stamina
	food = max_food
	water = max_water

	if weapon_model != null:
		weapon_model.visible = false

		if weapon_model.has_signal("ammo_changed"):
			var ammo_callable := Callable(self, "_on_weapon_ammo_changed")
			if not weapon_model.is_connected("ammo_changed", ammo_callable):
				weapon_model.connect("ammo_changed", ammo_callable)

		if weapon_model.has_method("set_ammo_in_mag"):
			weapon_model.set_ammo_in_mag(0)

	_connect_inventory_component()
	call_deferred("_resolve_hud")


func _connect_inventory_component() -> void:
	if inventory_component == null:
		push_error("InventoryComponent mangler paa Player.")
		return

	var inventory_callable := Callable(self, "_on_inventory_changed")
	if not inventory_component.inventory_changed.is_connected(inventory_callable):
		inventory_component.inventory_changed.connect(inventory_callable)

	var equipment_callable := Callable(self, "_on_equipment_changed")
	if not inventory_component.equipment_changed.is_connected(equipment_callable):
		inventory_component.equipment_changed.connect(equipment_callable)

	var money_callable := Callable(self, "_on_inventory_money_changed")
	if not inventory_component.money_changed.is_connected(money_callable):
		inventory_component.money_changed.connect(money_callable)

	var reserve_callable := Callable(self, "_on_reserve_ammo_changed")
	if not inventory_component.reserve_ammo_changed.is_connected(reserve_callable):
		inventory_component.reserve_ammo_changed.connect(reserve_callable)

	money = inventory_component.get_money()
	pistol_reserve_ammo = inventory_component.get_pistol_reserve_ammo()
	_sync_weapon_state()


func _resolve_hud() -> void:
	if not hud_path.is_empty():
		hud = get_node_or_null(hud_path) as CanvasLayer

	if hud == null and get_tree().current_scene != null:
		hud = get_tree().current_scene.find_child("PlayerHUD", true, false) as CanvasLayer

	if hud == null:
		push_error("PlayerHUD blev ikke fundet. Tjek hud_path paa Player.")
		return

	inventory_panel = hud.find_child("InventoryPanel", true, false) as InventoryPanel
	_connect_inventory_panel()

	hide_pickup_prompt()
	_on_inventory_changed(inventory_component.build_inventory_ui_data())
	_on_equipment_changed(inventory_component.build_equipment_ui_data())
	_on_inventory_money_changed(inventory_component.get_money())
	_on_reserve_ammo_changed(inventory_component.get_pistol_reserve_ammo())
	update_hud()


func _connect_inventory_panel() -> void:
	if inventory_panel == null:
		return

	var slot_callable := Callable(self, "_on_inventory_slot_pressed")
	if not inventory_panel.slot_pressed.is_connected(slot_callable):
		inventory_panel.slot_pressed.connect(slot_callable)

	var equipment_pressed_callable := Callable(self, "_on_equipment_slot_pressed")
	if not inventory_panel.equipment_slot_pressed.is_connected(equipment_pressed_callable):
		inventory_panel.equipment_slot_pressed.connect(equipment_pressed_callable)

	var inventory_drop_callable := Callable(self, "_on_inventory_slot_dropped")
	if not inventory_panel.inventory_slot_dropped.is_connected(inventory_drop_callable):
		inventory_panel.inventory_slot_dropped.connect(inventory_drop_callable)

	var inventory_to_equipment_callable := Callable(self, "_on_inventory_to_equipment_dropped")
	if not inventory_panel.inventory_to_equipment_dropped.is_connected(inventory_to_equipment_callable):
		inventory_panel.inventory_to_equipment_dropped.connect(inventory_to_equipment_callable)

	var equipment_to_inventory_callable := Callable(self, "_on_equipment_to_inventory_dropped")
	if not inventory_panel.equipment_to_inventory_dropped.is_connected(equipment_to_inventory_callable):
		inventory_panel.equipment_to_inventory_dropped.connect(equipment_to_inventory_callable)

	var closed_callable := Callable(self, "_on_inventory_closed")
	if not inventory_panel.closed.is_connected(closed_callable):
		inventory_panel.closed.connect(closed_callable)


func _sync_weapon_state() -> void:
	equipped_weapon_id = inventory_component.get_holster_item_id()
	owns_pistol = inventory_component.has_item("pistol")
	has_pistol = inventory_component.has_holstered_pistol()

	if not owns_pistol:
		is_armed = false
		is_aiming = false
		return

	if equipped_weapon_id != "pistol":
		is_armed = false
		is_aiming = false


func _toggle_inventory() -> void:
	if hud != null and hud.has_method("toggle_inventory"):
		hud.toggle_inventory()
	elif inventory_panel != null:
		inventory_panel.toggle()

	_update_mouse_for_inventory()


func _update_mouse_for_inventory() -> void:
	if _is_inventory_open():
		is_aiming = false
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	elif not is_dead:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _is_inventory_open() -> bool:
	if hud != null and hud.has_method("is_inventory_open"):
		return bool(hud.call("is_inventory_open"))

	return inventory_panel != null and inventory_panel.visible


func _input(event: InputEvent) -> void:
	if is_dead:
		return

	if event is InputEventMouseButton and event.pressed and not _is_inventory_open():
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	if _is_inventory_open() or Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		return

	if event is InputEventMouseMotion:
		rotation_degrees.y -= event.relative.x * 0.5
		camera_socket.rotation_degrees.x += event.relative.y * 0.5
		camera_socket.rotation_degrees.x = clamp(camera_socket.rotation_degrees.x, -70.0, 75.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(inventory_toggle_action):
		_toggle_inventory()
		return

	if event.is_action_pressed("ui_cancel"):
		if _is_inventory_open():
			_toggle_inventory()
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		return

	if is_dead:
		return

	if _is_inventory_open():
		return

	if is_interacting:
		return

	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_1:
			is_armed = false
			is_aiming = false
			update_hud()
		elif event.keycode == KEY_2 and equipped_weapon_id == "pistol":
			is_armed = true
			is_aiming = false
			update_hud()
		elif event.keycode == KEY_R and has_pistol:
			reload_pistol()

	if event is InputEventMouseButton and event.pressed:
		if is_armed and has_pistol:
			if event.button_index == MOUSE_BUTTON_RIGHT:
				is_aiming = true

			if event.button_index == MOUSE_BUTTON_LEFT and is_aiming and not is_shooting:
				if shoot_bullet():
					is_shooting = true
					anim.play("CharacterArmature|Gun_Shoot", 0.05)
		else:
			if not is_attacking:
				is_attacking = true

				if event.button_index == MOUSE_BUTTON_LEFT:
					anim.play("CharacterArmature|Punch_Left", 0.05)

				if event.button_index == MOUSE_BUTTON_RIGHT:
					anim.play("CharacterArmature|Punch_Right", 0.05)

	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		is_aiming = false


func _physics_process(delta: float) -> void:
	const WALK_SPEED := 3.8
	const SPRINT_SPEED := 7.5

	if is_dead:
		return

	if _is_inventory_open():
		velocity.x = 0.0
		velocity.z = 0.0
		_update_stamina(delta, false)
		move_and_slide()
		return

	if weapon_model != null:
		weapon_model.visible = has_pistol and is_armed

	var is_sprint_input := Input.is_action_pressed("player_sprint")

	var input_direction_2d := Input.get_vector(
		"move_left", "move_right", "move_forward", "move_back"
	)

	var input_direction_3d := Vector3(input_direction_2d.x, 0.0, input_direction_2d.y)
	var direction := transform.basis * input_direction_3d

	var current_speed := WALK_SPEED
	var can_sprint := is_sprint_input and input_direction_2d.y < 0.0 and not is_aiming and stamina > 0.0
	if can_sprint:
		current_speed = SPRINT_SPEED

	velocity.x = direction.x * current_speed
	velocity.z = direction.z * current_speed

	velocity.y -= 15.0 * delta

	if Input.is_action_just_pressed("player_jump") and is_on_floor():
		velocity.y = 5.0
	elif Input.is_action_just_released("player_jump") and velocity.y > 0.0:
		velocity.y = 0.0

	_update_stamina(delta, can_sprint and input_direction_2d.length() > 0.0)
	move_and_slide()
	update_animation(input_direction_2d, can_sprint)


func update_animation(input_dir: Vector2, is_sprinting: bool) -> void:
	if is_shooting or is_attacking or is_interacting or is_dead:
		return

	if is_aiming and is_armed and has_pistol:
		play_anim("CharacterArmature|Idle_Gun_Pointing")
		return

	if input_dir.length() == 0.0:
		play_anim("CharacterArmature|Idle")
		return

	if input_dir.y < 0.0:
		play_anim("CharacterArmature|Run" if is_sprinting else "CharacterArmature|Walk")
	elif input_dir.y > 0.0:
		play_anim("CharacterArmature|Run_Back" if is_sprinting else "CharacterArmature|Walk")
	else:
		play_anim("CharacterArmature|Walk")


func play_anim(anim_name: String, blend := 0.2) -> void:
	if anim.current_animation != anim_name:
		anim.play(anim_name, blend)


func shoot_bullet() -> bool:
	if is_dead:
		return false

	if weapon_model == null:
		push_error("Weapon model not found")
		return false

	if not weapon_model.has_method("get_muzzle"):
		push_error("Weapon mangler get_muzzle()")
		return false

	var muzzle: Marker3D = weapon_model.get_muzzle()
	if muzzle == null:
		push_error("Muzzle not found on weapon")
		return false

	if not weapon_model.has_method("consume_round"):
		push_error("Weapon mangler consume_round()")
		return false

	if not weapon_model.consume_round():
		update_hud()
		return false

	update_hud()

	var bullet_scene: PackedScene = preload("res://addons/weapons/Bullets/bullet_3d.tscn")
	var bullet: Node = bullet_scene.instantiate()
	get_tree().current_scene.add_child(bullet)

	if bullet is Node3D:
		bullet.global_position = muzzle.global_position

	var target := camera.global_position + (-camera.global_transform.basis.z * 100.0)
	var dir := (target - muzzle.global_position).normalized()

	if bullet.has_method("set_direction"):
		bullet.set_direction(dir)

	if weapon_model.has_method("play_shot"):
		weapon_model.play_shot()

	if weapon_model.has_method("get_shell_eject"):
		var shell_eject: Marker3D = weapon_model.get_shell_eject()

		if shell_eject != null:
			var shell_scene: PackedScene = preload("res://addons/weapons/new_pistol_3/1/Bullet/Shell/shell_9mm.tscn")
			var shell: Node = shell_scene.instantiate()
			get_tree().current_scene.add_child(shell)

			if shell is Node3D:
				var eject_dir := shell_eject.global_transform.basis.x.normalized()
				var spawn_offset := eject_dir * 0.12 + Vector3.UP * 0.02

				shell.global_position = shell_eject.global_position + spawn_offset
				shell.global_rotation = shell_eject.global_rotation

				if shell is RigidBody3D:
					shell.apply_impulse(eject_dir * 1.8 + Vector3.UP * 0.35)

	return true


func pick_up_pistol() -> void:
	if inventory_component.has_item("pistol"):
		return

	inventory_component.add_item_to_inventory("pistol", 1)
	inventory_component.ensure_start_pistol_ammo()
	inventory_component.equip_item("pistol")

	is_interacting = true
	is_armed = true

	if weapon_model != null and weapon_model.has_method("get_mag_size") and weapon_model.has_method("set_ammo_in_mag"):
		weapon_model.set_ammo_in_mag(weapon_model.get_mag_size())

	hide_pickup_prompt()
	update_hud()
	anim.play("CharacterArmature|Interact", 0.05)


func reload_pistol() -> void:
	if is_dead or not has_pistol or weapon_model == null:
		return

	if not weapon_model.has_method("reload_from_reserve"):
		return

	var loaded: int = weapon_model.reload_from_reserve(inventory_component.get_pistol_reserve_ammo())
	if loaded <= 0:
		return

	inventory_component.consume_pistol_reserve_for_reload(loaded)
	update_hud()


func add_pistol_reserve_ammo(amount: int) -> int:
	return inventory_component.add_pistol_reserve_ammo(amount)


func add_money(amount: int) -> void:
	inventory_component.add_money(amount)


func spend_money(amount: int) -> bool:
	return inventory_component.spend_money(amount)


func get_money() -> int:
	return inventory_component.get_money()


func take_damage(amount: int) -> void:
	if is_dead or not can_take_damage:
		return

	health = max(health - amount, 0)
	can_take_damage = false
	update_hud()

	if health <= 0:
		die()
		return

	await get_tree().create_timer(hurt_cooldown).timeout

	if not is_dead:
		can_take_damage = true


func heal(amount: int) -> void:
	if is_dead:
		return

	health = min(health + amount, max_health)
	update_hud()


func die() -> void:
	if is_dead:
		return

	is_dead = true
	can_take_damage = false
	is_aiming = false
	is_shooting = false
	is_attacking = false
	is_interacting = false
	is_armed = false
	velocity = Vector3.ZERO

	if weapon_model != null:
		weapon_model.visible = false

	update_hud()
	hide_pickup_prompt()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	if anim.has_animation(death_anim_name):
		anim.play(death_anim_name, 0.1)
	else:
		push_warning("Death animation not found: " + death_anim_name)


func is_player_dead() -> bool:
	return is_dead


func _on_animation_finished(anim_name: String) -> void:
	if anim_name == "CharacterArmature|Gun_Shoot":
		is_shooting = false

	if anim_name == "CharacterArmature|Punch_Left" or anim_name == "CharacterArmature|Punch_Right":
		is_attacking = false

	if anim_name == "CharacterArmature|Interact":
		is_interacting = false


func _on_weapon_ammo_changed(_current: int, _maximum: int) -> void:
	update_hud()


func _on_inventory_changed(items: Array[Dictionary]) -> void:
	_sync_weapon_state()

	if hud != null and hud.has_method("set_inventory_items"):
		hud.set_inventory_items(items)

	update_hud()


func _on_equipment_changed(items: Dictionary) -> void:
	_sync_weapon_state()

	if hud != null and hud.has_method("set_equipment_items"):
		hud.set_equipment_items(items)

	update_hud()


func _on_inventory_money_changed(amount: int) -> void:
	money = amount
	update_hud()


func _on_reserve_ammo_changed(amount: int) -> void:
	pistol_reserve_ammo = amount
	update_hud()


func _on_inventory_slot_pressed(_index: int, item_id: String) -> void:
	if item_id == "":
		return

	inventory_component.equip_item(item_id)

	if item_id == "pistol":
		is_armed = true
		update_hud()


func _on_equipment_slot_pressed(slot_name: String, item_id: String) -> void:
	if item_id == "":
		return

	slot_name = _normalize_equipment_slot_name(slot_name)
	inventory_component.unequip_slot(slot_name)

	if slot_name == "weapon":
		is_armed = false
		is_aiming = false

	update_hud()


func _on_inventory_slot_dropped(from_index: int, to_index: int) -> void:
	inventory_component.move_inventory_item(from_index, to_index)


func _on_inventory_to_equipment_dropped(from_index: int, slot_name: String) -> void:
	slot_name = _normalize_equipment_slot_name(slot_name)
	inventory_component.equip_inventory_item(from_index, slot_name)

	if slot_name == "weapon" and inventory_component.has_holstered_pistol():
		is_armed = true

	update_hud()


func _on_equipment_to_inventory_dropped(slot_name: String, to_index: int) -> void:
	slot_name = _normalize_equipment_slot_name(slot_name)
	inventory_component.unequip_to_inventory(slot_name, to_index)

	if slot_name == "weapon":
		is_armed = false
		is_aiming = false

	update_hud()


func _on_inventory_closed() -> void:
	_update_mouse_for_inventory()


func show_pickup_prompt(text: String) -> void:
	if hud == null:
		_resolve_hud()

	if hud != null and hud.has_method("show_pickup_prompt"):
		hud.show_pickup_prompt(text)


func hide_pickup_prompt() -> void:
	if hud != null and hud.has_method("hide_pickup_prompt"):
		hud.hide_pickup_prompt()


func update_hud() -> void:
	if hud == null:
		return

	if hud.has_method("set_health"):
		hud.set_health(health, max_health)

	if hud.has_method("set_stamina"):
		hud.set_stamina(int(round(stamina)), int(round(max_stamina)))

	if hud.has_method("set_slots"):
		hud.set_slots(has_pistol, is_armed)

	if hud.has_method("set_money"):
		hud.set_money(money)

	if inventory_panel != null and inventory_panel.has_method("set_status_values"):
		inventory_panel.set_status_values(
			health,
			max_health,
			int(round(stamina)),
			int(round(max_stamina)),
			food,
			max_food,
			water,
			max_water
		)

	var ammo_in_mag := 0
	var mag_size := 0

	if weapon_model != null:
		if weapon_model.has_method("get_ammo_in_mag"):
			ammo_in_mag = weapon_model.get_ammo_in_mag()
		if weapon_model.has_method("get_mag_size"):
			mag_size = weapon_model.get_mag_size()

	if hud.has_method("set_ammo"):
		hud.set_ammo(has_pistol, ammo_in_mag, mag_size, pistol_reserve_ammo)


func _normalize_equipment_slot_name(slot_name: String) -> String:
	if slot_name == "holster":
		return "weapon"
	return slot_name


func _update_stamina(delta: float, is_sprinting_active: bool) -> void:
	var previous_stamina := stamina

	if is_sprinting_active:
		stamina = maxf(stamina - (stamina_drain_per_second * delta), 0.0)
		_stamina_recover_timer = stamina_recover_delay
	else:
		_stamina_recover_timer = maxf(_stamina_recover_timer - delta, 0.0)
		if _stamina_recover_timer <= 0.0:
			stamina = minf(stamina + (stamina_recover_per_second * delta), max_stamina)

	if not is_equal_approx(previous_stamina, stamina):
		update_hud()
