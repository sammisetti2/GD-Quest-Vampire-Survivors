class_name Player
extends CharacterBody2D

signal game_over
signal experience_changed(current: int, required: int, level: int)
signal sword_cooldown_changed(remaining: float, total: float)

const MAX_HEALTH: float = 100.0
const DAMAGE_RATE: float = 10.0
const MAX_LEVEL: int = 10
const EXPERIENCE_PER_LEVEL: int = 3

@onready var happy_boo: Node2D = %HappyBoo
@onready var hurtbox: Area2D = $Hurtbox
@onready var progress_bar: ProgressBar = $ProgressBar
@onready var damage_taken: AudioStreamPlayer2D = $DamageTaken
@onready var sword_spin: SwordSpin = $SwordSpin

@export var Gun: Area2D

var health: float = MAX_HEALTH
var level: int = 1
var experience: int = 0
var experience_to_next_level: int = EXPERIENCE_PER_LEVEL


func _ready() -> void:
	progress_bar.value = health
	sword_spin.cooldown_changed.connect(_on_sword_spin_cooldown_changed)

func _process(delta: float) -> void:
	passive_health_regen(delta)
	
func _physics_process(delta: float) -> void:
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * 400
	if direction != Vector2.ZERO:
		happy_boo.play_walk_animation()
	else:
		happy_boo.play_idle_animation()
	move_and_slide()
	
	check_damage(delta)

func heal(amount: float) -> void:
	health = min(health + amount, MAX_HEALTH)
	progress_bar.value = health

func passive_health_regen(delta: float) -> void:
	health = min(health + 0.5 * delta, 100)
	progress_bar.value = health

func add_experience(amount: int) -> void:
	if level >= MAX_LEVEL:
		return

	experience += amount

	while experience >= experience_to_next_level and level < MAX_LEVEL:
		experience -= experience_to_next_level
		level += 1
		Gun.increase_fire_rate()
		if level >= MAX_LEVEL:
			experience = 0
			experience_to_next_level = 0
		else:
			experience_to_next_level = level * EXPERIENCE_PER_LEVEL

	experience_changed.emit(experience, experience_to_next_level, level)


	
	

func _on_sword_spin_cooldown_changed(remaining: float, total: float) -> void:
	sword_cooldown_changed.emit(remaining, total)


func check_damage(delta: float) -> void:
	var overlapping_bodies = hurtbox.get_overlapping_bodies()
	
	if overlapping_bodies.size() > 0:
		health -= DAMAGE_RATE * overlapping_bodies.size() * delta
		progress_bar.value = health
		if not damage_taken.playing:
			damage_taken.play()
		if health <= 0:
			emit_signal("game_over")
	elif damage_taken.playing:
		damage_taken.stop()

func take_damage() -> void:
	health -= 10
	progress_bar.value = health
	if not damage_taken.playing:
			damage_taken.play()
	
	if health <= 0:
		emit_signal("game_over")
	
	
	
	
