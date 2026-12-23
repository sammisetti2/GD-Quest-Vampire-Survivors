extends SceneTree
## Headless test for the hotbar action 4 ultimate ability.
##
## Run with:
##   godot --headless --path . --script res://tools/test_sword_ultimate.gd

const GAME_SCENE: PackedScene = preload("res://scenes/game.tscn")
const MOB_SCENE: PackedScene = preload("res://scenes/mob.tscn")
const CLOCK_DIRECTIONS: Array[Vector2] = [
	Vector2(0.0, -1.0),
	Vector2(1.0, 0.0),
	Vector2(0.0, 1.0),
	Vector2(-1.0, 0.0),
]

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	create_timer(45.0).timeout.connect(_on_watchdog)

	var game := GAME_SCENE.instantiate() as Game
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame

	var player := game.get_node("Player") as Player
	var hud := game.get_node("HUDLayer/HUD") as GameHUD
	var ultimate := player.sword_ultimate

	# Normalize the player to a fresh level-1 state so the test does not depend
	# on the scene's default level or the current MAX_LEVEL value.
	player.level = 1
	player.experience = 0
	player.experience_to_next_level = Player.EXPERIENCE_PER_LEVEL
	ultimate.apply_player_level(1, Player.MAX_LEVEL)

	# Locked below level 8.
	_check(player.level == 1, "test starts with the player at level 1")
	_check(not ultimate.unlocked, "ultimate starts locked at level 1")
	_check(ultimate.unlock_level == 8, "ultimate unlocks at level 8")
	_check(hud.sword_ultimate_lock_label.visible, "HUD shows the lock label while locked")
	_check(hud.sword_ultimate_lock_label.text == "LV 8", "lock label shows LV 8")
	_check(not hud.sword_ultimate_key_label.visible, "HUD hides the R key label while locked")
	_check(hud.sword_ultimate_key_label.text == "R", "key label shows R")
	_check(not ultimate.try_activate(), "ultimate cannot be activated while locked")

	var unlock_signals: Array[bool] = []
	ultimate.unlocked_changed.connect(func(is_unlocked: bool) -> void: unlock_signals.append(is_unlocked))

	# Level 7 is still locked.
	player.add_experience(126)
	_check(player.level == 7, "126 experience reaches level 7")
	_check(not ultimate.unlocked, "ultimate stays locked at level 7")
	_check(not ultimate.try_activate(), "ultimate cannot be activated at level 7")
	_check(unlock_signals.is_empty(), "no unlock signal fires before level 8")

	# Level 8 unlocks it.
	player.add_experience(42)
	_check(player.level == 8, "additional experience reaches level 8")
	_check(ultimate.unlocked, "ultimate unlocks at level 8")
	_check(unlock_signals == [true], "unlocking emits unlocked_changed(true)")
	_check(not hud.sword_ultimate_lock_label.visible, "HUD hides the lock label once unlocked")
	_check(hud.sword_ultimate_key_label.visible, "HUD shows the R key label once unlocked")
	_check(is_equal_approx(ultimate.cooldown, ultimate.cooldown_at_unlock), "cooldown starts at the unlock value")

	# Pressing R (Hotbar Action 4) activates the ultimate, spawning four slashes
	# as children of the player at the 12, 3, 6 and 9 o'clock positions.
	var center := ultimate.global_position
	await _press_r()
	await _press_r_release()

	var slashes: Array[SwordUltimateSlash] = []
	for child in player.get_children():
		if child is SwordUltimateSlash:
			slashes.append(child)
	var root_slashes := 0
	for child in game.get_children():
		if child is SwordUltimateSlash:
			root_slashes += 1
	_check(slashes.size() == 4, "activation spawns four spinning slashes")
	_check(root_slashes == 0, "slashes are not added to the scene root")
	for slash in slashes:
		_check(slash.get_parent() == player, "each slash is a child of the player")
	_check(ultimate._cooldown_left > 0.0, "activation starts the ultimate cooldown")
	_check(hud.sword_ultimate_cooldown_shade.visible, "HUD shows the cooldown shade")
	_check(hud.sword_ultimate_cooldown_label.visible, "HUD shows the cooldown label")
	_check(hud.sword_ultimate_cooldown_label.text == "%.1f" % ultimate.cooldown_at_unlock, "HUD cooldown label starts at the full cooldown")
	_check(not ultimate.try_activate(), "ultimate cannot be reactivated while cooling down")

	# `_origin` is in the player's local space; the ultimate node sits at the
	# player's torso center.
	var local_center: Vector2 = ultimate.position
	var expected_start: Array[Vector2] = []
	for direction in CLOCK_DIRECTIONS:
		expected_start.append(local_center + direction * ultimate.start_radius)
	for slash in slashes:
		var matched_clock_position := false
		for expected in expected_start:
			if slash._origin.distance_to(expected) < 0.01:
				matched_clock_position = true
		_check(matched_clock_position, "a slash starts on a 12/3/6/9 o'clock clock position")
		_check(slash._direction.is_equal_approx((slash._origin - local_center).normalized()), "each slash travels straight away from the player")
		_check(is_equal_approx(slash._spin_duration, ultimate.spin_duration), "slash holds position for the spin duration")

	# Park a stationary enemy at the 3 o'clock slash's destination.
	var right_destination: Vector2 = center + Vector2.RIGHT * (ultimate.start_radius + ultimate.travel_distance)
	var mob := MOB_SCENE.instantiate() as CharacterBody2D
	game.get_node("Mobs").add_child(mob)
	mob.set_physics_process(false)
	mob.global_position = right_destination
	mob.set("health", 20)
	# Keep the player's gun from finishing the parked dummy.
	(player.Gun.get_node("Timer") as Timer).stop()
	await process_frame

	var right_slash: SwordUltimateSlash = null
	for slash in slashes:
		if slash._direction.is_equal_approx(Vector2.RIGHT):
			right_slash = slash
	_check(right_slash != null, "one slash travels to the right (3 o'clock)")
	if right_slash != null:
		# Travel outward, then hold and keep spinning.
		var rotation_before: float = right_slash.spin.rotation
		var position_before: Vector2 = right_slash.global_position
		await create_timer(ultimate.travel_time + 0.15).timeout
		_check(right_slash.global_position.distance_to(right_destination) < 1.0, "right slash reaches its outward destination")
		_check(right_slash.spin.rotation > rotation_before, "slash spins while travelling outward")
		_check(right_slash._elapsed < ultimate.travel_time + ultimate.spin_duration, "slash is still spinning in place")

		_check(int(mob.get("health")) < 20, "a slash damages an enemy inside its hitbox")

		position_before = right_slash.global_position
		rotation_before = right_slash.spin.rotation
		await create_timer(1.0).timeout
		_check(right_slash.global_position.distance_to(position_before) < 0.001, "slash spins in place without drifting")
		_check(right_slash.spin.rotation > rotation_before + 1.0, "slash keeps spinning while in place")

		# Slashes are parented to the player, so moving the player carries them along.
		var player_offset := Vector2(-40.0, 25.0)
		var slash_position_before_move: Vector2 = right_slash.global_position
		player.global_position += player_offset
		mob.global_position += player_offset
		await physics_frame
		await physics_frame
		_check(right_slash.global_position.distance_to(slash_position_before_move + player_offset) < 0.01, "slash follows the player when the player moves")
		_check(right_slash.get_parent() == player, "slash stays parented to the player")
		await create_timer(0.5).timeout
		_check(right_slash.global_position.distance_to(slash_position_before_move + player_offset) < 0.01, "slash keeps its offset while spinning in place after following the player")

		# Still alive after ~4 seconds of holding, gone shortly after 5 seconds + fade.
		await create_timer(ultimate.spin_duration - 2.2).timeout
		_check(is_instance_valid(right_slash), "slash is still spinning after several seconds")
		await create_timer(0.9 + right_slash.fade_time + 0.2).timeout
		_check(not is_instance_valid(right_slash), "slash disappears after the hold and fade")
		_check(int(mob.get("health")) <= 14, "held slash keeps damaging enemies every hit interval")

	var remaining_slashes := 0
	for child in player.get_children():
		if child is SwordUltimateSlash:
			remaining_slashes += 1
	_check(remaining_slashes == 0, "all four slashes are gone after the ability ends")
	_check(not ultimate.try_activate(), "ultimate is still cooling down after its slashes end")

	# Let the cooldown expire quickly and make sure the HUD resets to ready.
	ultimate._cooldown_left = 0.05
	await create_timer(0.2).timeout
	await process_frame
	_check(not hud.sword_ultimate_cooldown_shade.visible, "HUD hides the cooldown shade when ready")
	_check(not hud.sword_ultimate_cooldown_label.visible, "HUD hides the cooldown label when ready")
	_check(ultimate.try_activate(), "ultimate can be used again once its cooldown ends")

	# Levelling up past 8 keeps lowering the cooldown.
	var xp_for_next_level: int = player.experience_to_next_level
	player.add_experience(xp_for_next_level)
	_check(player.level == 9, "additional experience reaches level 9")
	_check(ultimate.cooldown < ultimate.cooldown_at_unlock, "cooldown shrinks as the player levels past the unlock level")

	# Max level gives the shortest cooldown.
	ultimate.apply_player_level(Player.MAX_LEVEL, Player.MAX_LEVEL)
	_check(is_equal_approx(ultimate.cooldown, ultimate.cooldown_at_max_level), "cooldown reaches the max-level value")
	_check(ultimate.unlocked, "ultimate stays unlocked at max level")

	var music := game.get_node_or_null("Music") as AudioStreamPlayer
	if music:
		music.stop()
	game.queue_free()
	await process_frame
	await process_frame

	if _failures.is_empty():
		print("All ultimate checks passed.")
		quit(0)
	else:
		print("%d check(s) failed: %s" % [_failures.size(), ", ".join(_failures)])
		quit(1)


func _press_r() -> void:
	var press := InputEventKey.new()
	press.keycode = KEY_R
	press.physical_keycode = KEY_R
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	await process_frame


func _press_r_release() -> void:
	var release := InputEventKey.new()
	release.keycode = KEY_R
	release.physical_keycode = KEY_R
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame


func _on_watchdog() -> void:
	push_error("Ultimate test timed out.")
	quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: %s" % message)
	else:
		_failures.append(message)
		push_error("FAIL: %s" % message)
