extends SceneTree
## Headless checks for transient object routing:
## bullets, snowballs, thrown swords, and smoke go into the dedicated
## non-y-sorted Projectiles/Effects containers instead of y-sorted roots.
##
## Run with:
##   godot --headless --path . --script res://tools/test_transients.gd

const GAME_SCENE: PackedScene = preload("res://scenes/game.tscn")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	create_timer(20.0).timeout.connect(_on_watchdog)

	var game := GAME_SCENE.instantiate() as Game
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame

	(game.get_node("MobSpawnTimer") as Timer).stop()
	(game.get_node("SnowmanSpawnTimer") as Timer).stop()

	var projectiles: Node2D = game.projectiles
	var effects: Node2D = game.effects
	_check(projectiles != null and projectiles.name == "Projectiles", "Game has a Projectiles container")
	_check(effects != null and effects.name == "Effects", "Game has an Effects container")
	_check(not projectiles.y_sort_enabled, "Projectiles container is not y-sorted")
	_check(not effects.y_sort_enabled, "Effects container is not y-sorted")
	_check(projectiles.z_index > 0 and effects.z_index > 0, "transient containers draw above the game layer")
	_check(projectiles.get_parent() == game and effects.get_parent() == game, "transient containers are direct children of Game")

	var player := game.get_node("Player") as Player
	var gun = player.get_node("Gun")
	(gun.get_node("Timer") as Timer).stop()

	# Bullet -> Projectiles
	var mob := preload("res://scenes/mob.tscn").instantiate() as CharacterBody2D
	game.mobs.add_child(mob)
	gun.target = mob
	gun.shoot()
	_check(projectiles.get_child_count() == 1 and projectiles.get_child(0).name == "Bullet", "gun bullets are added to Projectiles")
	_check(not _has_child_named(game, "Bullet"), "bullets are not added to the y-sorted Game root")

	# Snowball -> Projectiles
	game.spawn_snowman()
	var snowman = game.mobs.get_node_or_null("Snowman Mob")
	_check(snowman != null, "snowman spawned")
	if snowman != null:
		(snowman.get_node("Timer") as Timer).stop()
		snowman.shoot()
		_check(projectiles.get_child_count() == 2 and projectiles.get_child(1).name == "enemy_projectile", "snowballs are added to Projectiles")
		_check(not _has_child_named(game, "enemy_projectile"), "snowballs are not added to the y-sorted Game root")

	# Thrown sword -> Projectiles
	player.sword_throw.launch_direction = Vector2.RIGHT
	player.sword_throw._fire()
	_check(projectiles.get_child_count() == 3 and projectiles.get_child(2) is SwordProjectile, "thrown swords are added to Projectiles")
	_check(not _has_child_named(game, "SwordProjectile"), "thrown swords are not added to the y-sorted Game root")

	# Smoke -> Effects
	mob.call("take_damage")
	mob.call("take_damage")
	_check(effects.get_child_count() == 1 and effects.get_child(0).name == "SmokeExplosion", "mob death smoke is added to Effects")
	_check(not _has_child_named(game.mobs, "SmokeExplosion"), "smoke is not added to the y-sorted Mobs container")

	var music := game.get_node_or_null("Music") as AudioStreamPlayer
	if music:
		music.stop()
	game.queue_free()
	await process_frame
	await process_frame

	if _failures.is_empty():
		print("All transient container checks passed.")
		quit(0)
	else:
		print("%d check(s) failed: %s" % [_failures.size(), ", ".join(_failures)])
		quit(1)


func _has_child_named(parent: Node, child_name: String) -> bool:
	for child in parent.get_children():
		if child.name == child_name:
			return true
	return false


func _on_watchdog() -> void:
	push_error("Transient container test timed out.")
	quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: %s" % message)
	else:
		_failures.append(message)
		push_error("FAIL: %s" % message)
