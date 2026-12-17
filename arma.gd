extends Node2D

const BALA = preload("res://bala.tscn")
const MAX_AMMO := 6
const RELOAD_DURATION := 1.5
@onready var cano: Marker2D = $Marker2D
@onready var cano_sprite = $Sprite2D
@onready var recarregar = $Relouding
var escala_inicial: Vector2
var contagem_balas = 0
var recarregando = false
var reload_generation := 0
var reload_sound_player: AudioStreamPlayer

func _ready() -> void:
	escala_inicial = scale

func _process(_delta: float) -> void:
	look_at(get_global_mouse_position())

	rotation_degrees = wrap(rotation_degrees, 0, 360)

	if rotation_degrees > 90 and rotation_degrees < 270:
		scale = Vector2(escala_inicial.x, -escala_inicial.y)
	else:
		scale = escala_inicial

	if Input.is_action_just_pressed("atirar") and not recarregando:
		var instancia_bala = BALA.instantiate()
		get_tree().current_scene.add_child(instancia_bala)
		instancia_bala.global_position = cano.global_position
		instancia_bala.global_rotation = global_rotation
		AudioManager.play_gunshot()
		contagem_balas += 1
		if contagem_balas >= MAX_AMMO:
			contagem_balas = 0
			await _start_reload()

func instant_reload() -> bool:
	if not recarregando and contagem_balas <= 0:
		return false

	AudioManager.play_reload(0.3)
	reload_generation += 1
	contagem_balas = 0
	_finish_reload()
	return true

func _start_reload() -> void:
	reload_generation += 1
	var current_generation := reload_generation
	reload_sound_player = AudioManager.play_reload()
	cano_sprite.hide()
	recarregar.show()
	recarregando = true
	await get_tree().create_timer(RELOAD_DURATION).timeout
	if current_generation != reload_generation:
		return

	_finish_reload()

func _finish_reload() -> void:
	AudioManager.stop_sound(reload_sound_player)
	reload_sound_player = null
	recarregar.hide()
	cano_sprite.show()
	recarregando = false
