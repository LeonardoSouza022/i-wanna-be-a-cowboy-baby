extends Node

signal binding_changed(action_name: String)

const SETTINGS_PATH := "user://controls.cfg"
const CONTROL_ACTIONS := [
	{"action": "move_left", "label": "Mover à esquerda"},
	{"action": "move_right", "label": "Mover à direita"},
	{"action": "jump", "label": "Pular"},
	{"action": "atirar", "label": "Atirar"},
	{"action": "dash", "label": "Dash"},
	{"action": "curar", "label": "Curar"},
	{"action": "recarga_instantanea", "label": "Recarga rápida"},
	{"action": "ui_cancel", "label": "Pausar / voltar"},
	{"action": "reiniciar", "label": "Reiniciar na tela final"}
]

func _ready() -> void:
	_load_saved_bindings()

func get_controls() -> Array:
	return CONTROL_ACTIONS.duplicate(true)

func get_action_label(action_name: String) -> String:
	for control in CONTROL_ACTIONS:
		if control["action"] == action_name:
			return control["label"]
	return action_name

func get_binding_text(action_name: String) -> String:
	if not InputMap.has_action(action_name):
		return "Indisponível"

	var labels := PackedStringArray()
	for event in InputMap.action_get_events(action_name):
		if event is InputEventKey:
			var key_event := event as InputEventKey
			var key_code := key_event.physical_keycode
			if key_code == 0:
				key_code = key_event.keycode
			if key_code != 0:
				labels.append(OS.get_keycode_string(key_code))
		elif event is InputEventMouseButton:
			var mouse_label := _get_mouse_button_label(
				(event as InputEventMouseButton).button_index
			)
			if not mouse_label.is_empty():
				labels.append(mouse_label)

	if labels.is_empty():
		return "Sem vínculo"
	return " / ".join(labels)

