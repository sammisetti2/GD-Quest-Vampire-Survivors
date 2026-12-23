extends SceneTree
## Headless checks for the slime spawn cap:
## `Game.spawn_mob()` never lets the number of living slimes exceed MAX_SLIMES.
##
## Run with:
##   godot --headless --path . --script res://tools/test_slime_cap.gd

const GAME_SCENE: PackedScene = preload("res://scenes/game.tscn")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	create_timer(30.0).timeout.connect(_on_watchdog)

	var game := GAME_SCENE.instantiate() as Game
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame

	(game.get_node("MobSpawnTimer") as Timer).stop()
	(game.get_node("SnowmanSpawnTimer") as Timer).stop()

	_check(game.MAX_SLIMES == 100, "slime cap is 100")
	_check(_count_slimes() == 0, "test starts with no slimes")

	# A huge wave is clamped to the cap.
	game.spawn_mob(150)
	_check(_count_slimes() == 100, "spawning 150 slimes stops at the cap of 100")
	_check(game.mobs.get_child_count() == 100, "exactly 100 slime nodes were added")

	# Further spawns do nothing while the cap is reached.
	game.spawn_mob(3)
	_check(_count_slimes() == 100, "spawning while at the cap adds no slimes")

	# Killing a slime frees a slot, and the next wave only fills up to the cap.
	var victim: Node = get_nodes_in_group("slimes")[0]
	victim.take_damage()
	victim.take_damage()
	await process_frame
	await process_frame
	_check(_count_slimes() == 99, "killing a slime removes it from the living count")

	game.spawn_mob(5)
	_check(_count_slimes() == 100, "the next wave refills the single freed slot without exceeding 100")

	# The slime cap does not block snowman spawns.
	game.spawn_snowman()
	_check(game.mobs.get_node_or_null("Snowman Mob") != null, "snowman spawns even when the slime cap is reached")
	_check(_count_slimes() == 100, "snowman spawn does not change the slime count")

	# Waves of 3 stop cleanly on the cap (100 is not a multiple of 3).
	for i in 5:
		game.spawn_mob(3)
	_check(_count_slimes() == 100, "repeated waves never push the slime count past 100")

	var music := game.get_node_or_null("Music") as AudioStreamPlayer
	if music:
		music.stop()
	game.queue_free()
	await process_frame
	await process_frame

	if _failures.is_empty():
		print("All slime cap checks passed.")
		quit(0)
	else:
		print("%d check(s) failed: %s" % [_failures.size(), ", ".join(_failures)])
		quit(1)


func _count_slimes() -> int:
	var count := 0
	for slime in get_nodes_in_group("slimes"):
		if not slime.is_queued_for_deletion():
			count += 1
	return count


func _on_watchdog() -> void:
	push_error("Slime cap test timed out.")
	quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: %s" % message)
	else:
		_failures.append(message)
		push_error("FAIL: %s" % message)
