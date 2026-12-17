extends SceneTree
## Headless smoke test for the survival timer, experience drops, leveling, and restart flow.
##
## Run with:
##   godot --headless --path . --script res://tools/test_game_loop.gd

const GAME_SCENE: PackedScene = preload("res://scenes/game.tscn")
const EXPECTED_SURVIVAL_TIME: float = 600.0

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := GAME_SCENE.instantiate() as Game
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame

	var survival_timer := game.get_node("SurvivalTimer") as Timer
	var player := game.get_node("Player") as Player
	var hud := game.get_node("HUDLayer/HUD") as GameHUD
	var end_screen := game.get_node("EndScreen") as CanvasLayer
	var end_title := game.get_node("EndScreen/ColorRect/Center/EndTitle") as Label
	var end_stats := game.get_node("EndScreen/ColorRect/Center/EndStats") as Label
	var restart_button := game.get_node("EndScreen/ColorRect/Center/RestartButton") as Button

	_check(is_equal_approx(survival_timer.wait_time, EXPECTED_SURVIVAL_TIME), "survival timer is set to 10 minutes")
	_check(hud.timer_label.text == "10:00", "HUD timer starts at 10:00")
	_check(player.level == 1 and player.experience == 0, "player starts at level 1 with no experience")
	_check(hud.level_label.text == "LV 1", "HUD level label starts at LV 1")
	_check(is_equal_approx(hud.experience_bar.value, 0.0), "HUD experience bar starts empty")
	_check(not end_screen.visible, "end screen starts hidden")

	hud.update_time_left(59.2)
	_check(hud.timer_label.text == "01:00", "timer formats 59.2 seconds as 01:00")
	hud.update_time_left(0.0)
	_check(hud.timer_label.text == "00:00", "timer formats 0 seconds as 00:00")

	var pickups := game.get_node("Pickups")
	var pickup_count_before := pickups.get_child_count()
	var mob := game.get_node("Mobs").get_child(0) as CharacterBody2D
	mob.set("health", 1)
	mob.call("take_damage")
	await process_frame
	await process_frame
	_check(pickups.get_child_count() == pickup_count_before + 1, "defeated enemy drops an experience pickup")

	var pickup := pickups.get_child(pickups.get_child_count() - 1) as ExperiencePickup
	_check(pickup.experience_amount == 1, "slime drops 1 experience")
	pickup.body_entered.emit(player)
	await process_frame
	_check(player.experience == 1, "collecting the pickup grants experience")
	_check(absf(hud.experience_bar.value - 100.0 / 3.0) < 0.05, "HUD experience bar fills to one third")
	_check(not is_instance_valid(pickup), "collected pickup is removed")

	player.add_experience(2)
	await process_frame
	_check(player.level == 2 and player.experience == 0, "3 experience reaches level 2")
	_check(hud.level_label.text == "LV 2", "HUD level label updates on level up")
	_check(is_equal_approx(hud.experience_bar.value, 0.0), "HUD experience bar resets after level up")

	player.add_experience(3)
	await process_frame
	_check(is_equal_approx(hud.experience_bar.value, 50.0), "HUD experience bar shows partial progress")

	player.add_experience(100000)
	await process_frame
	_check(player.level == 10, "player level is capped at 10")
	_check(hud.level_label.text == "LV 10 MAX", "HUD shows the max level label")
	_check(is_equal_approx(hud.experience_bar.value, hud.experience_bar.max_value), "HUD experience bar is full at max level")
	player.add_experience(50)
	_check(player.level == 10, "experience at max level does not increase level further")
	_check(not end_screen.visible and not paused, "game is still running before the win check")

	var pickup_count_before_snowman := pickups.get_child_count()
	var snowman := game.get_node("Snowman Mob") as CharacterBody2D
	snowman.set("health", 1)
	snowman.call("take_damage")
	await process_frame
	await process_frame
	_check(pickups.get_child_count() == pickup_count_before_snowman + 1, "defeated snowman drops an experience pickup")
	var snowman_pickup := pickups.get_child(pickups.get_child_count() - 1) as ExperiencePickup
	_check(snowman_pickup.experience_amount == 3, "snowman drops 3 experience")

	survival_timer.start(0.2)
	await create_timer(0.5).timeout
	await process_frame
	_check(paused, "survival timer timeout pauses the game")
	_check(end_screen.visible, "win screen is shown on timeout")
	_check(end_title.text == "You Survived!", "win screen title is shown")
	_check(end_stats.text.begins_with("Survived "), "win screen shows the survival time")
	_check(restart_button.has_focus(), "Restart button receives focus on the end screen")
	_check(end_screen.process_mode == Node.PROCESS_MODE_ALWAYS, "end screen keeps processing while paused")
	_check(restart_button.can_process(), "Restart button can process while paused")

	var old_game_id := game.get_instance_id()
	await _press_enter()
	await process_frame
	await process_frame
	await process_frame
	_check(not paused, "pressing Enter on the focused Restart button unpauses the game")
	game = current_scene as Game
	_check(game != null and game.get_instance_id() != old_game_id, "restarting after a win reloads the game scene")
	_check(game != null, "reloaded game exists after a win")

	if game != null:
		end_screen = game.get_node("EndScreen") as CanvasLayer
		end_title = game.get_node("EndScreen/ColorRect/Center/EndTitle") as Label
		end_stats = game.get_node("EndScreen/ColorRect/Center/EndStats") as Label
		restart_button = game.get_node("EndScreen/ColorRect/Center/RestartButton") as Button
		player = game.get_node("Player") as Player
		hud = game.get_node("HUDLayer/HUD") as GameHUD
		survival_timer = game.get_node("SurvivalTimer") as Timer

		_check(not end_screen.visible, "end screen is hidden after restart")
		_check(player.health == Player.MAX_HEALTH, "player health is restored after restart")
		_check(player.level == 1 and player.experience == 0, "player level is reset after restart")
		_check(hud.level_label.text == "LV 1", "HUD level label is reset after restart")
		_check(is_equal_approx(hud.experience_bar.value, 0.0), "HUD experience bar is reset after restart")
		_check(is_equal_approx(survival_timer.wait_time, EXPECTED_SURVIVAL_TIME), "survival timer is reset after restart")

		player.health = 10.0
		player.take_damage()
		await process_frame
		await process_frame
		_check(paused, "dying pauses the game")
		_check(end_screen.visible, "game over screen is shown on death")
		_check(end_title.text == "Game Over", "game over title is shown on death")
		_check(end_stats.text.begins_with("Survived "), "game over screen shows the survival time")

		var dead_game_id := game.get_instance_id()
		await _click_control(restart_button)
		await process_frame
		await process_frame
		await process_frame
		_check(not paused, "clicking the Restart button after game over unpauses the game")
		var final_game := current_scene as Game
		_check(final_game != null and final_game.get_instance_id() != dead_game_id, "clicking Restart after game over reloads the game scene")

		if final_game != null:
			var music := final_game.get_node_or_null("Music") as AudioStreamPlayer
			if music:
				music.stop()
			final_game.queue_free()
			await process_frame
			await process_frame

	if _failures.is_empty():
		print("All checks passed.")
		quit(0)
	else:
		print("%d check(s) failed: %s" % [_failures.size(), ", ".join(_failures)])
		quit(1)


func _press_enter() -> void:
	var press := InputEventKey.new()
	press.keycode = KEY_ENTER
	press.physical_keycode = KEY_ENTER
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame

	var release := InputEventKey.new()
	release.keycode = KEY_ENTER
	release.physical_keycode = KEY_ENTER
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame


func _click_control(control: Control) -> void:
	var click_position := control.get_global_rect().get_center()

	var motion := InputEventMouseMotion.new()
	motion.position = click_position
	motion.global_position = click_position
	root.push_input(motion, true)
	await process_frame

	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	press.position = click_position
	press.global_position = click_position
	root.push_input(press, true)
	await process_frame

	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = click_position
	release.global_position = click_position
	root.push_input(release, true)
	await process_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: %s" % message)
	else:
		_failures.append(message)
		push_error("FAIL: %s" % message)
