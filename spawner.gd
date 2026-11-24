
extends Node2D

@onready var spawn_timer = $SpawnTimer
@onready var house_spawn_timer = $HouseSpawnTimer
@onready var spawn_point = $GroundSpawnPoint
@onready var flying_spawn_point = $FlyingSpawnPoint
@onready var background_sprite: Sprite2D = $"../Background/Sprite2D"

const FLYING_SPAWN_CHANCE := 0.45
const MIN_FLYING_SPAWN_GAP := 4.0

var house_enemy_scene = preload("res://inimigo_casa.tscn")
var active_house: Node2D
var last_flying_spawn_time := -1000.0

var ground_enemies_scene = [
	preload("res://inimigo_1.tscn"),
	preload("res://inimigo_2.tscn"),
	preload("res://inimigo_refletor.tscn")
]

var flying_enemies_scene = [
	preload("res://inimigo_voador_1.tscn"),
	preload("res://inimigo_voador_2.tscn")
]

func _ready() -> void:
	randomize()
	spawn_timer.timeout.connect(spawn_random_enemy)
	house_spawn_timer.timeout.connect(spawn_house_enemy)
	start_spawn_timer()
	start_house_spawn_timer()

func spawn_random_enemy() -> void:
	var spawn_flying := randf() < FLYING_SPAWN_CHANCE
	var current_time := Time.get_ticks_msec() / 1000.0
	if spawn_flying and current_time - last_flying_spawn_time < MIN_FLYING_SPAWN_GAP:
		spawn_flying = false

	var enemy_scene: PackedScene
	var spawn_y: float
	if spawn_flying:
		enemy_scene = flying_enemies_scene.pick_random() as PackedScene
		spawn_y = flying_spawn_point.global_position.y + randf_range(-100.0, 100.0)
		last_flying_spawn_time = current_time
	else:
		enemy_scene = ground_enemies_scene.pick_random() as PackedScene
		spawn_y = spawn_point.global_position.y

	var enemy = enemy_scene.instantiate()
	add_child(enemy)
	enemy.global_position.x = get_spawn_x()
	enemy.global_position.y = spawn_y
	start_spawn_timer()

func spawn_house_enemy() -> void:
	if is_instance_valid(active_house):
		start_house_spawn_timer()
		return

	var enemy = house_enemy_scene.instantiate()
	add_child(enemy)
	active_house = enemy
	enemy.set("speed", background_sprite.get("speed"))
	enemy.global_position = Vector2(get_spawn_x() + 120.0, spawn_point.global_position.y)
	start_house_spawn_timer()

func start_spawn_timer() -> void:
	spawn_timer.wait_time = randf_range(1.2, 2.4)
	spawn_timer.start()

func start_house_spawn_timer() -> void:
	house_spawn_timer.wait_time = randf_range(10.0, 16.0)
	house_spawn_timer.start()

func get_spawn_x() -> float:
	var camera = get_viewport().get_camera_2d()
	var screen_size = get_viewport_rect().size
	var world_width = screen_size.x * camera.zoom.x
	return camera.get_screen_center_position().x + world_width / 2 + 50
