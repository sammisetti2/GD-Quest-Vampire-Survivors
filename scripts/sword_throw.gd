class_name SwordThrow
extends Node2D

signal cooldown_changed(remaining: float, total: float)
signal unlocked_changed(unlocked: bool)
signal combo_changed(ready: bool)

## The W combo ability: an FFXIV-style follow-up to the Q whirlwind. Using Q
## opens a short combo window; pressing W while that window is open throws the
## sword straight in the player's last movement direction. The thrown sword is
## a piercing projectile that flies a fixed distance and then disappears.

const SWORD_PROJECTILE: PackedScene = preload("res://scenes/sword_projectile.tscn")

@export var unlock_level: int = 7
@export var cooldown_at_unlock: float = 10.0
@export var cooldown_at_max_level: float = 2.0
## How long after using Q the W combo stays available.
@export var combo_window: float = 6.0
## Distance ahead of the player the thrown sword spawns.
@export var spawn_offset: float = 48.0

var cooldown: float = 0.0
var unlocked: bool = false
## Direction the thrown sword flies; kept up to date by the player.
var launch_direction: Vector2 = Vector2.RIGHT

var _cooldown_left: float = 0.0
var _combo_left: float = 0.0
var _combo_ready: bool = false


func apply_player_level(new_level: int, max_level: int) -> void:
	var was_unlocked := unlocked
	unlocked = new_level >= unlock_level

	var level_span: int = maxi(max_level - unlock_level, 1)
	var progress: float = clampf(float(new_level - unlock_level) / float(level_span), 0.0, 1.0)
	cooldown = lerpf(cooldown_at_unlock, cooldown_at_max_level, progress)

	if _cooldown_left > cooldown:
		_cooldown_left = cooldown

	if unlocked != was_unlocked:
		unlocked_changed.emit(unlocked)

	if _cooldown_left > 0.0:
		cooldown_changed.emit(_cooldown_left, cooldown)


func _process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(_cooldown_left - delta, 0.0)
		cooldown_changed.emit(_cooldown_left, cooldown)

	if _combo_left > 0.0:
		_combo_left = maxf(_combo_left - delta, 0.0)
		if _combo_left == 0.0:
			_set_combo_ready(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("Hotbar Action 2"):
		try_activate()


func try_activate() -> bool:
	if not unlocked or _cooldown_left > 0.0 or not _combo_ready:
		return false

	_cooldown_left = cooldown
	# Consuming the combo: the player must use Q again to chain another W.
	_set_combo_ready(false)

	_fire()
	cooldown_changed.emit(_cooldown_left, cooldown)
	return true


## Called by the player when the Q ability (SwordSpin) is used: opens the
## combo window during which W can be chained.
func open_combo() -> void:
	_combo_left = combo_window
	_set_combo_ready(true)


func _set_combo_ready(ready: bool) -> void:
	if _combo_ready == ready:
		return
	_combo_ready = ready
	combo_changed.emit(ready)


func _fire() -> void:
	var direction := launch_direction
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
	direction = direction.normalized()

	var projectile := SWORD_PROJECTILE.instantiate() as Area2D
	var game := get_tree().current_scene as Game
	if game == null:
		projectile.queue_free()
		return

	game.add_projectile(projectile)
	projectile.global_position = global_position + direction * spawn_offset
	projectile.rotation = direction.angle()