extends CharacterBody2D

enum State { PATROL, WARNING, DIVE, RISE }

@export var speed: float = 120.0
@export var amplitude: float = 35.0
@export var frequency: float = 2.0

const WARNING_DISTANCE := 350.0
const WARNING_DURATION := 0.6
const DIVE_SPEED := 450.0
const RISE_SPEED := 300.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var hitbox: Area2D = $Hitbox

var start_y: float
var movement_time: float
var state := State.PATROL
var warning_time_left := 0.0
var dive_target := Vector2.ZERO
var dive_used := false
var original_sprite_modulate := Color.WHITE

func _ready() -> void:
	start_y = global_position.y
	movement_time = randf_range(0.0, TAU)
	original_sprite_modulate = sprite.modulate
	hitbox.body_entered.connect(_on_hitbox_body_entered)

func _process(delta: float) -> void:
	match state:
		State.PATROL:
			_patrol(delta)
		State.WARNING:
			_warn(delta)
		State.DIVE:
			_dive(delta)
		State.RISE:
			_rise(delta)

	if global_position.x < -200.0:
		queue_free()

func _patrol(delta: float) -> void:
	global_position.x -= speed * delta
	movement_time += delta * frequency
	global_position.y = start_y + sin(movement_time) * amplitude

	if dive_used:
		return

	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return

	var player_position := _get_player_target_position(player)
	if absf(player_position.x - global_position.x) <= WARNING_DISTANCE:
		state = State.WARNING
		warning_time_left = WARNING_DURATION

func _warn(delta: float) -> void:
	warning_time_left -= delta
	var blink_on := int(warning_time_left * 10.0) % 2 == 0
	sprite.modulate = Color(1.0, 0.35, 0.2) if blink_on else original_sprite_modulate
	if warning_time_left > 0.0:
		return

	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		_resume_patrol()
		return

	dive_target = _get_player_target_position(player)
	dive_used = true
	sprite.modulate = original_sprite_modulate
	state = State.DIVE

func _dive(delta: float) -> void:
	var distance_to_target := global_position.distance_to(dive_target)
	var travel_distance := DIVE_SPEED * delta
	if distance_to_target <= travel_distance:
		global_position = dive_target
		state = State.RISE
		return

	global_position += (dive_target - global_position).normalized() * travel_distance

func _rise(delta: float) -> void:
	global_position.x -= speed * delta
	global_position.y = move_toward(global_position.y, start_y, RISE_SPEED * delta)
	if is_equal_approx(global_position.y, start_y):
		movement_time = 0.0
		state = State.PATROL

func _resume_patrol() -> void:
	sprite.modulate = original_sprite_modulate
	state = State.PATROL

func _get_player_target_position(player: Node2D) -> Vector2:
	var player_collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if player_collision != null:
		return player_collision.global_position
	return player.global_position

func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.call("die")
