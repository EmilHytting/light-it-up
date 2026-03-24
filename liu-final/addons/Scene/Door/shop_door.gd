extends Area3D

@onready var anim: AnimationPlayer = get_node_or_null("wall-door-rotate2/AnimationPlayer")
@onready var door_open_sound = $DoorOpenSound
@onready var door_close_sound = $DoorCloseSound


var player_in_range := false
var is_open := false

func _ready():
	if anim == null:
		push_error("AnimationPlayer blev ikke fundet på wall-door-rotate2/AnimationPlayer")
		return

	print("Door ready")
	print("Animations: ", anim.get_animation_list())

func _process(_delta):
	if player_in_range and Input.is_action_just_pressed("interact"):
		toggle_door()

func toggle_door():

	if is_open:
		anim.play("close")
		door_close_sound.play()
		is_open = false
	else:
		anim.play("open")
		door_open_sound.play()
		is_open = true

func _on_body_entered(body):
	print("Entered: ", body.name)
	if body.name == "Player":
		player_in_range = true

func _on_body_exited(body):
	print("Exited: ", body.name)
	if body.name == "Player":
		player_in_range = false
