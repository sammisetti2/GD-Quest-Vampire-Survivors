extends Area2D

const BULLET = preload("res://scenes/bullet.tscn")
@onready var shooting_point: Marker2D = $WeaponPivot/Pistol/ShootingPoint
@onready var muzzle_flash: Node2D = $WeaponPivot/Pistol/ShootingPoint/MuzzleFlash
@onready var gun_shoot_sound: AudioStreamPlayer2D = $WeaponPivot/Pistol/GunShootSound
@onready var timer: Timer = $Timer

## How long the gun takes to turn smoothly onto a newly acquired target.
@export var target_switch_time: float = 0.2

var target: CharacterBody2D
var _aim_tween: Tween
var _turn_start_rotation: float = 0.0
var _turn_progress: float = 1.0


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(target):
		target = null

	var new_target := get_nearest_enemy()
	if new_target != target:
		_set_target(new_target)

	_update_rotation()


func _set_target(new_target: CharacterBody2D) -> void:
	target = new_target
	if _aim_tween != null and _aim_tween.is_valid():
		_aim_tween.kill()
	_aim_tween = null

	if target == null:
		_turn_progress = 1.0
		return

	_turn_start_rotation = global_rotation
	_turn_progress = 0.0
	if target_switch_time <= 0.0:
		_turn_progress = 1.0
		return

	_aim_tween = create_tween()
	_aim_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_aim_tween.tween_method(
		_set_turn_progress, 0.0, 1.0, target_switch_time
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_aim_tween.finished.connect(_on_aim_tween_finished)


func _set_turn_progress(progress: float) -> void:
	_turn_progress = progress
	_update_rotation()


func _on_aim_tween_finished() -> void:
	_aim_tween = null


func _update_rotation() -> void:
	if not is_instance_valid(target):
		return

	var desired_rotation: float = global_position.direction_to(target.global_position).angle()
	if _turn_progress >= 1.0:
		global_rotation = desired_rotation
		return

	# Turn the short way around while the switch tween is running, tracking
	# the target's current position so it never snaps when the tween ends.
	var turn_delta: float = angle_difference(_turn_start_rotation, desired_rotation)
	global_rotation = _turn_start_rotation + turn_delta * _turn_progress

func get_nearest_enemy() -> CharacterBody2D:
	var nearest: CharacterBody2D = null
	var nearest_distance_squared : float = INF

	for body in get_overlapping_bodies():
		if not body is CharacterBody2D:
			continue
			
		var enemy = body as CharacterBody2D

		var distance_squared := global_position.distance_squared_to(enemy.global_position)
		if distance_squared < nearest_distance_squared:
			nearest = enemy
			nearest_distance_squared = distance_squared

	return nearest

func shoot() -> void:
	if not is_instance_valid(target):
		return

	var new_bullet = BULLET.instantiate()
	var game := get_tree().current_scene as Game
	if game:
		game.add_projectile(new_bullet)
	else:
		get_tree().current_scene.add_child(new_bullet)

	var target_distance_squared := global_position.distance_squared_to(target.global_position)
	var muzzle_distance_squared := global_position.distance_squared_to(shooting_point.global_position)

	var spawn_position := shooting_point.global_position
	if target_distance_squared < muzzle_distance_squared:
		spawn_position = global_position

	new_bullet.global_position = spawn_position
	#getting angle between direction vector from shooting point to target_position and x-axis
	#this is more accurate than rotation of gun which is offset
	new_bullet.global_rotation = (target.global_position - spawn_position).angle()
	
	gun_shoot_sound.play()
	muzzle_flash.flash()

func increase_fire_rate() -> void:
	timer.wait_time -= 0.07

func _on_timer_timeout() -> void:
	shoot()
