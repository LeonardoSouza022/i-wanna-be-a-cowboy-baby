extends Control

signal closed

@onready var rows: VBoxContainer = $Panel/Content/ScrollContainer/Rows
@onready var status_label: Label = $Panel/Content/StatusLabel

var pending_action := ""
var binding_buttons: Dictionary = {}
var first_binding_button: Button

func _ready() -> void:
	for control in ControlsManager.get_controls():
		_add_control_row(control)
	ControlsManager.binding_changed.connect(_on_binding_changed)
	if first_binding_button != null:
		first_binding_button.grab_focus()

func _input(event: InputEvent) -> void:
	if pending_action.is_empty():
		return

	if event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return

		get_viewport().set_input_as_handled()
		if key_event.keycode == KEY_ESCAPE or key_event.physical_keycode == KEY_ESCAPE:
			_cancel_rebinding()
			return
		_try_assign_binding(event)
		return

	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if not mouse_event.pressed:
			return
		get_viewport().set_input_as_handled()
		if not ControlsManager.is_rebindable_event(mouse_event):
			status_label.text = "Use um botão do mouse, não a roda."
			return
		_try_assign_binding(event)

func _unhandled_input(event: InputEvent) -> void:
	if (
		not pending_action.is_empty()
		or not event.is_action_pressed("ui_cancel")
		or event.is_echo()
	):
		return

	get_viewport().set_input_as_handled()
	_close()

func _add_control_row(control: Dictionary) -> void:
	var action_name: String = control["action"]
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 36.0

	var label := Label.new()
	label.text = control["label"]
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)

	var button := Button.new()
	button.custom_minimum_size = Vector2(250.0, 34.0)
	button.text = ControlsManager.get_binding_text(action_name)
	button.pressed.connect(_on_binding_button_pressed.bind(action_name))
	row.add_child(button)
	rows.add_child(row)
	binding_buttons[action_name] = button

	if first_binding_button == null:
		first_binding_button = button

func _on_binding_button_pressed(action_name: String) -> void:
	pending_action = action_name
	binding_buttons[action_name].text = "Aguardando tecla..."
	status_label.text = "Pressione uma tecla ou clique em um botão do mouse. Esc cancela."

func _try_assign_binding(event: InputEvent) -> void:
	var conflicting_action := ControlsManager.find_conflicting_action(pending_action, event)
	if not conflicting_action.is_empty():
		status_label.text = "Já está em uso por: %s. Escolha outro." % (
			ControlsManager.get_action_label(conflicting_action)
		)
		return

	var action_name := pending_action
	if not ControlsManager.rebind_action(action_name, event):
		status_label.text = "Não foi possível salvar o controle."
		return

	pending_action = ""
	AudioManager.play_ui_click()
	status_label.text = "Controle salvo."
	_refresh_binding(action_name)

func _cancel_rebinding() -> void:
	var action_name := pending_action
	pending_action = ""
	_refresh_binding(action_name)
	status_label.text = "Alteração cancelada."

func _on_binding_changed(action_name: String) -> void:
	_refresh_binding(action_name)

func _refresh_binding(action_name: String) -> void:
	if binding_buttons.has(action_name):
		binding_buttons[action_name].text = ControlsManager.get_binding_text(action_name)

func _on_back_pressed() -> void:
	AudioManager.play_ui_click()
	_close()

func _close() -> void:
	if not pending_action.is_empty():
		_cancel_rebinding()
	closed.emit()
	queue_free()
