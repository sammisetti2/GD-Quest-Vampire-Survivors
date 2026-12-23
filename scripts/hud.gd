class_name GameHUD
extends Control

@onready var timer_label: Label = %TimerLabel
@onready var experience_bar: ProgressBar = %ExperienceBar
@onready var level_label: Label = %LevelLabel
@onready var sword_icon: Sprite2D = %SwordIcon
@onready var sword_cooldown_shade: ColorRect = %SwordCooldownShade
@onready var sword_cooldown_label: Label = %SwordCooldownLabel
@onready var sword_key_label: Label = %SwordKeyLabel
@onready var sword_lock_label: Label = %SwordLockLabel
@onready var sword_throw_icon: Sprite2D = %SwordThrowIcon
@onready var sword_throw_cooldown_shade: ColorRect = %SwordThrowCooldownShade
@onready var sword_throw_cooldown_label: Label = %SwordThrowCooldownLabel
@onready var sword_throw_key_label: Label = %SwordThrowKeyLabel
@onready var sword_throw_lock_label: Label = %SwordThrowLockLabel
@onready var sword_throw_combo_border: DashedBorder = %SwordThrowComboBorder
@onready var sword_ultimate_icon: Sprite2D = %SwordUltimateIcon
@onready var sword_ultimate_cooldown_shade: ColorRect = %SwordUltimateCooldownShade
@onready var sword_ultimate_cooldown_label: Label = %SwordUltimateCooldownLabel
@onready var sword_ultimate_key_label: Label = %SwordUltimateKeyLabel
@onready var sword_ultimate_lock_label: Label = %SwordUltimateLockLabel

var _last_level: int = 1
var _sword_was_cooling: bool = false
var _sword_unlocked: bool = false
var _sword_cooldown_material: ShaderMaterial
var _sword_throw_unlocked: bool = false
var _sword_throw_was_cooling: bool = false
var _sword_throw_combo_ready: bool = false
var _sword_throw_cooldown_material: ShaderMaterial
var _sword_throw_tween: Tween
var _sword_ultimate_unlocked: bool = false
var _sword_ultimate_was_cooling: bool = false
var _sword_ultimate_cooldown_material: ShaderMaterial

const SWORD_LOCKED_MODULATE: Color = Color(0.45, 0.48, 0.56)
const COMBO_READY_MODULATE: Color = Color(0.55, 0.85, 1.0)


func _ready() -> void:
	_sword_cooldown_material = sword_cooldown_shade.material as ShaderMaterial
	_sword_throw_cooldown_material = sword_throw_cooldown_shade.material as ShaderMaterial
	_sword_ultimate_cooldown_material = sword_ultimate_cooldown_shade.material as ShaderMaterial
	_sword_unlocked = false
	_sword_throw_unlocked = false
	_sword_throw_combo_ready = false
	_sword_ultimate_unlocked = false
	sword_lock_label.visible = true
	sword_key_label.visible = false
	sword_icon.modulate = SWORD_LOCKED_MODULATE
	update_sword_cooldown(0.0, 1.0)
	sword_throw_lock_label.visible = true
	sword_throw_key_label.visible = false
	update_sword_throw_cooldown(0.0, 1.0)
	_refresh_sword_throw_icon()
	sword_ultimate_lock_label.visible = true
	sword_ultimate_key_label.visible = false
	sword_ultimate_icon.modulate = SWORD_LOCKED_MODULATE
	update_sword_ultimate_cooldown(0.0, 1.0)


func set_sword_unlocked(unlocked: bool) -> void:
	if unlocked == _sword_unlocked:
		return

	_sword_unlocked = unlocked
	sword_lock_label.visible = not unlocked
	sword_key_label.visible = unlocked

	if unlocked:
		_flash_sword_unlocked()
	else:
		sword_icon.modulate = SWORD_LOCKED_MODULATE
		_sword_was_cooling = false


func _flash_sword_unlocked() -> void:
	sword_icon.modulate = Color(1.0, 0.85, 0.25)
	var tween := create_tween()
	tween.tween_property(sword_icon, "modulate", Color.WHITE, 0.4)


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


func set_sword_throw_unlocked(unlocked: bool) -> void:
	if unlocked == _sword_throw_unlocked:
		return

	_sword_throw_unlocked = unlocked
	sword_throw_lock_label.visible = not unlocked
	sword_throw_key_label.visible = unlocked

	if not unlocked:
		_sword_throw_was_cooling = false
		_sword_throw_combo_ready = false

	_refresh_sword_throw_icon()
	if unlocked:
		_flash_sword_throw_unlocked()


