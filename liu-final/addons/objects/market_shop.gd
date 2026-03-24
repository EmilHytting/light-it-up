extends Node3D

@onready var anim: AnimationPlayer = find_child("AnimationPlayer", true, false)
@onready var trigger: Area3D = find_child("DoorArea", true, false)

@onready var left_collision: CollisionShape3D = get_node_or_null("wall-door-rotate/door-left/StaticBody3D/CollisionShape3D")
@onready var right_collision: CollisionShape3D = get_node_or_null("wall-door-rotate/door-right/StaticBody3D/CollisionShape3D")

var player_in_range := false
var is_open := false

func _ready():
	if anim == null:
		push_error("AnimationPlayer blev ikke fundet under market_door.")
		return

	if trigger == null:
		push_error("DoorArea blev ikke fundet under market_door.")
		return

	trigger.body_entered.connect(_on_body_entered)
	trigger.body_exited.connect(_on_body_exited)
	anim.animation_finished.connect(_on_animation_finished)

	_set_door_collision(true)

func _process(_delta):
	if player_in_range and Input.is_action_just_pressed("interact"):
		toggle_door()

func toggle_door():
	if is_open:
		anim.play("close")
		is_open = false
	else:
		anim.play("open")
		is_open = true
		_set_door_collision(false)

func _on_animation_finished(anim_name: String):
	if anim_name == "close":
		_set_door_collision(true)

func _set_door_collision(enabled: bool):
	if left_collision != null:
		left_collision.set_deferred("disabled", not enabled)

	if right_collision != null:
		right_collision.set_deferred("disabled", not enabled)

func _on_body_entered(body: Node):
	if body.name == "Player":
		player_in_range = true

func _on_body_exited(body: Node):
	if body.name == "Player":
		player_in_range = false
