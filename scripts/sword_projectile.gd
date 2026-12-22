class_name SwordProjectile
extends Area2D

## The W combo ability's projectile: a thrown longsword that flies straight
## along its launch direction, piercing every enemy it passes through, and
## despawns once it has travelled its fixed range.

const TRAVEL_DISTANCE: float = 700.0
const SPEED: float = 900.0

var _travelled: float = 0.0
var _hit_bodies: Dictionary = {}


func _physics_process(delta: float) -> void:
	var direction := Vector2.RIGHT.rotated(rotation)

	position += direction * SPEED * delta

	_travelled += SPEED * delta
	if _travelled >= TRAVEL_DISTANCE:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if not body.has_method("take_damage"):
		return

	var body_id: int = body.get_instance_id()
	if _hit_bodies.has(body_id):
		return

	_hit_bodies[body_id] = true
	body.take_damage()