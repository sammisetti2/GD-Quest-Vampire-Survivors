extends CharacterBody2D
 
@onready var happy_boo: Node2D = %HappyBoo
@onready var hurtbox: Area2D = $Hurtbox
@onready var progress_bar: ProgressBar = $ProgressBar
@onready var damage_taken: AudioStreamPlayer2D = $DamageTaken

const MAX_HEALTH: float = 100.0
const DAMAGE_RATE: float = 5.0

var health: float = MAX_HEALTH

signal game_over


func _ready() -> void:
	progress_bar.value = health

func heal(amount: float) -> void:
	health = min(health + amount, MAX_HEALTH)
	progress_bar.value = health

func _physics_process(delta: float) -> void:
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * 400
	if direction != Vector2.ZERO:
		happy_boo.play_walk_animation()
	else:
		happy_boo.play_idle_animation()
	move_and_slide()
	
	check_damage(delta)
	
	

func check_damage(delta: float) -> void:
	var overlapping_bodies = hurtbox.get_overlapping_bodies()
	var overlapping_areas = hurtbox.get_overlapping_areas()
	
	if overlapping_bodies.size() > 0:
		health -= DAMAGE_RATE * overlapping_bodies.size() * delta
		progress_bar.value = health
		if not damage_taken.playing:
			damage_taken.play()
		if health <= 0:
			damage_taken.stop()
			emit_signal("game_over")
	elif overlapping_areas.size() > 0:
		health -= 5 *delta
		progress_bar.value = health
		if not damage_taken.playing:
			damage_taken.play()
		if health <= 0:
			damage_taken.stop()
			emit_signal("game_over")
	elif damage_taken.playing:
		damage_taken.stop()
	
	
