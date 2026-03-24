extends RigidBody3D

@export var life_time: float = 60.0
@export var eject_force: float = 1.6
@export var up_force: float = 0.4

func _ready():

	# tilfældig rotation så den spinner
	angular_velocity = Vector3(
		randf_range(-10.0, 10.0),
		randf_range(-10.0, 10.0),
		randf_range(-10.0, 10.0)
	)

	# lille fysisk eject impulse
	apply_impulse(
		Vector3.ZERO,
		transform.basis.x * eject_force + Vector3.UP * up_force
	)
