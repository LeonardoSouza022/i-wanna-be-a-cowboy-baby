
extends CharacterBody2D

signal lives_changed(new_lives: int)
signal damage_received(remaining_lives: int)
signal morreu
signal dash_cooldown_changed(remaining: float, total: float)

const jump_velocity = -420.0
const STARTING_LIVES := 3
const INVULNERABILITY_DURATION := 1.0
const DAMAGE_SHAKE_DURATION := 0.22
const DAMAGE_SHAKE_STRENGTH := 12.0
const HEAL_FEEDBACK_DURATION := 0.3
const HEAL_FLASH_COLOR := Color(2.0, 2.0, 2.0, 1.0)
const COYOTE_TIME := 0.08
const JUMP_BUFFER_TIME := 0.08
const JUMP_RELEASE_MULTIPLIER := 0.45
const DASH_DURATION := 0.15
const DASH_SOUND_FADE_DURATION := 1
const DASH_DISTANCE := 150.0
const DASH_COOLDOWN_DURATION := 1.2
const DASH_COLLIDER_SCALE := 0.75
const SCREEN_MARGIN := 8.0
const DASH_SPRITE_STRETCH := Vector2(1.15, 0.9)
@export var movement_speed: float = 300.0
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var lives := STARTING_LIVES
var dead = false
var invulnerable := false
var shake_time_left := 0.0
var camera_default_offset := Vector2.ZERO
var dash_time_left := 0.0
var dash_cooldown_remaining := 0.0
var dash_direction := 0.0
var dash_sound_player: AudioStreamPlayer
var capsule_shape: CapsuleShape2D
var original_capsule_radius := 0.0
var original_capsule_height := 0.0
var original_collision_position := Vector2.ZERO
var original_sprite_scale := Vector2.ONE
var coyote_time_left := 0.0
var jump_buffer_time_left := 0.0
var jump_cut_available := false
var heal_feedback_tween: Tween

func _ready() -> void:
	camera_default_offset = camera.offset
	original_sprite_scale = sprite.scale
	var current_shape := collision_shape.shape as CapsuleShape2D
	if current_shape == null:
		push_error("O dash do jogador requer um CapsuleShape2D.")
		return

	capsule_shape = current_shape.duplicate() as CapsuleShape2D
	collision_shape.shape = capsule_shape
	original_capsule_radius = capsule_shape.radius
	original_capsule_height = capsule_shape.height
	original_collision_position = collision_shape.position
	call_deferred("_emit_dash_cooldown")

func _process(delta: float) -> void:
	if shake_time_left > 0.0:
		shake_time_left = maxf(shake_time_left - delta, 0.0)
		var strength := DAMAGE_SHAKE_STRENGTH * shake_time_left / DAMAGE_SHAKE_DURATION
		camera.offset = camera_default_offset + Vector2(
			randf_range(-strength, strength),
			randf_range(-strength, strength)
		)
	else:
		camera.offset = camera_default_offset

func _physics_process(delta: float) -> void:
	if dead:
		return

	_update_dash_cooldown(delta)
	if (
		Input.is_action_just_pressed("dash")
		and dash_time_left <= 0.0
		and dash_cooldown_remaining <= 0.0
	):
		_start_dash()

	_update_jump_timers(delta)
	if dash_time_left > 0.0:
		velocity.x = dash_direction * DASH_DISTANCE / DASH_DURATION
	else:
		velocity.x = Input.get_axis("move_left", "move_right") * movement_speed

	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.y = 0.0
		jump_cut_available = false

	if jump_buffer_time_left > 0.0 and coyote_time_left > 0.0:
		velocity.y = jump_velocity
		jump_buffer_time_left = 0.0
		coyote_time_left = 0.0
		jump_cut_available = true
	if (
		jump_cut_available
		and not Input.is_action_pressed("jump")
		and velocity.y < 0.0
	):
		velocity.y *= JUMP_RELEASE_MULTIPLIER
		jump_cut_available = false
	elif velocity.y >= 0.0:
		jump_cut_available = false

	move_and_slide()

	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		if collision.get_collider().is_in_group("enemies"):
			die()

	_clamp_player_to_viewport()
	if dash_time_left > 0.0:
		dash_time_left = maxf(dash_time_left - delta, 0.0)
		if dash_time_left <= 0.0:
			var completed_dash_direction := dash_direction
			_end_dash()
			velocity.x = completed_dash_direction * movement_speed
			_clamp_player_to_viewport()

func _update_jump_timers(delta: float) -> void:
	if Input.is_action_just_pressed("jump"):
		jump_buffer_time_left = JUMP_BUFFER_TIME
	else:
		jump_buffer_time_left = maxf(jump_buffer_time_left - delta, 0.0)

	if is_on_floor():
		coyote_time_left = COYOTE_TIME
	else:
		coyote_time_left = maxf(coyote_time_left - delta, 0.0)

