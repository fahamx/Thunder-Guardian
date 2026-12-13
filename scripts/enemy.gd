extends CharacterBody2D
signal defeated
@export var speed: float = 90.0
@export var max_health: int = 50
@export var damage: int = 10
@export var attack_range: float = 35.0
@export var attack_interval: float = 1.0
@export var body_radius: float = 14.0
@export var body_color: Color = Color.INDIAN_RED
@export_enum("Grunt", "Runner", "Brute", "Shooter") var variant: int = 0
var health: int
var dead := false
var attack_left := 0.0
var anim: AnimatedSprite2D
var target_player: Node2D
var hit_left: float = 0.0
var knockback: float = 0.0
var base_tint: Color = Color.WHITE
func _ready():
	anim = AnimatedSprite2D.new()
	var key = ["raider", "robot", "shadow"][clampi(GameManager.current_level - 1, 0, 2)]
	if body_radius > 20:
		key = ["iron", "mecha", "dark"][clampi(GameManager.current_level - 1, 0, 2)]
	anim.sprite_frames = load("res://assets/" + key + ".tres")
	anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anim.play("idle")
	add_child(anim)
	anim.scale = Vector2(1.35, 1.35)
	anim.position.y = -body_radius * 0.6
	add_to_group("enemies")
	if body_radius <= 20:
		match variant:
			1:
				speed *= 1.8
				max_health = maxi(20, roundi(max_health * 0.70))
				anim.modulate = Color("a9f6ff")
			2:
				speed *= 0.65
				max_health = roundi(max_health * 1.65)
				damage += 7
				anim.scale *= 1.25
				anim.modulate = Color("ffba91")
			3:
				attack_range = 220
				attack_interval = [1.8, 1.5, 1.2][clampi(GameManager.current_level - 1, 0, 2)]
				anim.modulate = Color("d5b4ff")
	health = max_health
	base_tint = anim.modulate
	anim.z_index = 1
	var shadow = preload("res://scripts/contact_shadow.gd").new()
	shadow.radius = body_radius
	shadow.setup()
	add_child(shadow)
func _physics_process(delta):
	if dead:
		return
	if react_to_hit(delta):
		return
	attack_left = maxf(0, attack_left - delta)
	if not is_instance_valid(target_player):
		target_player = get_tree().get_first_node_in_group("player")
	var player = target_player
	if not is_instance_valid(player):
		return
	var dx = player.global_position.x - global_position.x
	velocity.y = minf(velocity.y + 1100 * delta, 850)
	velocity.x = 0
	if absf(dx) < 650:
		if absf(dx) > attack_range - 5:
			velocity.x = signf(dx) * speed
		elif absf(player.global_position.y - global_position.y) < 55 and attack_left == 0:
			if variant == 3 and body_radius <= 20:
				var shot = preload("res://scripts/enemy_shot.gd").new()
				shot.position = get_tree().current_scene.to_local(global_position + Vector2(signf(dx) * 20, -8))
				shot.direction = Vector2(signf(dx), 0)
				shot.damage = damage
				get_tree().current_scene.add_child(shot)
				Audio.play_sfx("shoot")
			else:
				if body_radius > 20:
					Audio.play_sfx("boss_attack")
				else:
					Audio.play_sfx("enemy_attack")
				player.take_damage(damage, global_position, body_radius > 20 or variant == 2)
			attack_left = attack_interval
	if is_on_floor() and velocity.x != 0:
		var ahead = global_position + Vector2(signf(velocity.x) * 24, 0)
		var query = PhysicsRayQueryParameters2D.create(ahead, ahead + Vector2(0, 65), 4)
		if get_world_2d().direct_space_state.intersect_ray(query).is_empty():
			velocity.y = -560
	move_and_slide()
	if position.y > 700:
		position = Vector2(get_tree().current_scene.safe_x(position.x), 470)
		velocity = Vector2.ZERO
	anim.play("attack" if attack_left > attack_interval - 0.3 else "walk" if absf(velocity.x) > 0 else "idle")
	if dx != 0:
		anim.flip_h = dx < 0
func react_to_hit(delta: float) -> bool:
	if hit_left <= 0.0:
		return false
	hit_left = maxf(0.0, hit_left - delta)
	anim.modulate = Color(2.4, 2.4, 2.4) if hit_left > 0.08 else base_tint
	if body_radius <= 20:
		velocity.x = knockback
		knockback = move_toward(knockback, 0.0, 1800.0 * delta)
		velocity.y = minf(velocity.y + 1100.0 * delta, 850.0)
		move_and_slide()
		if position.y > 700:
			position = Vector2(get_tree().current_scene.safe_x(position.x), 470)
			velocity = Vector2.ZERO
		return true
	return false
func take_damage(amount: int, source: Vector2 = Vector2.INF):
	if dead:
		return
	Audio.play_sfx("hit")
	health = maxi(0, health - amount)
	hit_left = 0.18
	var away: float = 1.0 if anim.flip_h else -1.0
	if source != Vector2.INF and source.x != global_position.x:
		away = signf(global_position.x - source.x)
	knockback = away * (170.0 if variant == 2 else 310.0)
	anim.modulate = Color(2.4, 2.4, 2.4)
	if body_radius <= 20:
		velocity.y = -95.0
		attack_left = maxf(attack_left, 0.25)
	var sparks = CPUParticles2D.new()
	sparks.emitting = false
	sparks.one_shot = true
	sparks.amount = 9
	sparks.lifetime = 0.24
	sparks.explosiveness = 1.0
	sparks.direction = Vector2(away, -0.35)
	sparks.spread = 65.0
	sparks.gravity = Vector2(0, 350)
	sparks.initial_velocity_min = 90.0
	sparks.initial_velocity_max = 210.0
	sparks.color = Color(0.85, 0.95, 1.0)
	sparks.position = get_tree().current_scene.to_local(global_position + Vector2(0, -10))
	sparks.z_index = 3
	get_tree().current_scene.add_child(sparks)
	sparks.finished.connect(sparks.queue_free)
	sparks.emitting = true
	queue_redraw()
	if health == 0:
		Audio.play_sfx("defeat")
		dead = true
		defeated.emit()
		queue_free()
func _draw():
	if body_radius <= 20:
		draw_string(ThemeDB.fallback_font, Vector2(-23, -body_radius - 18), ["Grunt", "Runner", "Brute", "Shooter"][variant], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	draw_rect(Rect2(-20, -body_radius - 12, 40, 5), Color.DARK_RED)
	draw_rect(Rect2(-20, -body_radius - 12, 40.0 * health / max_health, 5), Color.LIME_GREEN)
