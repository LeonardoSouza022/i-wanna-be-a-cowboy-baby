extends CanvasLayer

@onready var title_label: Label = $Panel/VBoxContainer/TitleLabel
@onready var score_label: Label = $Panel/VBoxContainer/ScoreLabel
@onready var best_score_label: Label = $Panel/VBoxContainer/BestScoreLabel
@onready var new_record_label: Label = $Panel/VBoxContainer/NewRecordLabel
@onready var restart_label: Label = $Panel/VBoxContainer/RestartLabel

func _ready() -> void:
	restart_label.text = "Pressione %s para reiniciar" % ControlsManager.get_binding_text("reiniciar")

func setup(title: String, score: int, best_score: int, is_new_record: bool) -> void:
	title_label.text = title
	score_label.text = "Pontuação: %d" % score
	best_score_label.text = "Melhor pontuação: %d" % best_score
	new_record_label.visible = is_new_record

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("reiniciar") or event.is_echo():
		return

	get_viewport().set_input_as_handled()
	AudioManager.play_ui_click()
	get_tree().paused = false
	get_tree().reload_current_scene()
