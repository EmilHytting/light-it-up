extends Area3D

const SPEED = 60.0
const RANGE = 80.0
const DAMAGE = 25

var travelled_distance := 0.0
var direction: Vector3 = Vector3.ZERO

func _ready():
	area_entered.connect(_on_area_entered)

func set_direction(dir: Vector3):
	direction = dir.normalized()
	look_at(global_position + direction, Vector3.UP)

func _physics_process(delta):
	if direction == Vector3.ZERO:
		return

	global_position += direction * SPEED * delta
	travelled_distance += SPEED * delta

	if travelled_distance > RANGE:
		queue_free()

func _on_area_entered(area):
	var node = area

	while node != null and not node.has_method("take_damage"):
		node = node.get_parent()

	if node == null:
		queue_free()
		return

	var zombie = node
	var damage = DAMAGE

	if area.has_method("get_damage_multiplier"):
		damage = int(DAMAGE * area.get_damage_multiplier())

	zombie.take_damage(damage)

	if area.has_method("get_hit_type"):
		if area.get_hit_type() == "leg" and zombie.has_method("break_legs"):
			zombie.break_legs()

	queue_free()
