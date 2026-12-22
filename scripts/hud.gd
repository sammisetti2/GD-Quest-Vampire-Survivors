class_name GameHUD
extends Control

@onready var timer_label: Label = %TimerLabel
@onready var experience_bar: ProgressBar = %ExperienceBar
@onready var level_label: Label = %LevelLabel
@onready var sword_icon: Sprite2D = %SwordIcon
@onready var sword_cooldown_shade: ColorRect = %SwordCooldownShade
@onready var sword_cooldown_label: Label = %SwordCooldownLabel

var _last_level: int = 1
var _sword_was_cooling: bool = false
var _sword_cooldown_material: ShaderMaterial


func _ready() -> void:
	_sword_cooldown_material = sword_cooldown_shade.material as ShaderMaterial
	update_sword_cooldown(0.0, 1.0)


func update_time_left(time_left: float) -> void:
	var total_seconds := maxi(ceili(time_left), 0)
	var minutes := total_seconds / 60
	var seconds := total_seconds % 60
	timer_label.text = "%02d:%02d" % [minutes, seconds]


func update_experience(current: int, required: int, level: int) -> void:
	if required <= 0:
		experience_bar.value = experience_bar.max_value
		level_label.text = "LV %d MAX" % level
	else:
		experience_bar.value = 100.0 * current / required
		level_label.text = "LV %d" % level

	if level > _last_level:
		_flash_level_up()

	_last_level = level


func update_sword_cooldown(remaining: float, total: float) -> void:
	var cooling: bool = remaining > 0.0
	var ratio: float = 0.0 if total <= 0.0 else clampf(remaining / total, 0.0, 1.0)
	_sword_cooldown_material.set_shader_parameter("remaining", ratio)
	sword_cooldown_shade.visible = cooling
	sword_cooldown_label.visible = cooling

	if cooling:
		sword_cooldown_label.text = "%.1f" % (ceilf(remaining * 10.0) / 10.0)
		sword_icon.modulate = Color(0.45, 0.48, 0.56)
		_sword_was_cooling = true
	elif _sword_was_cooling:
		_sword_was_cooling = false
		_flash_sword_ready()


func _flash_sword_ready() -> void:
	sword_icon.modulate = Color(1.0, 0.85, 0.25)
	var tween := create_tween()
	tween.tween_property(sword_icon, "modulate", Color.WHITE, 0.4)


func _flash_level_up() -> void:
	level_label.modulate = Color(1.0, 0.85, 0.25)
	var tween := create_tween()
	tween.tween_property(level_label, "modulate", Color.WHITE, 0.4)
