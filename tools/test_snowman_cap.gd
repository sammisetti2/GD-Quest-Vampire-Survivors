extends SceneTree
## Headless checks for the snowman spawn cap:
## `Game.spawn_snowman()` never lets the number of living snowmen exceed MAX_SNOWMEN.
##
## Run with:
##   godot --headless --path . --script res://tools/test_snowman_cap.gd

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

	_check(game.MAX_SNOWMEN == 8, "snowman cap is 8")
	_check(_count_snowmen() == 0, "test starts with no snowmen")

	# Spawning past the cap is ignored.
	for i in 12:
		game.spawn_snowman()
	_check(_count_snowmen() == 8, "spawning 12 snowmen stops at the cap of 8")
	_check(game.mobs.get_child_count() == 8, "exactly 8 snowman nodes were added")

	game.spawn_snowman()
	_check(_count_snowmen() == 8, "spawning while at the snowman cap adds no snowmen")

	# Killing a snowman frees a slot for the next spawn.
	var victim: Node = get_nodes_in_group("snowmen")[0]
	victim.call("take_damage")
	victim.call("take_damage")
	victim.call("take_damage")
	await process_frame
	await process_frame
	_check(_count_snowmen() == 7, "killing a snowman removes it from the living count")

	game.spawn_snowman()
	_check(_count_snowmen() == 8, "the next snowman refills the freed slot")

	# The snowman cap does not block slime spawns.
	game.spawn_mob(3)
	_check(_count_snowmen() == 8, "slime spawns do not change the snowman count")
	_check(get_nodes_in_group("slimes").size() == 3, "slimes still spawn while the snowman cap is reached")

	var music := game.get_node_or_null("Music") as AudioStreamPlayer
	if music:
		music.stop()
	game.queue_free()
	await process_frame
	await process_frame

	if _failures.is_empty():
		print("All snowman cap checks passed.")
		quit(0)
	else:
		print("%d check(s) failed: %s" % [_failures.size(), ", ".join(_failures)])
		quit(1)


func _count_snowmen() -> int:
	var count := 0
	for snowman in get_nodes_in_group("snowmen"):
		if not snowman.is_queued_for_deletion():
			count += 1
	return count


func _on_watchdog() -> void:
	push_error("Snowman cap test timed out.")
	quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: %s" % message)
	else:
		_failures.append(message)
		push_error("FAIL: %s" % message)
