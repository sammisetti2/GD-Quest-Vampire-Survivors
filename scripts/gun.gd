extends Area2D

const BULLET = preload("res://scenes/bullet.tscn")
@onready var shooting_point: Marker2D = $WeaponPivot/Pistol/ShootingPoint
@onready var muzzle_flash: Node2D = $WeaponPivot/Pistol/ShootingPoint/MuzzleFlash
@onready var gun_shoot_sound: AudioStreamPlayer2D = $WeaponPivot/Pistol/GunShootSound
@onready var timer: Timer = $Timer

var target: CharacterBody2D


func _physics_process(delta: float) -> void:
	target = get_nearest_enemy()
	if target:
		look_at(target.global_position)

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
	if target:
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