func is_rebindable_event(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		return key_event.keycode != 0 or key_event.physical_keycode != 0
	if event is InputEventMouseButton:
		return _is_supported_mouse_button((event as InputEventMouseButton).button_index)
	return false

func find_conflicting_action(action_name: String, event: InputEvent) -> String:
	if not is_rebindable_event(event):
		return ""

	for control in CONTROL_ACTIONS:
		var other_action: String = control["action"]
		if other_action == action_name or not InputMap.has_action(other_action):
			continue

		for existing_event in InputMap.action_get_events(other_action):
			if _events_match(event, existing_event):
				return other_action

	return ""

func rebind_action(action_name: String, event: InputEvent) -> bool:
	if not InputMap.has_action(action_name) or not _is_bindable_action(action_name):
		push_error("Ação de controle desconhecida: %s" % action_name)
		return false
	if not is_rebindable_event(event):
		return false
	if not find_conflicting_action(action_name, event).is_empty():
		return false

	var binding_event := _make_binding_event(event)
	if binding_event == null:
		return false

	var previous_events := InputMap.action_get_events(action_name)
	InputMap.action_erase_events(action_name)
	InputMap.action_add_event(action_name, binding_event)

	var save_error := _save_bindings()
	if save_error != OK:
		InputMap.action_erase_events(action_name)
		for previous_event in previous_events:
			InputMap.action_add_event(action_name, previous_event)
		push_error("Não foi possível salvar os controles: %s" % error_string(save_error))
		return false

	binding_changed.emit(action_name)
	return true

func _load_saved_bindings() -> void:
	var config := ConfigFile.new()
	var load_error := config.load(SETTINGS_PATH)
	if load_error == ERR_FILE_NOT_FOUND:
		return
	if load_error != OK:
		push_error("Não foi possível carregar os controles salvos: %s" % error_string(load_error))
		return

	var bindings: Dictionary = {}
	for control in CONTROL_ACTIONS:
		var action_name: String = control["action"]
		if not config.has_section_key("bindings", action_name):
			bindings[action_name] = InputMap.action_get_events(action_name)
			continue

		var saved_events: Variant = config.get_value("bindings", action_name)
		if typeof(saved_events) != TYPE_ARRAY:
			push_warning("Vínculo salvo inválido para %s; usando o padrão." % action_name)
			bindings[action_name] = InputMap.action_get_events(action_name)
			continue

		var parsed_events: Array[InputEvent] = []
		for saved_event in saved_events:
			if typeof(saved_event) != TYPE_DICTIONARY:
				continue
			var parsed_event := _event_from_data(saved_event)
			if parsed_event != null:
				parsed_events.append(parsed_event)

		if parsed_events.is_empty():
			push_warning("Vínculo salvo inválido para %s; usando o padrão." % action_name)
			bindings[action_name] = InputMap.action_get_events(action_name)
		else:
			bindings[action_name] = parsed_events

	if _has_binding_conflicts(bindings):
		push_warning("Os controles salvos têm teclas duplicadas; usando os padrões.")
		return

	for control in CONTROL_ACTIONS:
		var action_name: String = control["action"]
		InputMap.action_erase_events(action_name)
		for event in bindings[action_name]:
			InputMap.action_add_event(action_name, event)

func _save_bindings() -> Error:
	var config := ConfigFile.new()
	var load_error := config.load(SETTINGS_PATH)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		return load_error

	for control in CONTROL_ACTIONS:
		var action_name: String = control["action"]
		var serialized_events: Array[Dictionary] = []
		for event in InputMap.action_get_events(action_name):
			if is_rebindable_event(event):
				serialized_events.append(_event_to_data(event))
		config.set_value("bindings", action_name, serialized_events)

	return config.save(SETTINGS_PATH)

func _has_binding_conflicts(bindings: Dictionary) -> bool:
	for first_index in range(CONTROL_ACTIONS.size()):
		var first_action: String = CONTROL_ACTIONS[first_index]["action"]
		for second_index in range(first_index + 1, CONTROL_ACTIONS.size()):
			var second_action: String = CONTROL_ACTIONS[second_index]["action"]
			for first_event in bindings[first_action]:
				for second_event in bindings[second_action]:
					if _events_match(first_event, second_event):
						return true
	return false

func _is_bindable_action(action_name: String) -> bool:
	for control in CONTROL_ACTIONS:
		if control["action"] == action_name:
			return true
	return false

func _events_match(first: InputEvent, second: InputEvent) -> bool:
	if first is InputEventKey and second is InputEventKey:
		var first_key := first as InputEventKey
		var second_key := second as InputEventKey
		if (
			first_key.physical_keycode != 0
			and first_key.physical_keycode == second_key.physical_keycode
		):
			return true
		return first_key.keycode != 0 and first_key.keycode == second_key.keycode

	if first is InputEventMouseButton and second is InputEventMouseButton:
		var first_button := first as InputEventMouseButton
		var second_button := second as InputEventMouseButton
		return first_button.button_index == second_button.button_index

	return false

func _make_binding_event(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var source := event as InputEventKey
		var binding := InputEventKey.new()
		binding.keycode = source.keycode
		binding.physical_keycode = source.physical_keycode
		return binding

	if event is InputEventMouseButton:
		var source := event as InputEventMouseButton
		var binding := InputEventMouseButton.new()
		binding.button_index = source.button_index
		return binding

	return null

func _event_to_data(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		return {
			"type": "key",
			"keycode": key_event.keycode,
			"physical_keycode": key_event.physical_keycode
		}

	if event is InputEventMouseButton:
		return {
			"type": "mouse",
			"button_index": (event as InputEventMouseButton).button_index
		}

	return {}

func _event_from_data(data: Dictionary) -> InputEvent:
	match str(data.get("type", "")):
		"key":
			var key_event := InputEventKey.new()
			key_event.keycode = int(data.get("keycode", 0))
			key_event.physical_keycode = int(data.get("physical_keycode", 0))
			if key_event.keycode == 0 and key_event.physical_keycode == 0:
				return null
			return key_event
		"mouse":
			var button_index := int(data.get("button_index", 0))
			if not _is_supported_mouse_button(button_index):
				return null
			var mouse_event := InputEventMouseButton.new()
			mouse_event.button_index = button_index
			return mouse_event
	return null

func _is_supported_mouse_button(button_index: int) -> bool:
	return button_index in [
		MOUSE_BUTTON_LEFT,
		MOUSE_BUTTON_RIGHT,
		MOUSE_BUTTON_MIDDLE,
		MOUSE_BUTTON_XBUTTON1,
		MOUSE_BUTTON_XBUTTON2
	]

func _get_mouse_button_label(button_index: int) -> String:
	match button_index:
		MOUSE_BUTTON_LEFT:
			return "Mouse esquerdo"
		MOUSE_BUTTON_RIGHT:
			return "Mouse direito"
		MOUSE_BUTTON_MIDDLE:
			return "Mouse do meio"
		MOUSE_BUTTON_XBUTTON1:
			return "Mouse X1"
		MOUSE_BUTTON_XBUTTON2:
			return "Mouse X2"
	return ""
