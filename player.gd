
extends CharacterBody2D

signal lives_changed(new_lives: int)

const jump_velocity = -300.0
const STARTING_LIVES := 3
const INVULNERABILITY_DURATION := 1.0
@export var movement_speed: float = 300.0
@onready var sprite = $AnimatedSprite2D
@onready var colisionshape = $CollisionShape2D

var lives := STARTING_LIVES
var dead = false
var invulnerable := false

func _physics_process(delta: float) -> void:
	velocity.x = Input.get_axis("move_left", "move_right") * movement_speed

	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.y = 0.0

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	move_and_slide()
	
	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		if collision.get_collider().is_in_group("enemies"):
			die()

func die() -> void:
	if dead or invulnerable:
		return

	lives -= 1
	lives_changed.emit(lives)
	if lives == 0:
		dead = true
		get_tree().paused = true
		return

	invulnerable = true
	await get_tree().create_timer(INVULNERABILITY_DURATION).timeout
	invulnerable = false
