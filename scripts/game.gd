class_name Game
extends Node2D

const MOB_SCENE = preload("res://scenes/mob.tscn")
const SNOWMAN_SCENE = preload("res://scenes/snowman_mob.tscn")
const EXPERIENCE_PICKUP_SCENE = preload("res://scenes/experience_pickup.tscn")
const HEALTH_PICKUP_SCENE = preload("res://scenes/health_pickup.tscn")

const SNOWMAN_SPAWN_INTERVAL: float = 30.0
const SNOWMAN_SPAWN_INTERVAL_STEP: float = 3.0
const SNOWMAN_SPAWN_INTERVAL_MIN: float = 18.0
const SNOWMAN_LEVELS_PER_STEP: int = 2
const MAX_SLIMES: int = 100
const MAX_SNOWMEN: int = 8

@onready var path_follow_2d: PathFollow2D = %PathFollow2D
@onready var mobs: Node2D = $Mobs
@onready var pickups: Node2D = $Pickups
@onready var projectiles: Node2D = $Projectiles
@onready var effects: Node2D = $Effects
@onready var player: Player = $Player
@onready var hud: GameHUD = $HUDLayer/HUD
@onready var end_screen: CanvasLayer = $EndScreen
@onready var end_title: Label = %EndTitle
@onready var end_stats: Label = %EndStats
@onready var restart_button: Button = %RestartButton
@onready var survival_timer: Timer = $SurvivalTimer
@onready var snowman_spawn_timer: Timer = $SnowmanSpawnTimer

var _game_ended: bool = false


func _ready() -> void:
	player.experience_changed.connect(hud.update_experience)
	player.sword_cooldown_changed.connect(hud.update_sword_cooldown)
	player.sword_unlocked_changed.connect(hud.set_sword_unlocked)
	player.level_changed.connect(_on_player_level_changed)
	player.sword_throw.cooldown_changed.connect(hud.update_sword_throw_cooldown)
	player.sword_throw.unlocked_changed.connect(hud.set_sword_throw_unlocked)
	player.sword_throw.combo_changed.connect(hud.set_sword_throw_combo)
	player.sword_ultimate.cooldown_changed.connect(hud.update_sword_ultimate_cooldown)
	player.sword_ultimate.unlocked_changed.connect(hud.set_sword_ultimate_unlocked)
	hud.set_sword_unlocked(player.sword_spin.unlocked)
	hud.set_sword_throw_unlocked(player.sword_throw.unlocked)
	hud.set_sword_ultimate_unlocked(player.sword_ultimate.unlocked)
	_apply_snowman_spawn_interval(player.level)
	hud.update_experience(player.experience, player.experience_to_next_level, player.level)
	hud.update_time_left(survival_timer.time_left)


func _process(_delta: float) -> void:
	if not _game_ended:
		hud.update_time_left(survival_timer.time_left)


func spawn_mob(number: int) -> void:
	var slimes_alive := _count_living(&"slimes")
	var to_spawn: int = clampi(MAX_SLIMES - slimes_alive, 0, number)
	for i in range(to_spawn, 0, -1):
		var new_mob = MOB_SCENE.instantiate()
		path_follow_2d.progress_ratio = randf()
		mobs.add_child(new_mob)
		new_mob.global_position = path_follow_2d.global_position


func spawn_snowman() -> void:
	if _count_living(&"snowmen") >= MAX_SNOWMEN:
		return

	#instantiating object from preloaded resource
	#adding it to scenetree
	var new_snowman = SNOWMAN_SCENE.instantiate()
	mobs.add_child(new_snowman)
	
	#getting a random point on the path2d
	#setting global position of new object on that position on path2d
	path_follow_2d.progress_ratio = randf()
	new_snowman.global_position = path_follow_2d.global_position


func _count_living(group: StringName) -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group(group):
		if not node.is_queued_for_deletion():
			count += 1
	return count


func add_projectile(projectile: Node2D) -> void:
	projectiles.add_child(projectile)


func add_effect(effect: Node2D) -> void:
	effects.add_child(effect)


func spawn_experience_pickup(experience_position: Vector2, amount: int) -> void:
	# Enemies can die inside a physics callback (for example, a bullet hit),
	# so defer adding the pickup until physics queries finish flushing.
	_spawn_experience_pickup.call_deferred(experience_position, amount)


func _spawn_experience_pickup(experience_position: Vector2, amount: int) -> void:
	var new_pickup := EXPERIENCE_PICKUP_SCENE.instantiate() as ExperiencePickup
	new_pickup.experience_amount = amount
	pickups.add_child(new_pickup)

	var scatter := Vector2(randf_range(-20.0, 20.0), randf_range(-20.0, 20.0))
	new_pickup.global_position = experience_position + scatter


func spawn_health_pickup(health_position: Vector2) -> void:
	# Enemies can die inside a physics callback (for example, a bullet hit),
	# so defer adding the pickup until physics queries finish flushing.
	_spawn_health_pickup.call_deferred(health_position)


func _spawn_health_pickup(health_position: Vector2) -> void:
	var new_pickup := HEALTH_PICKUP_SCENE.instantiate() as Area2D
	pickups.add_child(new_pickup)

	var scatter := Vector2(randf_range(-20.0, 20.0), randf_range(-20.0, 20.0))
	new_pickup.global_position = health_position + scatter


func _on_timer_timeout() -> void:
	spawn_mob(3)


func _on_snowman_spawn_timer_timeout() -> void:
	spawn_snowman()


func _on_player_level_changed(new_level: int) -> void:
	_apply_snowman_spawn_interval(new_level)


func _apply_snowman_spawn_interval(level: int) -> void:
	var interval := _snowman_spawn_interval(level)
	snowman_spawn_timer.wait_time = interval
	if not snowman_spawn_timer.is_stopped() and snowman_spawn_timer.time_left > interval:
		snowman_spawn_timer.start(interval)


func _snowman_spawn_interval(level: int) -> float:
	var steps: int = maxi(level - 1, 0) / SNOWMAN_LEVELS_PER_STEP
	return maxf(SNOWMAN_SPAWN_INTERVAL - SNOWMAN_SPAWN_INTERVAL_STEP * steps, SNOWMAN_SPAWN_INTERVAL_MIN)


func _on_survival_timer_timeout() -> void:
	_end_game(true)


func _on_player_game_over() -> void:
	_end_game(false)


func _on_restart_button_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _end_game(won: bool) -> void:
	if _game_ended:
		return

	_game_ended = true
	var remaining_time := survival_timer.time_left
	var survived_time := survival_timer.wait_time - remaining_time
	survival_timer.stop()

	hud.update_time_left(0.0 if won else remaining_time)

	end_title.text = "You Survived!" if won else "Game Over"
	end_title.modulate = Color(1.0, 0.85, 0.25) if won else Color(1.0, 0.4, 0.45)
	end_stats.text = "Survived %s" % _format_time(survived_time)
	end_screen.show()
	restart_button.grab_focus()
	get_tree().paused = true


func _format_time(seconds: float) -> String:
	var total_seconds := maxi(floori(seconds), 0)
	return "%02d:%02d" % [total_seconds / 60, total_seconds % 60]
