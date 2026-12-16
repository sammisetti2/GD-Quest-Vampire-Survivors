extends CharacterBody2D

#The below line is temporary and only works as long as the path from the root for the player node doesn't change
#For example, if player node gets nested as a child of another node later then this will throw an error
@onready var player: CharacterBody2D = $"../../Player"
@onready var slime: Node2D = %Slime

const SMOKE = preload("uid://dhmhmrth6rdce")

var health: int = 3

const speed: float = 200


func _ready() -> void:
	slime.play_walk()

func _physics_process(delta: float) -> void:
	var direction = global_position.direction_to(player.global_position)
	velocity = direction * speed
	move_and_slide()

func take_damage() -> void:
	health -= 1
	slime.play_hurt()
	if health == 0:
		queue_free()
		var smoke = SMOKE.instantiate()
		get_parent().add_child(smoke)
		smoke.global_position = global_position
