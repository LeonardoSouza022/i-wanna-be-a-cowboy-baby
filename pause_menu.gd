extends CanvasLayer

const CONTROLS_MENU_SCENE = preload("res://controls_menu.tscn")

@onready var continue_button: Button = $Panel/Content/ContinueButton
@onready var controls_button: Button = $Panel/Content/ControlsButton
@onready var panel: PanelContainer = $Panel
@onready var pause_hint: Label = $Panel/Content/Hint

var controls_menu: Control

func _ready() -> void:
	_update_pause_hint()
	continue_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if controls_menu != null:
		return
	if not event.is_action_pressed("ui_cancel") or event.is_echo():
		return

	get_viewport().set_input_as_handled()
	_resume_game()

func _on_continue_pressed() -> void:
	_resume_game()

func _on_controls_pressed() -> void:
	AudioManager.play_ui_click()
	panel.hide()
	controls_menu = CONTROLS_MENU_SCENE.instantiate() as Control
	if controls_menu == null:
		push_error("A cena de controles precisa ter um nó raiz Control.")
		panel.show()
		return

	controls_menu.connect("closed", _on_controls_closed)
	add_child(controls_menu)

func _on_controls_closed() -> void:
	controls_menu = null
	panel.show()
	_update_pause_hint()
	controls_button.grab_focus()

func _on_main_menu_pressed() -> void:
	AudioManager.play_ui_click()
	get_tree().paused = false
	var error := get_tree().change_scene_to_file("res://main_menu.tscn")
	if error != OK:
		push_error("Não foi possível voltar ao menu principal: %s" % error_string(error))

func _on_quit_pressed() -> void:
	AudioManager.play_ui_click()
	get_tree().paused = false
	get_tree().quit()

func _resume_game() -> void:
	AudioManager.play_ui_click()
	get_tree().paused = false
	queue_free()

func _update_pause_hint() -> void:
	pause_hint.text = "%s para continuar" % ControlsManager.get_binding_text("ui_cancel")
