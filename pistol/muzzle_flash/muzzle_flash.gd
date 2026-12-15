extends Node2D

@onready var sprite: Sprite2D = %Sprite

var _tween: Tween


func _ready() -> void:
	visible = false


func flash() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()

	visible = true
	sprite.position = Vector2.ZERO
	sprite.scale = Vector2.ONE
	sprite.modulate.a = 1.0

	_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_tween.tween_property(sprite, "position:x", 16.0, 0.25)
	_tween.tween_property(sprite, "scale", Vector2.ONE * 1.25, 0.25)
	_tween.tween_property(sprite, "modulate:a", 0.0, 0.25).set_delay(0.1)
	_tween.chain().tween_callback(func() -> void: visible = false)
