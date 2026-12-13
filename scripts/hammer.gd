extends Area2D
var player: Node2D
var direction := Vector2.RIGHT
var origin: Vector2
var returning := false
var hits := {}
var trail: Line2D
var trail_points: PackedVector2Array = PackedVector2Array()
func _ready():
	var sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/hammer.png")
	sprite.scale = Vector2(0.6, 0.6)
	add_child(sprite)
	trail = Line2D.new()
	trail.top_level = true
	trail.width = 5.0
	trail.default_color = Color(0.35, 0.8, 1.0, 0.65)
	trail.z_index = -1
	add_child(trail)
	trail.global_transform = Transform2D.IDENTITY
	origin = global_position
	body_entered.connect(hit)
func _physics_process(delta):
	if not is_instance_valid(player):
		queue_free()
		return
	trail_points.append(global_position)
	if trail_points.size() > 12:
		trail_points.remove_at(0)
	trail.points = trail_points
	rotation += delta * 15
	if returning:
		global_position = global_position.move_toward(player.global_position + Vector2(0, -22), (850 if player.rage_left > 0.0 else 650) * delta)
		if global_position.distance_to(player.global_position + Vector2(0, -22)) < 15:
			Audio.play_sfx("pickup")
			player.spawn_motion_fx(true)
			queue_free()
	else:
		global_position += direction * 650 * delta
		if global_position.distance_to(origin) >= 350:
			returning = true
			hits.clear()
func hit(body):
	if body.is_in_group("enemies"):
		if not hits.has(body.get_instance_id()):
			hits[body.get_instance_id()] = true
			var before: int = body.health
			body.take_damage(40 + GameManager.bonus_damage + (20 if player.rage_left > 0.0 else 0), global_position)
			if body.health < before and is_instance_valid(player):
				player.gain_soul(8)
				player.gain_rage(8.0)
	elif not returning:
		returning = true
		hits.clear()
