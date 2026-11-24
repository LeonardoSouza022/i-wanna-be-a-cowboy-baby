extends Area2D

@export var velocidade: float = 500.0

var is_enemy_bullet := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	global_position += Vector2.RIGHT.rotated(global_rotation) * velocidade * delta

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("bullet_reflectors") and not is_enemy_bullet:
		_reflect_toward_player()
		return

	if is_enemy_bullet:
		if body.is_in_group("player"):
			body.call("die")
			queue_free()
		return

	if body.is_in_group("indestructible_enemies"):
		queue_free()
		return

	if body.is_in_group("enemies"):
		body.queue_free()
		ScoreManager.add_enemy_score()
		queue_free()

func _reflect_toward_player() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		queue_free()
		return

	var target_position: Vector2 = player.global_position
	var player_collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if player_collision != null:
		target_position = player_collision.global_position

	is_enemy_bullet = true
	global_rotation = (target_position - global_position).angle()
	global_position += Vector2.RIGHT.rotated(global_rotation) * 8.0
