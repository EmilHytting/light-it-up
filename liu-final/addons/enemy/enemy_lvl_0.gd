extends CharacterBody3D

@export var player_path: NodePath
@export var detection_range: float = 15.0
@export var move_speed: float = 1.25
@export var crawl_speed: float = 0.55
@export var attack_start_range: float = 1.2
@export var attack_hit_range: float = 1.6
@export var attack_damage: int = 10
@export var attack_interval: float = 1.2
@export var attack_hit_time: float = 0.35
@export var gravity: float = 15.0
@export var max_health: int = 100
@export var kill_reward: int = 20

@export_group("Roaming")
@export var roam_enabled := true
@export var roam_radius: float = 6.0
@export var roam_min_distance: float = 1.5
@export var roam_pause_min: float = 1.0
@export var roam_pause_max: float = 2.5
@export var roam_reach_distance: float = 0.6
@export var roam_speed_multiplier: float = 0.8

@export_group("Animation Speed")
@export var walk_anim_speed: float = 1.0
@export var crawl_anim_speed: float = 1.0
@export var idle_anim_speed: float = 1.0
@export var attack_anim_name: String = "Zombie|ZombieBite"

@onready var anim: AnimationPlayer = get_node("Zombie/AnimationPlayer")
@onready var player: Node3D = get_node_or_null(player_path)

var health: int
var is_dead := false
var is_hurt := false
var legs_broken := false

var is_attacking := false
var attack_elapsed := 0.0
var attack_damage_applied := false

var roam_origin: Vector3 = Vector3.ZERO
var roam_target: Vector3 = Vector3.ZERO
var has_roam_target := false
var roam_wait_timer := 0.0
var rng := RandomNumberGenerator.new()

func _ready():
	health = max_health
	roam_origin = global_position
	rng.randomize()
	_start_roam_pause()
	play_anim("Zombie|ZombieIdle", 0.2, idle_anim_speed)

func _physics_process(delta):
	if is_dead:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	if player == null:
		_process_roam(delta)
		move_and_slide()
		return

	if _player_is_dead():
		_cancel_attack()
		_process_roam(delta)
		move_and_slide()
		return

	var to_player: Vector3 = player.global_position - global_position
	to_player.y = 0.0
	var distance: float = to_player.length()

	if is_attacking:
		_stop_horizontal()
		if distance > 0.05:
			look_at(
				Vector3(player.global_position.x, global_position.y, player.global_position.z),
				Vector3.UP
			)
		_update_attack(delta, distance)
		move_and_slide()
		return

	if is_hurt:
		_stop_horizontal()
		move_and_slide()
		return

	if distance <= detection_range:
		has_roam_target = false
		roam_wait_timer = 0.0

		if distance > attack_start_range:
			var current_move_speed: float = crawl_speed if legs_broken else move_speed
			_move_towards(player.global_position, current_move_speed)

			if legs_broken:
				play_anim("Zombie|ZombieCrawl", 0.12, crawl_anim_speed)
			else:
				play_anim("Zombie|ZombieWalk", 0.12, walk_anim_speed)
		else:
			_stop_horizontal()
			look_at(
				Vector3(player.global_position.x, global_position.y, player.global_position.z),
				Vector3.UP
			)
			start_attack()
	else:
		_process_roam(delta)

	move_and_slide()

func play_anim(anim_name: String, blend := 0.2, speed := 1.0):
	if anim.current_animation != anim_name:
		anim.play(anim_name, blend, speed)
	else:
		anim.speed_scale = speed

func start_attack():
	if is_dead or is_hurt or is_attacking or _player_is_dead():
		return

	if _get_player_damage_target() == null:
		return

	is_attacking = true
	attack_elapsed = 0.0
	attack_damage_applied = false

	if anim.has_animation(attack_anim_name):
		play_anim(attack_anim_name, 0.08, 1.0)

