extends Node2D

const GAME_OVER_SCENE = preload("res://game_over.tscn")
const PAUSE_MENU_SCENE = preload("res://pause_menu.tscn")

@onready var score_label: Label = $HUD/ScoreLabel
@onready var lives_label: Label = $HUD/LivesLabel
@onready var dash_label: Label = $HUD/DashLabel
@onready var dash_progress: ProgressBar = $HUD/DashProgress
@onready var charge_label: Label = $HUD/ChargeLabel
@onready var charge_progress: ProgressBar = $HUD/ChargeProgress
@onready var player: CharacterBody2D = $Player
@onready var weapon: Node2D = $Player/arma
@onready var speech_bubble: Control = $HUD/SpeechBubble
@onready var phrase_label: Label = $HUD/SpeechBubble/Visuals/Bubble/Phrase
@onready var player_anchor: Node2D = $Player/AnimatedSprite2D
@onready var boss_name_label: Label = $HUD/BossNameLabel
@onready var boss_health_bar: ProgressBar = $HUD/BossHealthBar
@onready var boss_phase_label: Label = $HUD/BossPhaseLabel
@onready var wave_status_label: Label = $HUD/WaveStatusLabel
@onready var spawner: Node2D = $Spawner

var phrase_time_left := 0.0
var wave_status_time_left := 0.0
var end_screen_pending := false
var end_screen_shown := false
const SPEECH_BUBBLE_OFFSET := Vector2(-100, -280)

func _ready() -> void:
	ScoreManager.reset()
	phrase_time_left = 0.0
	speech_bubble.hide()
	boss_name_label.hide()
	boss_health_bar.hide()
	boss_phase_label.hide()
	wave_status_label.hide()
	ScoreManager.score_changed.connect(_on_score_changed)
	ScoreManager.phrase_triggered.connect(_on_phrase_triggered)
	ScoreManager.bounty_completed.connect(_on_bounty_completed)
	ScoreManager.kill_meter_changed.connect(_on_kill_meter_changed)
	player.connect("lives_changed", _on_lives_changed)
	player.connect("damage_received", _on_player_damaged)
	player.connect("morreu", _on_player_died)
	player.connect("dash_cooldown_changed", _on_dash_cooldown_changed)
	spawner.connect("wave_started", _on_wave_started)
	spawner.connect("boss_warning", _on_boss_warning)
	spawner.connect("boss_spawned", _on_boss_spawned)
	_on_score_changed(ScoreManager.score)
	_on_lives_changed(int(player.get("lives")))
	_on_kill_meter_changed(ScoreManager.kill_meter, ScoreManager.KILL_METER_MAX)

func _process(delta: float) -> void:
	_update_speech_bubble_position()

	if Input.is_action_just_pressed("curar"):
		_try_heal()
	if Input.is_action_just_pressed("recarga_instantanea"):
		_try_instant_reload()

	if phrase_time_left > 0.0:
		phrase_time_left -= delta
		if phrase_time_left <= 0.0:
			speech_bubble.hide()

	if wave_status_time_left > 0.0:
		wave_status_time_left -= delta
		if wave_status_time_left <= 0.0:
			wave_status_label.hide()

func _unhandled_input(event: InputEvent) -> void:
	if (
		not event.is_action_pressed("ui_cancel")
		or event.is_echo()
		or end_screen_pending
		or end_screen_shown
		or get_tree().paused
	):
		return

	get_viewport().set_input_as_handled()
	var pause_menu := PAUSE_MENU_SCENE.instantiate() as CanvasLayer
	if pause_menu == null:
		push_error("A cena de pausa precisa ter um nó raiz CanvasLayer.")
		return

	AudioManager.play_ui_click()
	add_child(pause_menu)
	get_tree().paused = true

func _update_speech_bubble_position() -> void:
	var screen_position: Vector2 = get_viewport().get_canvas_transform() * player_anchor.global_position
	speech_bubble.position = screen_position + SPEECH_BUBBLE_OFFSET

func _on_score_changed(new_score: int) -> void:
	score_label.text = "Pontuação: %d" % new_score

func _on_lives_changed(new_lives: int) -> void:
	lives_label.text = "Vidas: %d" % new_lives

func _on_dash_cooldown_changed(remaining: float, total: float) -> void:
	dash_progress.max_value = total
	dash_progress.value = clampf(total - remaining, 0.0, total)
	var dash_ready := remaining <= 0.0
	var dash_color := Color(1.0, 0.8, 0.25) if dash_ready else Color(0.7, 0.7, 0.7)
	dash_label.modulate = dash_color
	dash_progress.modulate = dash_color

