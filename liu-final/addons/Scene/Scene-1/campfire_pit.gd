extends Node3D

@onready var fire_anim: AnimationPlayer = get_node("firescene/AnimationPlayer")
@onready var fire_sound: AudioStreamPlayer3D = $AudioStreamPlayer3D
@onready var fire_light: OmniLight3D = $OmniLight3D

func _ready():
	fire_anim.play("Animation")
	fire_anim.animation_finished.connect(_restart_fire)

	if not fire_sound.playing:
		fire_sound.play()

func _restart_fire(anim_name):
	if anim_name == "Animation":
		fire_anim.play("Animation")
		
func _process(delta):
	fire_light.light_energy = 2.8 + randf() * 0.6
