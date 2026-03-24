extends Area3D

@export var damage_multiplier: float = 0.5

func get_damage_multiplier():
	return damage_multiplier

func get_hit_type():
	return "leg"