func _start_dash() -> void:
	if capsule_shape == null:
		return

	var mouse_x := get_global_mouse_position().x
	dash_direction = 1.0 if mouse_x >= collision_shape.global_position.x else -1.0
	dash_sound_player = AudioManager.play_dash()
	dash_time_left = DASH_DURATION
	dash_cooldown_remaining = DASH_COOLDOWN_DURATION
	capsule_shape.radius = original_capsule_radius * DASH_COLLIDER_SCALE
	capsule_shape.height = original_capsule_height * DASH_COLLIDER_SCALE
	collision_shape.position = original_collision_position + Vector2(
		0.0,
		(original_capsule_height - capsule_shape.height) * 0.5
	)
	sprite.scale = original_sprite_scale * DASH_SPRITE_STRETCH
	dash_cooldown_changed.emit(dash_cooldown_remaining, DASH_COOLDOWN_DURATION)

func _end_dash() -> void:
	dash_time_left = 0.0
	AudioManager.stop_sound(dash_sound_player, DASH_SOUND_FADE_DURATION)
	dash_sound_player = null
	if capsule_shape != null:
		capsule_shape.radius = original_capsule_radius
		capsule_shape.height = original_capsule_height
		collision_shape.position = original_collision_position
	sprite.scale = original_sprite_scale
	dash_direction = 0.0

func _update_dash_cooldown(delta: float) -> void:
	if dash_cooldown_remaining <= 0.0:
		return

	dash_cooldown_remaining = maxf(dash_cooldown_remaining - delta, 0.0)
	dash_cooldown_changed.emit(dash_cooldown_remaining, DASH_COOLDOWN_DURATION)

func _emit_dash_cooldown() -> void:
	dash_cooldown_changed.emit(dash_cooldown_remaining, DASH_COOLDOWN_DURATION)

func _clamp_player_to_viewport() -> void:
	if capsule_shape == null:
		return

	var viewport_size := get_viewport_rect().size / camera.zoom
	var camera_center := camera.get_screen_center_position()
	var half_viewport := viewport_size * 0.5
	var collider_extents := Vector2(capsule_shape.radius, capsule_shape.height * 0.5)
	var minimum := camera_center - half_viewport + collider_extents + Vector2.ONE * SCREEN_MARGIN
	var maximum := camera_center + half_viewport - collider_extents - Vector2.ONE * SCREEN_MARGIN
	minimum.x = minf(minimum.x, camera_center.x)
	minimum.y = minf(minimum.y, camera_center.y)
	maximum.x = maxf(maximum.x, camera_center.x)
	maximum.y = maxf(maximum.y, camera_center.y)

	var collider_center := collision_shape.global_position
	var clamped_center := Vector2(
		clampf(collider_center.x, minimum.x, maximum.x),
		clampf(collider_center.y, minimum.y, maximum.y)
	)
	var hit_horizontal_boundary := not is_equal_approx(collider_center.x, clamped_center.x)
	var dash_hit_boundary := (
		(collider_center.x < minimum.x and dash_direction < 0.0)
		or (collider_center.x > maximum.x and dash_direction > 0.0)
	)
	global_position += clamped_center - collider_center
	if hit_horizontal_boundary:
		velocity.x = 0.0
	if not is_equal_approx(collider_center.y, clamped_center.y):
		velocity.y = 0.0

	if dash_time_left > 0.0 and dash_hit_boundary:
		_end_dash()
		_clamp_player_to_viewport()

func heal_one_life() -> bool:
	if dead or lives >= STARTING_LIVES:
		return false

	lives += 1
	lives_changed.emit(lives)
	_show_heal_feedback()
	return true

func _show_heal_feedback() -> void:
	if heal_feedback_tween != null and heal_feedback_tween.is_running():
		heal_feedback_tween.kill()

	sprite.modulate = HEAL_FLASH_COLOR
	heal_feedback_tween = create_tween()
	heal_feedback_tween.tween_property(
		sprite,
		"modulate",
		Color.WHITE,
		HEAL_FEEDBACK_DURATION
	)

func die() -> void:
	if dead or invulnerable:
		return

	if heal_feedback_tween != null and heal_feedback_tween.is_running():
		heal_feedback_tween.kill()

	lives -= 1
	lives_changed.emit(lives)
	damage_received.emit(lives)
	shake_time_left = DAMAGE_SHAKE_DURATION
	if lives <= 0:
		dead = true
		_end_dash()
		sprite.modulate = Color(1.0, 0.25, 0.2)
		get_tree().paused = true
		morreu.emit()
		return

	invulnerable = true
	var blink_interval := INVULNERABILITY_DURATION / 10.0
	for _blink in range(5):
		sprite.modulate = Color(1.0, 0.25, 0.2, 0.55)
		await get_tree().create_timer(blink_interval).timeout
		sprite.modulate = Color(1.0, 1.0, 1.0, 0.3)
		await get_tree().create_timer(blink_interval).timeout

	sprite.modulate = Color.WHITE
	invulnerable = false
