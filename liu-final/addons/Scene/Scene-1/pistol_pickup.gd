extends Area3D

var player_ref: Node = null


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)

	set_process(false)


func _process(_delta: float) -> void:
	if player_ref and Input.is_action_just_pressed("interact"):
		if player_ref.has_method("pick_up_pistol"):
			player_ref.pick_up_pistol()
			queue_free()


func _on_body_entered(body: Node) -> void:
	if body.name == "Player":
		player_ref = body
		set_process(true)

		if player_ref.has_method("show_pickup_prompt"):
			player_ref.show_pickup_prompt("[E] Pick up Pistol")


func _on_body_exited(body: Node) -> void:
	if body.name == "Player":
		if player_ref and player_ref.has_method("hide_pickup_prompt"):
			player_ref.hide_pickup_prompt()

		player_ref = null
		set_process(false)
