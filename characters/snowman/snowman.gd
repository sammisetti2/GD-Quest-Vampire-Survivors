extends Node2D

@onready var animated_sprite: AnimatedSprite2D = %AnimatedSprite


func play_idle() -> void:
	animated_sprite.play("idle")


func play_walk() -> void:
	animated_sprite.play("walk")


func play_hurt() -> void:
	animated_sprite.play("hurt")
	if not animated_sprite.animation_finished.is_connected(_on_hurt_finished):
		animated_sprite.animation_finished.connect(_on_hurt_finished, CONNECT_ONE_SHOT)


func play_attack() -> void:
	animated_sprite.play("attack")


func play_dead() -> void:
	animated_sprite.play("dead")


func _on_hurt_finished() -> void:
	animated_sprite.play("walk")
