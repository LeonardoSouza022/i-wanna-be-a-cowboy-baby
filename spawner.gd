extends Node2D

signal wave_started(wave_number: int, title: String)
signal boss_warning
signal boss_spawned(boss: Node2D)

const MAX_LIVE_ENEMIES := 5
const WAVE_SPAWN_COUNT := 5
const SPAWN_INTERVAL_START := 3.0
const SPAWN_INTERVAL_END := 1.2
const BETWEEN_WAVES_PAUSE := 3.0
const BOSS_WARNING_DURATION := 3.0

@onready var wave_timer: Timer = $WaveTimer
@onready var spawn_point: Marker2D = $GroundSpawnPoint
@onready var ground_enemy_spawn_point: Marker2D = $GroundEnemySpawnPoint
@onready var flying_spawn_point: Marker2D = $FlyingSpawnPoint
@onready var background_sprite: Sprite2D = $"../Background/Sprite2D"

var house_enemy_scene = preload("res://inimigo_casa.tscn")
var boss_scene = preload("res://boss.tscn")
var reflector_enemy_scene = preload("res://inimigo_refletor.tscn")
var active_house: Node2D

var ground_enemies_scene = [
	preload("res://inimigo_1.tscn"),
	preload("res://inimigo_2.tscn")
]

var flying_enemies_scene = [
	preload("res://inimigo_voador_1.tscn"),
	preload("res://inimigo_voador_2.tscn")
]

func _ready() -> void:
	randomize()
	call_deferred("_run_wave_schedule")

func _run_wave_schedule() -> void:
	var wave_titles: Array[String] = [
		"Ameaças terrestres",
		"Ataque aéreo e terrestre",
		"Escudos e recompensa",
		"Ataque combinado"
	]
	for wave_index in range(wave_titles.size()):
		var wave_number := wave_index + 1
		wave_started.emit(wave_number, wave_titles[wave_index])
		for spawn_index in range(WAVE_SPAWN_COUNT):
			await _wait_for_spawn_slot()
			_spawn_wave_enemy(wave_number, spawn_index)
			var interval_progress := float(spawn_index) / float(WAVE_SPAWN_COUNT - 1)
			await _wait(lerpf(SPAWN_INTERVAL_START, SPAWN_INTERVAL_END, interval_progress))
		await _wait(BETWEEN_WAVES_PAUSE)

	_clear_active_enemies()
	boss_warning.emit()
	await _wait(BOSS_WARNING_DURATION)
	_spawn_boss()

func _spawn_wave_enemy(wave_number: int, spawn_index: int) -> void:
	match wave_number:
		1:
			_spawn_ground_enemy()
		2:
			if spawn_index % 2 == 0:
				_spawn_ground_enemy()
			else:
				_spawn_flying_enemy()
		3:
			match spawn_index:
				0, 3:
					_spawn_enemy(reflector_enemy_scene, ground_enemy_spawn_point.global_position.y)
				1:
					_spawn_bounty_target()
				2:
					_spawn_flying_enemy()
				_:
					_spawn_ground_enemy()
		4:
			match spawn_index:
				0:
					_spawn_house_enemy()
				1:
					_spawn_flying_enemy()
				2:
					_spawn_ground_enemy()
				3:
					_spawn_enemy(reflector_enemy_scene, ground_enemy_spawn_point.global_position.y)
				_:
					_spawn_bounty_target()

func _wait_for_spawn_slot() -> void:
	while get_tree().get_nodes_in_group("enemies").size() >= MAX_LIVE_ENEMIES:
		await _wait(0.25)

func _wait(seconds: float) -> void:
	wave_timer.start(seconds)
	await wave_timer.timeout

func _spawn_ground_enemy() -> void:
	var enemy_scene := ground_enemies_scene.pick_random() as PackedScene
	_spawn_enemy(enemy_scene, ground_enemy_spawn_point.global_position.y)

func _spawn_flying_enemy() -> void:
	var enemy_scene := flying_enemies_scene.pick_random() as PackedScene
	var spawn_y := flying_spawn_point.global_position.y + randf_range(-60.0, 60.0)
	_spawn_enemy(enemy_scene, spawn_y)

func _spawn_bounty_target() -> void:
	var enemy_scene := ground_enemies_scene.pick_random() as PackedScene
	var enemy := _spawn_enemy(enemy_scene, ground_enemy_spawn_point.global_position.y)
	if enemy == null:
		return

	enemy.add_to_group("bounty_targets")
	var marker := Label.new()
	marker.text = "ALVO +30"
	marker.position = Vector2(-45.0, -50.0)
	marker.size = Vector2(90.0, 24.0)
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	marker.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
	marker.add_theme_color_override("font_outline_color", Color.BLACK)
	marker.add_theme_constant_override("outline_size", 4)
	marker.add_theme_font_size_override("font_size", 16)
	marker.z_index = 1
	enemy.add_child(marker)

func _spawn_enemy(enemy_scene: PackedScene, spawn_y: float) -> Node2D:
	var enemy := enemy_scene.instantiate() as Node2D
	if enemy == null:
		push_error("A cena do inimigo precisa ter um nó raiz Node2D.")
		return null

	var spawn_position := Vector2(get_spawn_x(), spawn_y)
	enemy.position = to_local(spawn_position)
	add_child(enemy)
	return enemy

func _spawn_house_enemy() -> void:
	var enemy := house_enemy_scene.instantiate() as Node2D
	if enemy == null:
		push_error("A cena da casa precisa ter um nó raiz Node2D.")
		return

	add_child(enemy)
	active_house = enemy
	enemy.set("speed", background_sprite.get("speed"))
	enemy.global_position = Vector2(get_spawn_x() + 120.0, spawn_point.global_position.y)

func _clear_active_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		if is_instance_valid(active_house) and active_house.is_ancestor_of(enemy):
			continue
		enemy.queue_free()

	if is_instance_valid(active_house):
		active_house.queue_free()
	active_house = null

func _spawn_boss() -> void:
	var boss := boss_scene.instantiate() as Node2D
	if boss == null:
		push_error("A cena do Xerife Mutante precisa ter um nó raiz CharacterBody2D.")
		return

	var camera := get_viewport().get_camera_2d()
	var target_x := get_spawn_x() - 300.0
	if camera != null:
		target_x = camera.get_screen_center_position().x + 250.0

	boss.set("target_x", target_x)
	boss.set("base_y", spawn_point.global_position.y - 30.0)
	boss.set("ground_enemy_spawn_y", ground_enemy_spawn_point.global_position.y)
	add_child(boss)
	boss.global_position = Vector2(get_spawn_x() + 100.0, spawn_point.global_position.y - 30.0)
	boss_spawned.emit(boss)

func get_spawn_x() -> float:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		push_error("A câmera do jogador precisa estar ativa para gerar inimigos.")
		return spawn_point.global_position.x

	var screen_size := get_viewport_rect().size
	var world_width := screen_size.x * camera.zoom.x
	return camera.get_screen_center_position().x + world_width / 2.0 + 50.0
