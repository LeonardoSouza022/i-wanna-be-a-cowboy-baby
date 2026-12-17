extends CharacterBody2D

@export var speed: float = 120.0
@export var amplitude: float = 24.0
@export var frequency: float = 1.8

const SHIELDED_SPEED := 160.0
const STUN_DURATION := 1.5
const STUN_COLOR := Color(0.55, 0.55, 0.55, 1.0)

@onready var aura: Polygon2D = $Aura
@onready var sprite: AnimatedSprite2D = $Sprite2D
@onready var hitbox: Area2D = $Hitbox

var start_y: float
var movement_time: float
var shield_active := true
var original_sprite_modulate := Color.WHITE

func _ready() -> void:
	start_y = global_position.y
	movement_time = randf_range(0.0, TAU)
	original_sprite_modulate = sprite.modulate
	sprite.play(&"shielded")
	hitbox.body_entered.connect(_on_hitbox_body_entered)

func _process(delta: float) -> void:
	var current_speed := SHIELDED_SPEED if shield_active else speed
	global_position.x -= current_speed * delta
	movement_time += delta * frequency
	global_position.y = start_y + sin(movement_time) * amplitude

	if global_position.x < -200.0:
		queue_free()

func stun_shield() -> void:
	if not shield_active:
		return

	shield_active = false
	remove_from_group("bullet_reflectors")
	aura.hide()
	sprite.play(&"stunned")
	sprite.modulate = STUN_COLOR
	await get_tree().create_timer(STUN_DURATION).timeout
	if not is_inside_tree():
		return

	shield_active = true
	add_to_group("bullet_reflectors")
	aura.show()
	sprite.play(&"shielded")
	sprite.modulate = original_sprite_modulate

func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.call("die")
