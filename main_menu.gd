extends CanvasLayer

const CONTROLS_MENU_SCENE = preload("res://controls_menu.tscn")

@onready var play_button: Button = $MenuButtons/PlayButton
@onready var menu_panel: Control = $MenuButtons
@onready var credits_panel: PanelContainer = $CreditsPanel
@onready var controls_button: Button = $MenuButtons/ControlsButton
@onready var credits_button: Button = $MenuButtons/CreditsButton
@onready var credits_back_button: Button = $CreditsPanel/Content/BackButton

var controls_menu: Control

func _ready() -> void:
	AudioManager.play_music("menu")
	credits_panel.hide()
	play_button.grab_focus()

func _on_credits_pressed() -> void:
	AudioManager.play_ui_click()
	menu_panel.hide()
	credits_panel.show()
	credits_back_button.grab_focus()

func _on_credits_back_pressed() -> void:
	AudioManager.play_ui_click()
	credits_panel.hide()
	menu_panel.show()
	credits_button.grab_focus()

func _on_controls_pressed() -> void:
	AudioManager.play_ui_click()
	menu_panel.hide()
	controls_menu = CONTROLS_MENU_SCENE.instantiate() as Control
	if controls_menu == null:
		push_error("A cena de controles precisa ter um nó raiz Control.")
		menu_panel.show()
		return

	controls_menu.connect("closed", _on_controls_closed)
	add_child(controls_menu)

func _on_controls_closed() -> void:
	controls_menu = null
	menu_panel.show()
	controls_button.grab_focus()

func _on_play_pressed() -> void:
	AudioManager.play_ui_click()
	var error := get_tree().change_scene_to_file("res://main.tscn")
	if error != OK:
		push_error("Não foi possível iniciar o jogo: %s" % error_string(error))

func _on_quit_pressed() -> void:
	AudioManager.play_ui_click()
	get_tree().quit()
