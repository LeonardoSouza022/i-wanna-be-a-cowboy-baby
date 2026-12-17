extends CharacterBody2D

enum AttackType { FAN, CHARGE, SUMMON }

signal health_changed(current_health: int, maximum_health: int)
signal phase_changed(current_phase: int)
signal defeated

const BULLET_SCENE = preload("res://bala.tscn")
const GROUND_ENEMY_SCENE = preload("res://inimigo_1.tscn")
const FLYING_ENEMY_SCENE = preload("res://inimigo_voador_1.tscn")
const ATTACK_WINDUP_DURATION := 0.7

@export var maximum_health := 30
@export var target_x := 850.0
@export var base_y := 526.0
@export var ground_enemy_spawn_y := 486.0

@onready var boss_sprite: Sprite2D = $Sprite2D
@onready var muzzle: Marker2D = $Muzzle
@onready var attack_timer: Timer = $AttackTimer
@onready var hitbox: Area2D = $Hitbox

var health := maximum_health
var current_phase := 1
var entering := true
var charging := false
var dead := false
var invulnerable := false
var attack_index := 0
var attack_windup := false
var pending_attack := AttackType.FAN
var movement_time := 0.0

func _ready() -> void:
	health = maximum_health
	add_to_group("boss")
	add_to_group("enemies")
	attack_timer.timeout.connect(_on_attack_timer_timeout)
	hitbox.body_entered.connect(_on_hitbox_body_entered)
	var player := get_tree().get_first_node_in_group("player") as PhysicsBody2D
	if player != null:
		add_collision_exception_with(player)
	health_changed.emit(health, maximum_health)
	phase_changed.emit(current_phase)

func _process(delta: float) -> void:
	if dead:
		return

	if entering:
		if global_position.x > target_x:
			global_position.x -= 220.0 * delta
		else:
			global_position.x = target_x
			entering = false
			attack_timer.start(2.0)
		return

	if charging:
		global_position.x -= 700.0 * delta
		if global_position.x <= 220.0:
			charging = false
			global_position.x = target_x
			attack_timer.start(_get_attack_recovery_duration())
		return

	movement_time += delta
	global_position.x = target_x + sin(movement_time * 0.8) * 35.0
	global_position.y = base_y + sin(movement_time * 1.4) * 12.0

func take_damage() -> void:
	if invulnerable or dead:
		return

	health -= 1
	health_changed.emit(health, maximum_health)
	boss_sprite.modulate = Color(1.8, 0.5, 0.5)

	_update_phase()

	if health <= 0:
		_die()
		return

	invulnerable = true
	await get_tree().create_timer(0.12).timeout
	if is_instance_valid(boss_sprite):
		boss_sprite.modulate = Color(1.5, 0.75, 0.3) if attack_windup else Color.WHITE
	invulnerable = false

func _update_phase() -> void:
	var new_phase := 1
	if health <= maximum_health / 3:
		new_phase = 3
	elif health <= maximum_health * 2 / 3:
		new_phase = 2

	if new_phase == current_phase:
		return

	current_phase = new_phase
	phase_changed.emit(current_phase)

func _on_attack_timer_timeout() -> void:
	if entering or dead or charging:
		return

	if attack_windup:
		attack_windup = false
		boss_sprite.modulate = Color.WHITE
		_perform_pending_attack()
		if not charging:
			attack_timer.start(_get_attack_recovery_duration())
		return

	attack_index += 1
	pending_attack = _choose_attack()
	attack_windup = true
	boss_sprite.modulate = Color(1.5, 0.75, 0.3)
	attack_timer.start(ATTACK_WINDUP_DURATION)

func _choose_attack() -> AttackType:
	match current_phase:
		1:
			return AttackType.FAN
		2:
			if attack_index % 3 == 0:
				return AttackType.SUMMON
			if attack_index % 2 == 0:
				return AttackType.CHARGE
		3:
			if attack_index % 4 == 0:
				return AttackType.SUMMON
			if attack_index % 2 == 0:
				return AttackType.CHARGE
	return AttackType.FAN

func _perform_pending_attack() -> void:
	match pending_attack:
		AttackType.FAN:
			_fire_fan(2 + current_phase)
		AttackType.CHARGE:
			_start_charge()
		AttackType.SUMMON:
			_summon_reinforcement()

func _get_attack_recovery_duration() -> float:
	match current_phase:
		3:
			return 0.85
		2:
			return 1.1
		_:
			return 1.3

func _fire_fan(bullet_count: int) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return

	var target_position: Vector2 = player.global_position
	var player_collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if player_collision != null:
		target_position = player_collision.global_position

	var base_angle := (target_position - muzzle.global_position).angle()
	var spread_step := 0.22
	var start_index := -(bullet_count / 2)

	for index in range(bullet_count):
		var angle_offset := (start_index + index) * spread_step
		_spawn_enemy_bullet(base_angle + angle_offset)

func _spawn_enemy_bullet(angle: float) -> void:
	var bullet := BULLET_SCENE.instantiate() as Area2D
	if bullet == null:
		return

	get_tree().current_scene.add_child(bullet)
	bullet.global_position = muzzle.global_position
	bullet.global_rotation = angle
	bullet.set("is_enemy_bullet", true)
	bullet.set("velocidade", 420.0)

func _start_charge() -> void:
	charging = true
	attack_timer.stop()

func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.call("die")

func _summon_reinforcement() -> void:
	var camera := get_viewport().get_camera_2d()
	var camera_center_x := camera.get_screen_center_position().x if camera != null else target_x

	var ground_enemy := GROUND_ENEMY_SCENE.instantiate() as CharacterBody2D
	get_tree().current_scene.add_child(ground_enemy)
	ground_enemy.global_position = Vector2(camera_center_x + 530.0, ground_enemy_spawn_y)

	var flying_enemy := FLYING_ENEMY_SCENE.instantiate() as CharacterBody2D
	var current_scene := get_tree().current_scene as Node2D
	flying_enemy.position = current_scene.to_local(Vector2(camera_center_x + 470.0, base_y - 250.0))
	current_scene.add_child(flying_enemy)

func _die() -> void:
	dead = true
	charging = false
	attack_timer.stop()
	hitbox.set_deferred("monitoring", false)
	remove_from_group("enemies")
	boss_sprite.modulate = Color(1.5, 1.2, 0.3)
	defeated.emit()
	await get_tree().create_timer(1.0).timeout
	queue_free()
