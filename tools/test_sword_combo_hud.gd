extends SceneTree
## Headless checks for the W combo slot HUD:
## gray after unlock, lit with a dashed combo border only while Q's combo window is open.
##
## Run with:
##   godot --headless --path . --script res://tools/test_sword_combo_hud.gd

const GAME_SCENE: PackedScene = preload("res://scenes/game.tscn")
const GOLD: Color = Color(1.0, 0.85, 0.25)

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

	var player := game.get_node("Player") as Player
	var hud := game.get_node("HUDLayer/HUD") as GameHUD
	var sword_spin := player.sword_spin
	var sword_throw := player.sword_throw
	var border: DashedBorder = hud.sword_throw_combo_border

	# Start from level 6 (Q unlocked, W still locked).
	player.level = 6
	player.experience = 0
	player.experience_to_next_level = 6 * Player.EXPERIENCE_PER_LEVEL
	sword_spin.apply_player_level(player.level, Player.MAX_LEVEL)
	sword_throw.apply_player_level(player.level, Player.MAX_LEVEL)
	await process_frame

	_check(not sword_throw.unlocked, "W is locked at level 6")
	_check(hud.sword_throw_lock_label.visible and not hud.sword_throw_key_label.visible, "locked W slot shows the lock label")
	_check(_close(hud.sword_throw_icon.modulate, GameHUD.SWORD_LOCKED_MODULATE), "locked W icon is gray")
	_check(not border.visible, "combo border is hidden while locked")

	# Level 7 unlocks W, but it stays gray until Q is pressed.
	var xp_for_next_level: int = player.experience_to_next_level
	player.add_experience(xp_for_next_level)
	_check(player.level == 7 and sword_throw.unlocked, "W unlocks at level 7")
	_check(not hud.sword_throw_lock_label.visible and hud.sword_throw_key_label.visible, "unlocked W slot shows the W key label")
	_check(_close(hud.sword_throw_icon.modulate, GOLD), "unlock flash starts on the W icon")
	_check(_close(hud.sword_throw_key_label.modulate, GameHUD.SWORD_LOCKED_MODULATE), "W key label is dimmed while idle")
	_check(not border.visible, "combo border is hidden before Q is pressed")
	_check(not sword_throw.try_activate(), "W cannot fire before Q opens the combo")

	await create_timer(0.5).timeout
	_check(_close(hud.sword_throw_icon.modulate, GameHUD.SWORD_LOCKED_MODULATE), "unlocked W icon returns to gray after the unlock flash")
	_check(not border.visible, "combo border stays hidden after the unlock flash")

	# Pressing Q opens the combo: W lights up and the dashed border appears.
	_check(sword_spin.try_activate(), "Q activates the whirlwind")
	_check(sword_throw._combo_ready, "Q opens the W combo window")
	_check(border.visible, "combo border appears when the combo is ready")
	_check(_close(hud.sword_throw_key_label.modulate, Color.WHITE), "W key label brightens when the combo is ready")
	_check(_close(hud.sword_throw_icon.modulate, GOLD), "combo-ready flash starts on the W icon")
	await create_timer(0.6).timeout
	_check(_close(hud.sword_throw_icon.modulate, GameHUD.COMBO_READY_MODULATE), "W icon lights up while the combo is ready")
	_check(border._time > 0.0, "combo border animates while visible")
	_check(border._build_outline().size() > 8, "combo border builds a rounded-rectangle outline")

	# Using W consumes the combo and W goes back to gray.
	_check(sword_throw.try_activate(), "W fires while the combo is ready")
	_check(not sword_throw._combo_ready, "using W consumes the combo")
	_check(not border.visible, "combo border hides once W is used")
	_check(_close(hud.sword_throw_icon.modulate, GameHUD.SWORD_LOCKED_MODULATE), "W icon goes gray after the combo is used")
	_check(_close(hud.sword_throw_key_label.modulate, GameHUD.SWORD_LOCKED_MODULATE), "W key label dims after the combo is used")
	_check(hud.sword_throw_cooldown_shade.visible, "W shows its cooldown after firing")

	# Press Q again and let W's cooldown finish: it lights up again while the combo is open.
	sword_spin._cooldown_left = 0.0
	sword_throw._cooldown_left = 0.01
	await create_timer(0.15).timeout
	_check(not hud.sword_throw_cooldown_shade.visible, "cooldown shade clears when W is ready")
	_check(sword_spin.try_activate(), "Q can be used again")
	_check(sword_throw._combo_ready and border.visible, "W lights up again after a second Q")
	await create_timer(0.45).timeout
	_check(_close(hud.sword_throw_icon.modulate, GameHUD.COMBO_READY_MODULATE), "W icon is lit with the combo after cooldown ends")

	# Letting the combo window lapse returns W to gray.
	sword_throw._combo_left = 0.05
	await create_timer(0.25).timeout
	_check(not sword_throw._combo_ready, "combo window expires")
	_check(not border.visible, "combo border hides when the combo window expires")
	_check(_close(hud.sword_throw_icon.modulate, GameHUD.SWORD_LOCKED_MODULATE), "W icon returns to gray when the combo window expires")

	var music := game.get_node_or_null("Music") as AudioStreamPlayer
	if music:
		music.stop()
	game.queue_free()
	await process_frame
	await process_frame

	if _failures.is_empty():
		print("All combo HUD checks passed.")
		quit(0)
	else:
		print("%d check(s) failed: %s" % [_failures.size(), ", ".join(_failures)])
		quit(1)


func _close(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.01 and absf(a.g - b.g) < 0.01 and absf(a.b - b.b) < 0.01 and absf(a.a - b.a) < 0.01


func _on_watchdog() -> void:
	push_error("Combo HUD test timed out.")
	quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: %s" % message)
	else:
		_failures.append(message)
		push_error("FAIL: %s" % message)
