class_name SwordSpin
extends Node2D

signal cooldown_changed(remaining: float, total: float)
signal unlocked_changed(unlocked: bool)
## Emitted whenever the whirlwind is successfully activated; the player uses
## this to open the W combo ability's combo window.
signal spin_activated

## Whirlwind ability: the blade orbits the spin center while slash arcs from
## Kenney's Particle Pack swirl around it. Every enemy inside the hitbox is
## damaged at most once per HIT_INTERVAL, so a two-turn spin hits twice.

const SLASH_BURST: Texture2D = preload("res://sword/vfx/slash_02.png")
const SLASH_THIN: Texture2D = preload("res://sword/vfx/slash_03.png")
const SLASH_WIDE: Texture2D = preload("res://sword/vfx/slash_04.png")

# Each arc's circle of curvature sits away from the middle of its 512x512
# texture. `offset` moves that circle onto the spin center, so rotating the
# sprite swirls the arc around the player. `turns` is the number of full
# rotations over the arc's lifetime.
const FX_ARCS: Array[Dictionary] = [
	# Thick crescent that bursts outward at the start of the spin.
	{
		"texture": SLASH_BURST,
		"offset": Vector2(0, -38),
		"scale": 1.05,
		"angle": 0.0,
		"turns": 1.6,
		"tint": Color(1.0, 0.72, 0.28),
		"opacity": 0.7,
		"life": 0.28,
		"grow": Vector2(0.7, 1.65),
	},
	# Wide golden wind arcs tracing the outer reach of the blade.
	{
		"texture": SLASH_WIDE,
		"offset": Vector2(0, -140),
		"scale": 1.15,
		"angle": 0.0,
		"turns": 1.75,
		"tint": Color(1.0, 0.68, 0.2),
		"opacity": 0.85,
	},
	{
		"texture": SLASH_WIDE,
		"offset": Vector2(0, -140),
		"scale": 1.15,
		"angle": PI,
		"turns": 1.75,
		"tint": Color(1.0, 0.68, 0.2),
		"opacity": 0.85,
	},
	# Thin blue blade trails closer to the player.
	{
		"texture": SLASH_THIN,
		"offset": Vector2(166, 0),
		"scale": 0.62,
		"angle": 0.0,
		"turns": 2.5,
		"tint": Color(0.4, 0.78, 1.0),
		"opacity": 0.85,
	},
	{
		"texture": SLASH_THIN,
		"offset": Vector2(166, 0),
		"scale": 0.62,
		"angle": TAU / 3.0,
		"turns": 2.5,
		"tint": Color(0.4, 0.78, 1.0),
		"opacity": 0.85,
	},
	{
		"texture": SLASH_THIN,
		"offset": Vector2(166, 0),
		"scale": 0.62,
		"angle": TAU * 2.0 / 3.0,
		"turns": 2.5,
		"tint": Color(0.4, 0.78, 1.0),
		"opacity": 0.85,
	},
]

const ARC_FADE_IN: float = 0.08
const ARC_FADE_OUT: float = 0.22
const ARC_GROW: Vector2 = Vector2(0.9, 1.12)
const HIT_INTERVAL: float = 0.25

@export var unlock_level: int = 3
@export var cooldown_at_unlock: float = 30.0
@export var cooldown_at_max_level: float = 4.0
@export var spin_duration: float = 0.5
@export var spin_turns: float = 2.0

@onready var sword_pivot: Node2D = $SwordPivot
@onready var fx: Node2D = $Fx
@onready var hitbox: Area2D = $Hitbox

var cooldown: float = 0.0
var unlocked: bool = false
var _fx_arcs: Array[Sprite2D] = []
var _hit_times: Dictionary = {}
var _spin_elapsed: float = 0.0
var _spinning: bool = false
var _cooldown_left: float = 0.0


func _ready() -> void:
	_build_fx_arcs()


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
	if _spinning:
		_spin_elapsed += delta
		if _spin_elapsed >= spin_duration:
			_end_spin()
		else:
			_update_spin_visuals()

	if _cooldown_left > 0.0:
		_cooldown_left = maxf(_cooldown_left - delta, 0.0)
		cooldown_changed.emit(_cooldown_left, cooldown)


func _physics_process(_delta: float) -> void:
	if not _spinning:
		return

	for body in hitbox.get_overlapping_bodies():
		if not body.has_method("take_damage"):
			continue

		var body_id: int = body.get_instance_id()
		var last_hit: float = _hit_times.get(body_id, -INF)
		if _spin_elapsed - last_hit < HIT_INTERVAL:
			continue

		_hit_times[body_id] = _spin_elapsed
		body.take_damage()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("Hotbar Action 1"):
		try_activate()


func try_activate() -> bool:
	if not unlocked or _spinning or _cooldown_left > 0.0:
		return false

	_spinning = true
	_spin_elapsed = 0.0
	_hit_times.clear()
	_cooldown_left = cooldown

	sword_pivot.rotation = 0.0
	sword_pivot.visible = true
	fx.visible = true
	hitbox.monitoring = true
	_update_spin_visuals()
	cooldown_changed.emit(_cooldown_left, cooldown)
	spin_activated.emit()
	return true


func _end_spin() -> void:
	_spinning = false
	sword_pivot.visible = false
	fx.visible = false
	hitbox.monitoring = false
	_hit_times.clear()


func _build_fx_arcs() -> void:
	for spec in FX_ARCS:
		var arc := Sprite2D.new()
		arc.texture = spec.texture
		arc.offset = spec.offset
		arc.visible = false
		fx.add_child(arc)
		_fx_arcs.append(arc)


func _update_spin_visuals() -> void:
	var progress: float = clampf(_spin_elapsed / spin_duration, 0.0, 1.0)
	var eased: float = _ease_out(progress)
	sword_pivot.rotation = eased * TAU * spin_turns

	for i in _fx_arcs.size():
		var arc: Sprite2D = _fx_arcs[i]
		var spec: Dictionary = FX_ARCS[i]
		var arc_life: float = spec.get("life", spin_duration)

		if _spin_elapsed >= arc_life:
			arc.visible = false
			continue

		var arc_progress: float = _spin_elapsed / arc_life
		var arc_eased: float = _ease_out(arc_progress)
		arc.visible = true
		arc.rotation = spec.angle + arc_eased * TAU * spec.turns
		arc.modulate = spec.tint

		if spec.has("grow"):
			# Opening burst: expands outward while fading away.
			arc.modulate.a = spec.opacity * (1.0 - arc_progress) * (1.0 - arc_progress)
			arc.scale = Vector2.ONE * spec.scale * lerpf(spec.grow.x, spec.grow.y, arc_eased)
		else:
			var alpha: float = clampf(_spin_elapsed / ARC_FADE_IN, 0.0, 1.0)
			alpha *= clampf((spin_duration - _spin_elapsed) / ARC_FADE_OUT, 0.0, 1.0)
			arc.modulate.a = spec.opacity * alpha
			arc.scale = Vector2.ONE * spec.scale * lerpf(ARC_GROW.x, ARC_GROW.y, progress)


func _ease_out(t: float) -> float:
	return 1.0 - (1.0 - t) * (1.0 - t)
