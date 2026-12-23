extends CharacterBody2D

#The below line is temporary and only works as long as the path from the root for the player node doesn't change
#For example, if player node gets nested as a child of another node later then this will throw an error
@onready var player: Player = $"../../Player"
@onready var snowman: Node2D = $%Snowman

const SNOWBALL = preload("res://scenes/enemy_projectile.tscn")

#Must match the SPEED constant in enemy_projectile.gd, used to predict
#where the player will be when a snowball arrives.
const SNOWBALL_SPEED: float = 1000.0

@export var experience_reward: int = 3

var health: int = 3
var _dead: bool = false

const speed: float = 200

func _ready() -> void:
	snowman.play_walk()

func _physics_process(delta: float) -> void:
	var direction = global_position.direction_to(player.global_position)
	velocity = direction * speed
	move_and_slide()
	
func shoot() -> void:
	# Predict where the player will be when the snowball arrives, so that
	# simply running in a straight line no longer dodges the shot.
	#var time_of_flight: float = global_position.distance_to(player.global_position) / SNOWBALL_SPEED
	#var lead_weight = randf_range(0, 0.3)
	#var predicted_position: Vector2 = player.global_position + player.velocity * time_of_flight * lead_weight

	#var direction: Vector2 = global_position.direction_to(predicted_position)
	var direction: Vector2 = global_position.direction_to(player.global_position)

	var new_snowball: Area2D = SNOWBALL.instantiate()
	var game := get_tree().current_scene as Game
	if game:
		game.add_projectile(new_snowball)
	else:
		get_tree().current_scene.add_child(new_snowball)

	new_snowball.global_position = global_position
	# The projectile script moves along Vector2.RIGHT.rotated(rotation),
	# so the rotation must match the angle toward the predicted position.
	new_snowball.global_rotation = direction.angle()


func _on_timer_timeout() -> void:
	shoot()

func take_damage() -> void:
	if _dead:
		return

	health -= 1
	snowman.play_hurt()
	if health <= 0:
		_dead = true
		_die()


func _die() -> void:
	_drop_experience()
	queue_free()
	#var smoke = SMOKE.instantiate()
	#get_parent().add_child(smoke)
	#smoke.global_position = global_position


func _drop_experience() -> void:
	var game := get_tree().current_scene as Game
	if game:
		game.spawn_experience_pickup(global_position, experience_reward)