func _flash_sword_throw_unlocked() -> void:
	# Even though W is now unlocked it stays gray until Q opens the combo.
	_flash_sword_throw_icon(SWORD_LOCKED_MODULATE)


func update_sword_throw_cooldown(remaining: float, total: float) -> void:
	var cooling: bool = remaining > 0.0
	var ratio: float = 0.0 if total <= 0.0 else clampf(remaining / total, 0.0, 1.0)
	_sword_throw_cooldown_material.set_shader_parameter("remaining", ratio)
	sword_throw_cooldown_shade.visible = cooling
	sword_throw_cooldown_label.visible = cooling

	if cooling:
		sword_throw_cooldown_label.text = "%.1f" % (ceilf(remaining * 10.0) / 10.0)
		_sword_throw_was_cooling = true
		_refresh_sword_throw_icon()
	elif _sword_throw_was_cooling:
		_sword_throw_was_cooling = false
		_refresh_sword_throw_icon()


func set_sword_throw_combo(ready: bool) -> void:
	if ready == _sword_throw_combo_ready:
		return

	_sword_throw_combo_ready = ready
	_refresh_sword_throw_icon()
	if ready and _sword_throw_unlocked and not _sword_throw_was_cooling:
		_flash_sword_throw_icon(COMBO_READY_MODULATE)


func _flash_sword_throw_icon(target_color: Color) -> void:
	_kill_sword_throw_tween()
	sword_throw_icon.modulate = Color(1.0, 0.85, 0.25)
	_sword_throw_tween = create_tween()
	_sword_throw_tween.tween_property(sword_throw_icon, "modulate", target_color, 0.35)


func _kill_sword_throw_tween() -> void:
	if _sword_throw_tween != null and _sword_throw_tween.is_valid():
		_sword_throw_tween.kill()
	_sword_throw_tween = null


func _refresh_sword_throw_icon() -> void:
	_kill_sword_throw_tween()
	# W is only lit while its combo window is open; otherwise it stays gray
	# even after it has been unlocked.
	var combo_active: bool = _sword_throw_unlocked and not _sword_throw_was_cooling and _sword_throw_combo_ready
	sword_throw_icon.modulate = COMBO_READY_MODULATE if combo_active else SWORD_LOCKED_MODULATE
	sword_throw_combo_border.visible = combo_active
	sword_throw_key_label.modulate = Color.WHITE if combo_active else SWORD_LOCKED_MODULATE


func set_sword_ultimate_unlocked(unlocked: bool) -> void:
	if unlocked == _sword_ultimate_unlocked:
		return

	_sword_ultimate_unlocked = unlocked
	sword_ultimate_lock_label.visible = not unlocked
	sword_ultimate_key_label.visible = unlocked

	if unlocked:
		_flash_sword_ultimate_unlocked()
	else:
		sword_ultimate_icon.modulate = SWORD_LOCKED_MODULATE
		_sword_ultimate_was_cooling = false


func _flash_sword_ultimate_unlocked() -> void:
	sword_ultimate_icon.modulate = Color(1.0, 0.85, 0.25)
	var tween := create_tween()
	tween.tween_property(sword_ultimate_icon, "modulate", Color.WHITE, 0.4)


func update_sword_ultimate_cooldown(remaining: float, total: float) -> void:
	var cooling: bool = remaining > 0.0
	var ratio: float = 0.0 if total <= 0.0 else clampf(remaining / total, 0.0, 1.0)
	_sword_ultimate_cooldown_material.set_shader_parameter("remaining", ratio)
	sword_ultimate_cooldown_shade.visible = cooling
	sword_ultimate_cooldown_label.visible = cooling

	if cooling:
		sword_ultimate_cooldown_label.text = "%.1f" % (ceilf(remaining * 10.0) / 10.0)
		sword_ultimate_icon.modulate = SWORD_LOCKED_MODULATE
		_sword_ultimate_was_cooling = true
	elif _sword_ultimate_was_cooling:
		_sword_ultimate_was_cooling = false
		_flash_sword_ultimate_ready()


func _flash_sword_ultimate_ready() -> void:
	sword_ultimate_icon.modulate = Color(1.0, 0.85, 0.25)
	var tween := create_tween()
	tween.tween_property(sword_ultimate_icon, "modulate", Color.WHITE, 0.4)


func _flash_level_up() -> void:
	level_label.modulate = Color(1.0, 0.85, 0.25)
	var tween := create_tween()
	tween.tween_property(level_label, "modulate", Color.WHITE, 0.4)
