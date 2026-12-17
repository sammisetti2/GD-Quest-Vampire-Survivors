extends Node2D

const MOB_SCENE = preload("res://scenes/mob.tscn")
const SNOWMAN_SCENE = preload("res://scenes/snowman_mob.tscn")

@onready var path_follow_2d: PathFollow2D = %PathFollow2D
@onready var mobs: Node2D = $Mobs
@onready var game_over: CanvasLayer = $GameOver


func spawn_mob() -> void:
	var new_mob = MOB_SCENE.instantiate()
	path_follow_2d.progress_ratio = randf()
	mobs.add_child(new_mob)
	new_mob.global_position = path_follow_2d.global_position

func spawn_snowman() -> void:
	#instantiating object from preloaded resource
	#adding it to scenetree
	var new_snowman = SNOWMAN_SCENE.instantiate()
	mobs.add_child(new_snowman)
	
	#getting a random point on the path2d
	#setting global position of new object on that position on path2d
	path_follow_2d.progress_ratio = randf()
	new_snowman.global_position = path_follow_2d.global_position

func _on_timer_timeout() -> void:
	spawn_mob()


func _on_player_game_over() -> void:
	game_over.show()
	get_tree().paused = true


func _on_snowman_spawn_timer_timeout() -> void:
	spawn_snowman()
