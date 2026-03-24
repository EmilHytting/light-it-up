extends Node3D

signal ammo_changed(current: int, maximum: int)

@export var mag_size: int = 17
@export var start_ammo_in_mag: int = 17

@onready var anim: AnimationPlayer = get_node_or_null("AnimationPlayer")
@onready var muzzle: Marker3D = _find_marker(["Muzzle", "Glock_G17/Muzzle", "Glock_g17/Muzzle"])
@onready var shell_eject: Marker3D = _find_marker(["ShellEject", "Glock_G17/ShellEject", "Glock_g17/ShellEject"])
@onready var gun_sound: AudioStreamPlayer3D = _find_audio(["Glock_Sound", "Glock_G17/Glock_Sound", "Glock_g17/Glock_Sound"])

var ammo_in_mag: int = 0


func _ready() -> void:
	ammo_in_mag = clampi(start_ammo_in_mag, 0, mag_size)
	_emit_ammo_changed()


func play_shot() -> void:
	if anim != null:
		anim.stop()
		anim.play("shot")

	if gun_sound != null:
		gun_sound.play()


func can_shoot() -> bool:
	return ammo_in_mag > 0


func consume_round() -> bool:
	if ammo_in_mag <= 0:
		return false

	ammo_in_mag -= 1
	_emit_ammo_changed()
	return true


func reload_from_reserve(reserve_ammo: int) -> int:
	if reserve_ammo <= 0:
		return 0

	var needed := mag_size - ammo_in_mag
	if needed <= 0:
		return 0

	var loaded := mini(needed, reserve_ammo)
	ammo_in_mag += loaded
	_emit_ammo_changed()
	return loaded


func set_ammo_in_mag(amount: int) -> void:
	ammo_in_mag = clampi(amount, 0, mag_size)
	_emit_ammo_changed()


func get_ammo_in_mag() -> int:
	return ammo_in_mag


func get_mag_size() -> int:
	return mag_size


func get_muzzle() -> Marker3D:
	return muzzle


func get_shell_eject() -> Marker3D:
	return shell_eject


func _emit_ammo_changed() -> void:
	ammo_changed.emit(ammo_in_mag, mag_size)


func _find_marker(paths: Array[String]) -> Marker3D:
	for path in paths:
		var node := get_node_or_null(path)
		if node is Marker3D:
			return node

	var recursive_match := find_child(paths[0], true, false)
	if recursive_match is Marker3D:
		return recursive_match

	return null


func _find_audio(paths: Array[String]) -> AudioStreamPlayer3D:
	for path in paths:
		var node := get_node_or_null(path)
		if node is AudioStreamPlayer3D:
			return node

	var recursive_match := find_child(paths[0], true, false)
	if recursive_match is AudioStreamPlayer3D:
		return recursive_match

	return null
