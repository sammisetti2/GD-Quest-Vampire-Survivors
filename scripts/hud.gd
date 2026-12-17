class_name GameHUD
extends Control

@onready var timer_label: Label = %TimerLabel
@onready var experience_bar: ProgressBar = %ExperienceBar
@onready var level_label: Label = %LevelLabel

var _last_level: int = 1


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


func _flash_level_up() -> void:
	level_label.modulate = Color(1.0, 0.85, 0.25)
	var tween := create_tween()
	tween.tween_property(level_label, "modulate", Color.WHITE, 0.4)
