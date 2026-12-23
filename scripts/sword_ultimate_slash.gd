class_name SwordUltimateSlash
extends Area2D

## One of the ultimate ability's four spinning slashes. It starts at a clock
## position around the player, flies outward along its direction, then spins
## in place for `spin_duration` seconds. Every enemy inside its hitbox is
## damaged at most once per `hit_interval` while the slash is active.
##
## The slash is a child of the player, so its position is in the player's
## local space and it follows the player wherever the player goes.

const SLASH_WIDE: Texture2D = preload("res://sword/vfx/slash_04.png")

# Each arc's circle of curvature sits away from the middle of its 512x512
# texture. `offset` moves that circle onto the spin center, so rotating the
# sprite swirls the arc around the slash's center.
const FX_ARCS: Array[Dictionary] = [
	# Two large primary arcs on opposite sides of the spin center.
	{
		"texture": SLASH_WIDE,
		"offset": Vector2(0, -140),
		"scale": 0.44,
		"angle": 0.0,
		"tint": Color(0.82, 0.5, 1.0),
		"opacity": 0.9,
	},
	{
		"texture": SLASH_WIDE,
		"offset": Vector2(0, -140),
		"scale": 0.44,
		"angle": PI,
		"tint": Color(0.82, 0.5, 1.0),
		"opacity": 0.9,
	},
	# Two medium arcs bridge the gaps on the left and right sides.
	{
		"texture": SLASH_WIDE,
		"offset": Vector2(0, -140),
		"scale": 0.27,
		"angle": PI * 0.5,
		"tint": Color(0.95, 0.68, 1.0),
		"opacity": 0.85,
	},
	{
		"texture": SLASH_WIDE,
		"offset": Vector2(0, -140),
		"scale": 0.27,
		"angle": -PI * 0.5,
		"tint": Color(0.95, 0.68, 1.0),
		"opacity": 0.85,
	},
	# Two tiny arcs fill the empty middle between the larger slashes.
	{
		"texture": SLASH_WIDE,
		"offset": Vector2(0, -140),
		"scale": 0.16,
		"angle": 0.0,
		"tint": Color(0.98, 0.8, 1.0),
		"opacity": 0.8,
	},
	{
		"texture": SLASH_WIDE,
		"offset": Vector2(0, -140),
		"scale": 0.16,
		"angle": PI,
		"tint": Color(0.98, 0.8, 1.0),
		"opacity": 0.8,
	},
]

## How fast the slash arcs spin, in radians per second.
@export var spin_speed: float = 9.75
@export var hit_interval: float = 0.5
@export var pop_time: float = 0.15
@export var fade_time: float = 0.25

@onready var spin: Node2D = $Spin

var _origin: Vector2 = Vector2.ZERO
var _direction: Vector2 = Vector2.RIGHT
var _travel_distance: float = 0.0
var _travel_time: float = 0.5
var _spin_duration: float = 5.0
var _elapsed: float = 0.0
var _launched: bool = false
var _hit_times: Dictionary = {}


func _ready() -> void:
	_build_fx_arcs()
	visible = false


## Places the slash at the parent-local `start_position` and sends it flying
## along `direction`. Both are relative to the slash's parent (the player).
func launch(
	start_position: Vector2,
	direction: Vector2,
	distance: float,
	travel_time: float,
	spin_duration: float
) -> void:
	_origin = start_position
	_direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	_travel_distance = maxf(distance, 0.0)
	_travel_time = maxf(travel_time, 0.001)
	_spin_duration = maxf(spin_duration, 0.0)
	_elapsed = 0.0
	_hit_times.clear()
	position = _origin
	spin.rotation = 0.0
	spin.scale = Vector2.ZERO
	spin.modulate.a = 1.0
	_launched = true
	visible = true


func _physics_process(delta: float) -> void:
	if not _launched:
		return

	_elapsed += delta

	var fade_start: float = _travel_time + _spin_duration
	if _elapsed >= fade_start + fade_time:
		queue_free()
		return

	# Fly outward, then hold position for the rest of the lifetime. Position is
	# local to the player, so the slash follows the player while it moves.
	var travel_progress: float = clampf(_elapsed / _travel_time, 0.0, 1.0)
	position = _origin + _direction * _travel_distance * _ease_out_cubic(travel_progress)

	# Pop in quickly, spin continuously, then fade away once the hold ends.
	var pop_progress: float = clampf(_elapsed / pop_time, 0.0, 1.0)
	spin.scale = Vector2.ONE * _ease_out_cubic(pop_progress)
	spin.rotation = spin_speed * _elapsed
	spin.modulate.a = 1.0 - clampf((_elapsed - fade_start) / fade_time, 0.0, 1.0)

	_damage_overlapping_enemies()


func _damage_overlapping_enemies() -> void:
	for body in get_overlapping_bodies():
		if not body.has_method("take_damage"):
			continue

		var body_id: int = body.get_instance_id()
		var last_hit: float = _hit_times.get(body_id, -INF)
		if _elapsed - last_hit < hit_interval:
			continue

		_hit_times[body_id] = _elapsed
		body.take_damage()


func _build_fx_arcs() -> void:
	for spec in FX_ARCS:
		var arc := Sprite2D.new()
		arc.texture = spec.texture
		arc.offset = spec.offset
		arc.rotation = spec.angle
		arc.scale = Vector2.ONE * spec.scale
		arc.modulate = spec.tint
		arc.modulate.a = spec.opacity
		spin.add_child(arc)


func _ease_out_cubic(t: float) -> float:
	var inv: float = 1.0 - t
	return 1.0 - inv * inv * inv
