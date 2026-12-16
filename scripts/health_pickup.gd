extends Area2D

@export var heal_amount: float = 25.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	var tween := create_tween().set_loops()
	tween.tween_property(sprite, "position:y", -36.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(sprite, "position:y", -28.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("heal"):
		body.heal(heal_amount)
		queue_free()
