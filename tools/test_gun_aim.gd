extends SceneTree
## Headless checks for smooth gun target switching:
## the gun tweens onto newly acquired targets instead of snapping, turns the
## shortest way around, keeps tracking after the tween, and handles a target
## being freed or missing.
##
## Run with:
##   godot --headless --path . --script res://tools/test_gun_aim.gd

const GAME_SCENE: PackedScene = preload("res://scenes/game.tscn")
const MOB_SCENE: PackedScene = preload("res://scenes/mob.tscn")

const SWITCH_TIME: float = 0.5

var _failures: Array[String] = []
var _game: Game
var _gun


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	create_timer(30.0).timeout.connect(_on_watchdog)

	_game = GAME_SCENE.instantiate() as Game
	root.add_child(_game)
	current_scene = _game
	await process_frame
	await process_frame

	(_game.get_node("MobSpawnTimer") as Timer).stop()
	(_game.get_node("SnowmanSpawnTimer") as Timer).stop()

	var player := _game.player
	player.set_physics_process(false)
	_gun = player.get_node("Gun")
	(_gun.get_node("Timer") as Timer).stop()

	_check(is_equal_approx(_gun.target_switch_time, 0.2), "gun has a 0.2 s default target switch time")

	var start_pos: Vector2 = _gun.global_position

	# First acquisition tweens from the current rotation instead of snapping.
	var mob_a := _spawn_parked_mob(start_pos + Vector2(200, 200))
	var desired_a: float = (mob_a.global_position - start_pos).angle()
	_check(await _wait_for_target(mob_a), "gun acquires the first enemy in range")
	var rot_on_acquire: float = _gun.global_rotation
	_check(absf(angle_difference(rot_on_acquire, desired_a)) > 0.3, "gun does not snap onto a newly acquired target")
	await _wait_physics_frames(_frames_for(0.3))
	_check(absf(angle_difference(_gun.global_rotation, desired_a)) < 0.01, "gun finishes turning onto the first target")

	# Switching to a closer target tweens smoothly over target_switch_time.
	_gun.target_switch_time = SWITCH_TIME
	var initial_rotation: float = _gun.global_rotation
	var mob_b := _spawn_parked_mob(start_pos + Vector2(0, -100))
	var desired_b: float = (mob_b.global_position - start_pos).angle()
	_check(await _wait_for_target(mob_b), "gun switches to a closer enemy")
	var rot_on_switch: float = _gun.global_rotation
	_check(absf(angle_difference(rot_on_switch, initial_rotation)) < 0.35, "switching targets starts from the current rotation")
	_check(absf(angle_difference(rot_on_switch, desired_b)) > 0.5, "gun does not snap to the new target direction")

	await _wait_physics_frames(6)
	var mid_rotation: float = _gun.global_rotation
	var switch_total: float = angle_difference(rot_on_switch, desired_b)
	var switch_so_far: float = angle_difference(rot_on_switch, mid_rotation)
	_check(signf(switch_so_far) == signf(switch_total) and absf(switch_total) > 0.5, "gun turns toward the new target the short way")
	_check(absf(switch_so_far) > 0.1, "gun rotation changes during the switch tween")
	_check(absf(switch_so_far) < absf(switch_total) - 0.1, "gun is still mid-turn before the switch tween finishes")

	await _wait_physics_frames(_frames_for(SWITCH_TIME))
	_check(absf(angle_difference(_gun.global_rotation, desired_b)) < 0.01, "gun finishes the tween on the new target")
	_check(_gun.get("_aim_tween") == null, "switch tween is cleared once it finishes")

	# After the tween ends, the gun still tracks the target's movement directly.
	mob_b.global_position = start_pos + Vector2(180, 180)
	var desired_moved: float = (mob_b.global_position - start_pos).angle()
	await _wait_physics_frames(3)
	_check(absf(angle_difference(_gun.global_rotation, desired_moved)) < 0.01, "gun keeps tracking a target after the switch tween ends")

	# Freeing every target leaves the gun holding its current rotation.
	mob_a.queue_free()
	mob_b.queue_free()
	await _wait_physics_frames(4)
	_check(_gun.get("target") == null, "gun clears its target when all enemies are gone")
	_check(absf(angle_difference(_gun.global_rotation, desired_moved)) < 0.01, "gun holds its rotation when there is no target")

	# A switch that wraps across the -PI/PI boundary still turns the short way.
	_gun.global_rotation = 3.0
	_gun.target_switch_time = SWITCH_TIME
	var mob_c := _spawn_parked_mob(start_pos + Vector2(-300, -40))
	var desired_c: float = (mob_c.global_position - start_pos).angle()
	_check(desired_c < -2.9, "wrap test target sits just past -PI on the far side")
	_check(await _wait_for_target(mob_c), "gun acquires a target on the far side of -PI/PI")
	var rot_before_c: float = _gun.global_rotation
	_check(absf(angle_difference(rot_before_c, 3.0)) < 0.2, "gun starts the wrap switch near +PI")
	await _wait_physics_frames(8)
	var mid_wrap: float = _gun.global_rotation
	var wrap_total: float = angle_difference(rot_before_c, desired_c)
	var wrap_so_far: float = angle_difference(rot_before_c, mid_wrap)
	_check(wrap_so_far > 0.05 and wrap_total > 0.05, "wrap switch rotates the short way across +PI instead of reversing")
	_check(wrap_so_far < wrap_total - 0.02, "wrap switch is still mid-turn before its tween finishes")
	await _wait_physics_frames(_frames_for(SWITCH_TIME))
	_check(absf(angle_difference(_gun.global_rotation, desired_c)) < 0.01, "wrap switch lands on the far-side target")

	# Freeing the only target again holds the final rotation.
	mob_c.queue_free()
	await _wait_physics_frames(4)
	_check(_gun.get("target") == null, "gun clears its far-side target when it is freed")
	_check(absf(angle_difference(_gun.global_rotation, desired_c)) < 0.01, "gun holds its far-side rotation with no target")

	# A zero switch time snaps immediately for anyone who wants instant aiming.
	_gun.target_switch_time = 0.0
	var mob_d := _spawn_parked_mob(start_pos + Vector2(200, 0))
	var desired_d: float = (mob_d.global_position - start_pos).angle()
	_check(await _wait_for_target(mob_d), "gun acquires a target with instant switching enabled")
	_check(absf(angle_difference(_gun.global_rotation, desired_d)) < 0.01, "zero switch time snaps directly onto the target")
	_check(_gun.get("_aim_tween") == null, "zero switch time creates no tween")

	# Shooting with no target does nothing and does not error.
	mob_d.queue_free()
	await _wait_physics_frames(4)
	_check(_gun.get("target") == null, "gun has no target after the last enemy is freed")
	_gun.shoot()
	_check(_game.projectiles.get_child_count() == 0, "shooting without a target spawns no bullet")

	var music := _game.get_node_or_null("Music") as AudioStreamPlayer
	if music:
		music.stop()
	_game.queue_free()
	await process_frame
	await process_frame

	if _failures.is_empty():
		print("All gun aim checks passed.")
		quit(0)
	else:
		print("%d check(s) failed: %s" % [_failures.size(), ", ".join(_failures)])
		quit(1)


func _spawn_parked_mob(world_position: Vector2) -> CharacterBody2D:
	var mob := MOB_SCENE.instantiate() as CharacterBody2D
	_game.mobs.add_child(mob)
	mob.global_position = world_position
	mob.set_physics_process(false)
	return mob


func _wait_for_target(expected: Variant, max_frames: int = 30) -> bool:
	for i in max_frames:
		await physics_frame
		if _gun.get("target") == expected:
			return true
	return _gun.get("target") == expected


func _wait_physics_frames(count: int) -> void:
	for i in count:
		await physics_frame


func _frames_for(seconds: float) -> int:
	return int(ceilf(seconds * Engine.physics_ticks_per_second))


func _on_watchdog() -> void:
	push_error("Gun aim test timed out.")
	quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: %s" % message)
	else:
		_failures.append(message)
		push_error("FAIL: %s" % message)
