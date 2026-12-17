extends Node2D

@export var speed: float = 150.0

const BULLET_SCENE = preload("res://bala.tscn")

@onready var window_enemy: CharacterBody2D = $WindowEnemy
@onready var enemy_sprite: Sprite2D = $WindowEnemy/Sprite2D
@onready var enemy_collision: CollisionShape2D = $WindowEnemy/CollisionShape2D
@onready var muzzle: Marker2D = $Muzzle
@onready var fire_timer: Timer = $FireTimer
@onready var window_notifier: VisibleOnScreenNotifier2D = $WindowNotifier

var window_on_screen := false

func _ready() -> void:
	fire_timer.timeout.connect(_on_fire_timer_timeout)
	window_notifier.screen_entered.connect(_on_window_screen_entered)
	window_notifier.screen_exited.connect(_on_window_screen_exited)
	window_enemy.visible = true
	enemy_collision.set_deferred("disabled", false)

func _process(delta: float) -> void:
	if not is_instance_valid(window_enemy):
		fire_timer.stop()
	else:
		_face_player()

	global_position.x -= speed * delta
	if global_position.x < -260.0:
		queue_free()
		return

func _on_fire_timer_timeout() -> void:
	if not is_instance_valid(window_enemy):
		fire_timer.stop()
		return

	if not window_on_screen:
		return

	_fire_at_player()
	fire_timer.start(randf_range(0.9, 2.8))

func _on_window_screen_entered() -> void:
	window_on_screen = true
	if is_instance_valid(window_enemy):
		fire_timer.start(randf_range(0.8, 1.8))

func _on_window_screen_exited() -> void:
	window_on_screen = false
	fire_timer.stop()

func _face_player() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return

	var target_position: Vector2 = player.global_position
	var player_collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if player_collision != null:
		target_position = player_collision.global_position
	enemy_sprite.flip_h = target_position.x < window_enemy.global_position.x

func _fire_at_player() -> void:
	if not window_on_screen or not _is_muzzle_on_screen():
		return

	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return

	var target_position: Vector2 = player.global_position
	var player_collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if player_collision != null:
		target_position = player_collision.global_position

	var bullet := BULLET_SCENE.instantiate() as Area2D
	if bullet == null:
		push_error("A cena da bala da casa precisa ter um nó raiz Area2D.")
		return
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = muzzle.global_position
	bullet.global_rotation = (target_position - muzzle.global_position).angle()
	bullet.set("is_enemy_bullet", true)

func _is_muzzle_on_screen() -> bool:
	var screen_position: Vector2 = get_viewport().get_canvas_transform() * muzzle.global_position
	return get_viewport_rect().has_point(screen_position)
