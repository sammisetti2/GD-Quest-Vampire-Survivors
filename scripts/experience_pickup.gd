class_name ExperiencePickup
extends Area2D

@export var experience_amount: int = 1

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	var tween := create_tween().set_loops()
	tween.tween_property(sprite, "position:y", -36.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(sprite, "position:y", -28.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		body.add_experience(experience_amount)
		queue_free()
