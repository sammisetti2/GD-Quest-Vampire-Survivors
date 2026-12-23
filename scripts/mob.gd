extends CharacterBody2D

#The below line is temporary and only works as long as the path from the root for the player node doesn't change
#For example, if player node gets nested as a child of another node later then this will throw an error
@onready var player: CharacterBody2D = $"../../Player"
@onready var slime: Node2D = %Slime

const SMOKE = preload("uid://dhmhmrth6rdce")

const HEALTH_DROP_CHANCE: float = 0.15

@export var experience_reward: int = 1

var health: int = 2
var _dead: bool = false

const speed: float = 150


func _ready() -> void:
	slime.play_walk()

func _physics_process(delta: float) -> void:
	var direction = global_position.direction_to(player.global_position)
	velocity = direction * speed
	move_and_slide()

func take_damage() -> void:
	if _dead:
		return

	health -= 1
	slime.play_hurt()
	if health <= 0:
		_dead = true
		_die()


func _die() -> void:
	drop_health()
	var smoke := SMOKE.instantiate() as Node2D
	var game := get_tree().current_scene as Game
	if game:
		game.add_effect(smoke)
	else:
		get_parent().add_child(smoke)
	smoke.global_position = global_position

	queue_free()

func drop_health() -> void:
	var game := get_tree().current_scene as Game
	if game:
		if randf() < HEALTH_DROP_CHANCE:
			game.spawn_health_pickup(global_position)
		else:
			game.spawn_experience_pickup(global_position, experience_reward)

func _drop_experience() -> void:
	var game := get_tree().current_scene as Game
	if game:
		game.spawn_experience_pickup(global_position, experience_reward)