func _on_kill_meter_changed(current: int, maximum: int) -> void:
	charge_label.text = "CARGA %d/%d" % [current, maximum]
	charge_progress.max_value = maximum
	charge_progress.value = current
	var meter_color := Color(1.0, 0.8, 0.25) if current >= maximum else Color.WHITE
	charge_label.modulate = meter_color
	charge_progress.modulate = meter_color

func _try_heal() -> void:
	if ScoreManager.kill_meter < ScoreManager.HEAL_COST:
		return
	if not bool(player.call("heal_one_life")):
		return

	ScoreManager.spend_kill_charges(ScoreManager.HEAL_COST)

func _try_instant_reload() -> void:
	if ScoreManager.kill_meter < ScoreManager.INSTANT_RELOAD_COST:
		return
	if not bool(weapon.call("instant_reload")):
		return

	ScoreManager.spend_kill_charges(ScoreManager.INSTANT_RELOAD_COST)

func _on_player_died() -> void:
	AudioManager.stop_music()
	_show_end_screen("FIM DE JOGO")

func _on_player_damaged(_remaining_lives: int) -> void:
	lives_label.add_theme_color_override("font_color", Color(1.0, 0.25, 0.2))
	await get_tree().create_timer(0.35).timeout
	lives_label.remove_theme_color_override("font_color")

func _on_wave_started(wave_number: int, title: String) -> void:
	AudioManager.play_music("wave_%d" % wave_number)
	wave_status_label.text = "ONDA %d: %s" % [wave_number, title]
	wave_status_label.add_theme_color_override("font_color", Color.WHITE)
	wave_status_label.show()
	wave_status_time_left = 2.5

func _on_boss_warning() -> void:
	wave_status_label.text = "ALERTA! O XERIFE SE APROXIMA!"
	wave_status_label.add_theme_color_override("font_color", Color(1.0, 0.65, 0.2))
	wave_status_label.show()
	wave_status_time_left = 3.0

func _on_bounty_completed(points: int) -> void:
	wave_status_label.text = "ALVO ELIMINADO! +%d" % points
	wave_status_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
	wave_status_label.show()
	wave_status_time_left = 2.0

func _on_phrase_triggered(phrase: String, _milestone: int) -> void:
	phrase_label.text = "Bebê Cowboy: \"%s\"" % phrase
	speech_bubble.show()
	phrase_time_left = 5.0

func _on_boss_spawned(boss: Node2D) -> void:
	AudioManager.play_music("boss")
	boss_name_label.text = "Xerife Mutante"
	boss_health_bar.max_value = int(boss.get("maximum_health"))
	boss_health_bar.value = int(boss.get("health"))
	boss_phase_label.text = "Fase 1"
	boss_name_label.show()
	boss_health_bar.show()
	boss_phase_label.show()

	boss.connect("health_changed", _on_boss_health_changed)
	boss.connect("phase_changed", _on_boss_phase_changed)
	boss.connect("defeated", _on_boss_defeated)

func _on_boss_health_changed(current_health: int, maximum_health: int) -> void:
	boss_health_bar.max_value = maximum_health
	boss_health_bar.value = current_health

func _on_boss_phase_changed(current_phase: int) -> void:
	boss_phase_label.text = "Fase %d" % current_phase

func _on_boss_defeated() -> void:
	if end_screen_pending or end_screen_shown:
		return

	ScoreManager.add_kill_charge()
	end_screen_pending = true
	boss_name_label.hide()
	boss_health_bar.hide()
	boss_phase_label.hide()
	get_tree().paused = true
	await get_tree().create_timer(1.5, true).timeout
	AudioManager.play_music("victory")
	_show_end_screen("FASE 1 CONCLUÍDA!")

func _show_end_screen(title: String) -> void:
	if end_screen_shown:
		return

	end_screen_shown = true
	end_screen_pending = false
	var is_new_record := ScoreManager.save_best_score(ScoreManager.score)
	var end_screen := GAME_OVER_SCENE.instantiate() as CanvasLayer
	if end_screen == null:
		push_error("A cena de fim de jogo precisa ter um nó raiz CanvasLayer.")
		return

	var current_scene := get_tree().current_scene
	if current_scene == null:
		push_error("Não foi possível encontrar a cena atual para mostrar o fim de jogo.")
		return

	current_scene.add_child(end_screen)
	end_screen.call("setup", title, ScoreManager.score, ScoreManager.best_score, is_new_record)
