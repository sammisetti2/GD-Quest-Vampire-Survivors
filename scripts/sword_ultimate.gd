class_name SwordUltimate
extends Node2D

signal cooldown_changed(remaining: float, total: float)
signal unlocked_changed(unlocked: bool)

## Ultimate ability (hotbar action 4): four spinning slashes appear at the
## 12, 3, 6 and 9 o'clock positions around the player, fly outward, then keep
## spinning in place for several seconds and slice every enemy they touch.
## The slashes are parented to the player so they follow the player around.

const SLASH_SCENE: PackedScene = preload("res://scenes/sword_ultimate_slash.tscn")
## Clock positions around the player, starting at 12 o'clock and going clockwise.
const CLOCK_DIRECTIONS: Array[Vector2] = [
	Vector2(0.0, -1.0),
	Vector2(1.0, 0.0),
	Vector2(0.0, 1.0),
	Vector2(-1.0, 0.0),
]

@export var unlock_level: int = 8
@export var cooldown_at_unlock: float = 60.0
@export var cooldown_at_max_level: float = 30.0
## How far from the player's center each slash appears.
@export var start_radius: float = 100.0
## How far each slash travels away from the player before holding position.
@export var travel_distance: float = 180.0
## How long each slash takes to reach its holding position.
@export var travel_time: float = 0.5
## How long each slash keeps spinning in place after travelling.
@export var spin_duration: float = 5.0

var cooldown: float = 0.0
var unlocked: bool = false
var _cooldown_left: float = 0.0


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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("Hotbar Action 4"):
		try_activate()


func try_activate() -> bool:
	if not unlocked or _cooldown_left > 0.0:
		return false

	_cooldown_left = cooldown
	_spawn_slashes()
	cooldown_changed.emit(_cooldown_left, cooldown)
	return true


func _spawn_slashes() -> void:
	# Parent the slashes to the player so they move along with the player.
	var host := get_parent() as Node2D
	if host == null:
		return

	for direction in CLOCK_DIRECTIONS:
		var slash := SLASH_SCENE.instantiate() as SwordUltimateSlash
		host.add_child(slash)
		slash.launch(
			position + direction * start_radius,
			direction,
			travel_distance,
			travel_time,
			spin_duration
		)
