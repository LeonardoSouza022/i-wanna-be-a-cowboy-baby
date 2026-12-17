extends SceneTree

func _initialize() -> void:
	call_deferred("_run_probe")

func _run_probe() -> void:
	var player := load("res://player.tscn").instantiate() as CharacterBody2D
	var boss := load("res://boss.tscn").instantiate() as CharacterBody2D
	root.add_child(player)
	root.add_child(boss)
	await process_frame

	player.global_position = Vector2(-1.0, -57.0)
	boss.global_position = Vector2(350.0, 486.0)
	boss.set("target_x", 350.0)
	boss.set("base_y", 486.0)
	boss.set("entering", false)
	boss.set("charging", true)
	var original_player_x: float = player.global_position.x

	for frame_index in range(30):
		await physics_frame

	var player_was_pushed := not is_equal_approx(player.global_position.x, original_player_x)
	var player_was_damaged := int(player.get("lives")) < 3
	print(
		"Player x %.2f -> %.2f; lives %d; boss exceptions %s"
		% [
			original_player_x,
			player.global_position.x,
			int(player.get("lives")),
			str(boss.get_collision_exceptions())
		]
	)
	root.remove_child(player)
	root.remove_child(boss)
	player.queue_free()
	boss.queue_free()
	await process_frame

	if player_was_pushed:
		push_error("The charging boss moved the player horizontally.")
		quit(1)
	elif not player_was_damaged:
		push_error("The boss hitbox did not damage the player on contact.")
		quit(1)
	else:
		print("Boss charge probe passed: contact damages without pushing the player.")
		quit(0)
