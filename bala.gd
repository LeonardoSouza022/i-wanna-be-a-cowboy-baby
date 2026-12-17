extends Area2D

@export var velocidade: float = 500.0

var is_enemy_bullet := false

@onready var screen_notifier: VisibleOnScreenNotifier2D = $VisibleOnScreenNotifier2D

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	screen_notifier.screen_exited.connect(queue_free)

func _process(delta: float) -> void:
	global_position += Vector2.RIGHT.rotated(global_rotation) * velocidade * delta

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("bullet_reflectors") and not is_enemy_bullet:
		if _reflect_toward_player():
			AudioManager.play_ricochet()
			if body.has_method("stun_shield"):
				body.call("stun_shield")
		return

	if is_enemy_bullet:
		if body.is_in_group("player"):
			body.call("die")
			queue_free()
		return

	if body.is_in_group("boss"):
		body.call("take_damage")
		queue_free()
		return

	if body.is_in_group("indestructible_enemies"):
		queue_free()
		return

	if body.is_in_group("enemies"):
		if body.is_in_group("bounty_targets"):
			body.remove_from_group("bounty_targets")
			ScoreManager.add_bounty_score()
		body.queue_free()
		ScoreManager.add_enemy_score()
		queue_free()

func _reflect_toward_player() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		queue_free()
		return false

	var target_position: Vector2 = player.global_position
	var player_collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if player_collision != null:
		target_position = player_collision.global_position

	is_enemy_bullet = true
	global_rotation = (target_position - global_position).angle()
	global_position += Vector2.RIGHT.rotated(global_rotation) * 8.0
	return true