func _update_attack(delta: float, distance: float):
	if _player_is_dead():
		_cancel_attack()
		return

	attack_elapsed += delta

	if not attack_damage_applied and attack_elapsed >= attack_hit_time:
		attack_damage_applied = true

		if distance <= attack_hit_range:
			var damage_target: Node = _get_player_damage_target()
			if damage_target != null:
				damage_target.take_damage(attack_damage)

	if attack_elapsed >= attack_interval:
		_cancel_attack()

func _cancel_attack():
	is_attacking = false
	attack_elapsed = 0.0
	attack_damage_applied = false

func _process_roam(delta: float):
	if not roam_enabled:
		_stop_horizontal()
		play_anim("Zombie|ZombieIdle", 0.12, idle_anim_speed)
		return

	if roam_wait_timer > 0.0:
		roam_wait_timer = max(roam_wait_timer - delta, 0.0)
		_stop_horizontal()
		play_anim("Zombie|ZombieIdle", 0.12, idle_anim_speed)
		return

	if not has_roam_target:
		_pick_new_roam_target()

	var flat_to_target: Vector3 = roam_target - global_position
	flat_to_target.y = 0.0

	if flat_to_target.length() <= roam_reach_distance:
		has_roam_target = false
		_start_roam_pause()
		_stop_horizontal()
		play_anim("Zombie|ZombieIdle", 0.12, idle_anim_speed)
		return

	var base_speed: float = crawl_speed if legs_broken else move_speed
	var roam_speed: float = base_speed * roam_speed_multiplier
	_move_towards(roam_target, roam_speed)

	if legs_broken:
		play_anim("Zombie|ZombieCrawl", 0.12, crawl_anim_speed)
	else:
		play_anim("Zombie|ZombieWalk", 0.12, walk_anim_speed)

func _pick_new_roam_target():
	var min_dist: float = minf(roam_min_distance, roam_radius)
	var angle: float = rng.randf_range(0.0, TAU)
	var dist: float = rng.randf_range(min_dist, roam_radius)
	var offset: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * dist

	roam_target = roam_origin + offset
	roam_target.y = global_position.y
	has_roam_target = true

func _start_roam_pause():
	roam_wait_timer = rng.randf_range(roam_pause_min, roam_pause_max)

func _move_towards(target_pos: Vector3, speed: float):
	var to_target: Vector3 = target_pos - global_position
	to_target.y = 0.0

	if to_target.length() <= 0.001:
		_stop_horizontal()
		return

	var dir: Vector3 = to_target.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed

	look_at(
		Vector3(target_pos.x, global_position.y, target_pos.z),
		Vector3.UP
	)

func _stop_horizontal():
	velocity.x = 0.0
	velocity.z = 0.0

func _get_player_damage_target() -> Node:
	var node: Node = player

	while node != null and not node.has_method("take_damage"):
		node = node.get_parent()

	return node

func _player_is_dead() -> bool:
	var damage_target: Node = _get_player_damage_target()

	if damage_target == null:
		return true

	if damage_target.has_method("is_player_dead"):
		return bool(damage_target.call("is_player_dead"))

	return false

func take_damage(amount):
	if is_dead:
		return

	health -= amount
	print("Zombie health:", health)

	hurt_reaction()

	if health <= 0:
		die()

func hurt_reaction():
	is_hurt = true
	_cancel_attack()
	_stop_horizontal()

	await get_tree().create_timer(0.15).timeout

	is_hurt = false

func break_legs(hit_area_name := "", bullet_dir := Vector3.ZERO):
	if legs_broken:
		return

	if hit_area_name != "" and hit_area_name != "Left_Leg" and hit_area_name != "Right_Leg":
		return

	print("Zombie legs broken")
	legs_broken = true

	velocity.x = bullet_dir.x * 0.4
	velocity.z = bullet_dir.z * 0.4

func _give_kill_reward():
	var reward_target: Node = _get_player_damage_target()

	if reward_target != null and reward_target.has_method("add_money"):
		reward_target.add_money(kill_reward)

func die():
	if is_dead:
		return

	is_dead = true
	_cancel_attack()
	_give_kill_reward()
	velocity = Vector3.ZERO
	queue_free()
