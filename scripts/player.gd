extends CharacterBody2D
signal health_changed(current, maximum)
@export var speed: float = 220.0
@export var max_health: int = 100
@export var attack_damage: int = 25
@export var attack_cooldown: float = 0.45
var health: int = 100
var soul: int = 0
const SOUL_MAX: int = 99
const SOUL_COST: int = 33
const FOCUS_TIME: float = 1.2
var focus_progress: float = 0.0
var focus_blocked: bool = false
func gain_soul(amount: int):
	soul = mini(SOUL_MAX, soul + amount)
func cancel_focus():
	focus_progress = 0.0
	focus_blocked = true
	queue_redraw()
var combo_step: int = 0
var combo_left: float = 0.0
var rage: float = 0.0
var rage_left: float = 0.0
var facing_direction := Vector2.RIGHT
var attack_left := 0.0
var dodge_left := 0.0
var dodge_cooldown := 0.0
var dead := false
var hurt_left := 0.0
var phasing := false
var hit_stun: float = 0.0
var hit_direction: float = 1.0
var shake_strength: float = 24.0
var coyote := 0.0
var air_jumps := 1
var jump_buffer := 0.0
var lightning_left := 0.0
var active_hammer: Node2D
const HAMMER = preload("res://scenes/weapons/Hammer.tscn")
@onready var attack_area: Area2D = $AttackArea
var anim: AnimatedSprite2D
var effects_visible := false
var shake_left: float = 0.0
var trail_left: float = 0.0
var landing_left: float = 0.0
func hammer_available() -> bool:
	return not is_instance_valid(active_hammer)
func _ready():
	anim = AnimatedSprite2D.new()
	anim.sprite_frames = preload("res://assets/player.tres")
	anim.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	anim.play("idle")
	add_child(anim)
	anim.z_index = 1
	var shadow = preload("res://scripts/contact_shadow.gd").new()
	shadow.setup()
	add_child(shadow)
	anim.scale = Vector2(0.3375, 0.3375)
	anim.position.y = -12
	add_to_group("player")
	health = max_health
func _physics_process(delta):
	if dead:
		return
	combo_left = maxf(0.0, combo_left - delta)
	rage_left = maxf(0.0, rage_left - delta)
	if combo_left == 0.0:
		combo_step = 0
	lightning_left = maxf(0, lightning_left - delta)
	attack_left = maxf(0, attack_left - delta)
	dodge_left = maxf(0, dodge_left - delta)
	dodge_cooldown = maxf(0, dodge_cooldown - delta)
	hurt_left = maxf(0, hurt_left - delta)
	if hurt_left > 0.0:
		phasing = true
	elif phasing:
		var clear := true
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if global_position.distance_to(enemy.global_position) < 24.0 + enemy.body_radius:
				clear = false
				break
		phasing = not clear
	set_collision_mask_value(2, not phasing)
	set_collision_layer_value(1, not phasing)
	hit_stun = maxf(0.0, hit_stun - delta)
	coyote = 0.12 if is_on_floor() else maxf(0, coyote - delta)
	if is_on_floor():
		air_jumps = 1
	jump_buffer = maxf(0, jump_buffer - delta)
	if hit_stun > 0.0:
		jump_buffer = 0.0
	if hit_stun == 0.0 and Input.is_action_just_pressed("jump"):
		jump_buffer = 0.12
	var axis = Input.get_axis("move_left", "move_right")
	if not Input.is_action_pressed("focus_heal"):
		focus_blocked = false
		focus_progress = 0.0
	var focusing: bool = Input.is_action_pressed("focus_heal") and not focus_blocked and soul >= SOUL_COST and health < max_health and is_on_floor() and hit_stun == 0.0 and dodge_left == 0.0
	if focusing and (axis != 0 or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("hammer_throw") or Input.is_action_just_pressed("lightning")):
		cancel_focus()
		focusing = false
	if focusing:
		axis = 0.0
		velocity.x = 0.0
		jump_buffer = 0.0
		focus_progress += delta
		queue_redraw()
		if focus_progress >= FOCUS_TIME:
			soul -= SOUL_COST
			heal(ceili(float(max_health) / 5.0))
			Audio.play_sfx("pickup")
			cancel_focus()
	elif focus_progress > 0.0:
		cancel_focus()
	if axis != 0 and dodge_left == 0 and hit_stun == 0.0:
		facing_direction = Vector2(signf(axis), 0)
	if jump_buffer > 0 and is_on_wall_only() and hit_stun == 0.0:
		velocity = Vector2(get_wall_normal().x * 340.0, -530.0)
		facing_direction = Vector2(get_wall_normal().x, 0)
		jump_buffer = 0.0
		air_jumps = 1
		Audio.play_sfx("jump")
	if jump_buffer > 0 and (coyote > 0 or air_jumps > 0):
		if coyote > 0:
			velocity.y = -560
		else:
			air_jumps -= 1
			velocity.y = -520
		coyote = 0
		jump_buffer = 0
		Audio.play_sfx("jump")
	velocity.y = minf(velocity.y + 1100 * delta, 850)
	if is_on_wall_only() and velocity.y > 100.0 and hit_stun == 0.0:
		velocity.y = 100.0
	if hit_stun == 0.0 and Input.is_action_just_pressed("dodge") and dodge_cooldown == 0:
		Audio.play_sfx("dash")
		dodge_left = 0.18
		dodge_cooldown = 0.95
	var target_speed: float = axis * speed * (1.15 if GameManager.boots else 1.0)
	if hit_stun > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 850.0 * delta)
	else:
		velocity.x = facing_direction.x * 650 if dodge_left > 0 else move_toward(velocity.x, target_speed, 2400 * delta)
	var was_grounded: bool = is_on_floor()
	var fall_speed: float = velocity.y
	move_and_slide()
	landing_left = maxf(0.0, landing_left - delta)
	if not was_grounded and is_on_floor() and fall_speed > 180.0:
		landing_left = 0.12
		spawn_motion_fx(false)
	trail_left -= delta
	if dodge_left > 0.0 and trail_left <= 0.0:
		trail_left = 0.045
		spawn_motion_fx(true)
	if hit_stun == 0.0 and Input.is_action_just_pressed("attack") and attack_left == 0 and hammer_available() and not Input.is_action_just_pressed("hammer_throw"):
		Audio.play_sfx("swing")
		combo_step = combo_step % 3 + 1
		combo_left = 1.1
		attack_left = attack_cooldown
		var damage: int = attack_damage + GameManager.bonus_damage + (15 if combo_step == 3 else 0)
		if rage_left > 0.0:
			damage = roundi(damage * 1.5)
		var pogo: bool = not is_on_floor() and Input.is_action_pressed("move_down")
		var landed: bool = false
		for body in get_tree().get_nodes_in_group("enemies"):
			var offset: Vector2 = body.global_position - global_position
			if (pogo and offset.y > 0.0 and offset.y <= 95.0 and absf(offset.x) <= 48.0) or (not pogo and absf(offset.y) <= 65.0 and absf(offset.x) <= (105.0 if combo_step == 3 else 65.0) and (combo_step == 3 or offset.x * facing_direction.x >= -8.0)):
				var before: int = body.health
				body.take_damage(damage, global_position)
				if body.health < before:
					gain_soul(15 if combo_step == 3 else 11)
					landed = true
		for platform in get_tree().get_nodes_in_group("breakable_platforms"):
			var offset: Vector2 = platform.global_position-global_position
			if absf(offset.x) <= platform.size.x/2 + 45 and ((pogo and offset.y > 0 and offset.y < 95) or (not pogo and absf(offset.y) < 55 and offset.x*facing_direction.x >= -platform.size.x/2)):
				platform.damage_platform(1)
		if landed:
			if pogo:
				velocity.y = -420.0
				air_jumps = 1
			gain_rage(12.0 if combo_step == 3 else 8.0)
			shake_left = 0.16 if combo_step == 3 else 0.08
			shake_strength = 36.0
	if hit_stun == 0.0 and Input.is_action_just_pressed("hammer_throw") and GameManager.hammer_throw_unlocked and hammer_available() and attack_left == 0:
		Audio.play_sfx("throw")
		var hammer = HAMMER.instantiate()
		hammer.player = self
		# Spawn above the floor, in front of the character.
		var launch_position = global_position + Vector2(facing_direction.x * 22.0, -22.0)
		# Throw in the last movement direction, independent of mouse position.
		hammer.direction = facing_direction
		hammer.position = get_tree().current_scene.to_local(launch_position)
		get_tree().current_scene.add_child(hammer)
		active_hammer = hammer
	if hit_stun == 0.0 and Input.is_action_just_pressed("lightning") and soul >= SOUL_COST and lightning_left == 0:
		soul -= SOUL_COST
		Audio.play_sfx("lightning")
		lightning_left = 5.0
		if GameManager.current_level == 1:
			var spark = preload("res://scripts/storm_spark.gd").new()
			spark.direction = facing_direction.x
			get_tree().current_scene.add_child(spark)
			spark.global_position = global_position + Vector2(facing_direction.x * 22.0, -12.0)
		else:
			var effect = preload("res://scripts/thunder_effect.gd").new()
			effect.targets.append(global_position)
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if global_position.distance_to(enemy.global_position) <= 180:
					effect.targets.append(enemy.global_position)
					enemy.take_damage(110 if rage_left > 0.0 else 75, global_position)
					gain_rage(8.0)
			get_tree().current_scene.add_child(effect)
			effect.global_position = Vector2.ZERO
			shake_left = 0.18
			shake_strength = 24.0
	if rage >= 100.0 and rage_left == 0.0:
		rage = 0.0
		rage_left = 10.0
		Audio.play_sfx("lightning")
		shake_left = 0.24
		shake_strength = 40.0
	shake_left = maxf(0.0, shake_left - delta)
	var camera: Camera2D = get_viewport().get_camera_2d()
	if is_instance_valid(camera):
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_left * shake_strength if shake_left > 0 else Vector2.ZERO
	var pose = "idle"
	if dodge_left > 0:
		pose = "dodge"
	elif attack_left > 0:
		pose = "attack"
	elif not is_on_floor():
		pose = "jump" if velocity.y < 0 else "fall"
	elif axis != 0:
		pose = "walk_right"
	anim.flip_h = facing_direction.x < 0
	if anim.animation != pose:
		anim.play(pose)
	var stretch := Vector2(0.3375, 0.3375)
	if not is_on_floor():
		stretch = Vector2(0.3225, 0.355)
	if landing_left > 0.0:
		stretch = Vector2(0.37, 0.295)
	if dodge_left > 0:
		stretch = Vector2(0.38, 0.295)
	anim.scale = anim.scale.lerp(stretch, 1.0 - exp(-18.0 * delta))
	anim.rotation = lerpf(anim.rotation, clampf(velocity.x / 650.0, -1.0, 1.0) * 0.09, 1.0 - exp(-15.0 * delta))
	if hit_stun > 0.10:
		anim.modulate = Color(2.5, 1.4, 1.4)
	else:
		anim.modulate = Color(1.0, 1.0, 1.0, 0.0 if hurt_left > 0.0 and int(hurt_left * 18.0) % 2 == 0 else 1.0)
	var show_effects = attack_left > attack_cooldown - 0.15
	if show_effects or show_effects != effects_visible:
		effects_visible = show_effects
		queue_redraw()
func spawn_motion_fx(ghost: bool):
	var fx = preload("res://scripts/motion_fx.gd").new()
	fx.ghost = ghost
	if ghost:
		fx.texture = anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
		fx.flip = anim.flip_h
		fx.sprite_scale = anim.scale
	get_tree().current_scene.add_child(fx)
	fx.global_position = anim.global_position if ghost else global_position + Vector2(0, 14)
func recover_from_pit(point: Vector2):
	hurt_left = 0
	dodge_left = 0
	take_damage(25)
	if not dead:
		position = point
		velocity = Vector2.ZERO
		hit_stun = 0.0
		air_jumps = 1
		hurt_left = 2.0
func take_damage(amount: int, source: Vector2 = Vector2.INF, heavy: bool = false):
	if dead or (amount < 999 and (dodge_left > 0 or hurt_left > 0)):
		return
	cancel_focus()
	Audio.play_sfx("player_hit_heavy" if heavy else "player_hit")
	hurt_left = 2.0
	phasing = true
	if source != Vector2.INF:
		hit_direction = signf(global_position.x - source.x)
		if is_zero_approx(hit_direction):
			hit_direction = -facing_direction.x
		hit_stun = 0.28 if heavy else 0.20
		velocity = Vector2(hit_direction * (470.0 if heavy else 340.0), -245.0 if heavy else -175.0)
		attack_left = 0.0
		jump_buffer = 0.0
		coyote = 0.0
	shake_left = 0.24 if heavy else 0.16
	shake_strength = 42.0 if heavy else 30.0
	health = maxi(0, health - (roundi(amount * 0.8) if GameManager.shield else amount))
	var impact = preload("res://scripts/impact_fx.gd").new()
	impact.amount = amount
	impact.direction = hit_direction
	impact.tint = Color("ff785c")
	get_tree().current_scene.add_child(impact)
	impact.global_position = global_position + Vector2(0, -12)
	health_changed.emit(health, max_health)
	if health == 0:
		dead = true
		var level = get_tree().current_scene
		if level.has_method("retry_boss"):
			level.call_deferred("retry_boss")
		else:
			get_tree().call_deferred("reload_current_scene")
func gain_rage(amount: float):
	if rage_left <= 0.0:
		rage = minf(100.0, rage + amount)
func heal(amount: int):
	health = mini(max_health, health + amount)
	health_changed.emit(health, max_health)
func _draw():
	if focus_progress > 0.0:
		draw_arc(Vector2(0, -12), 32, -PI/2, -PI/2 + TAU * focus_progress / FOCUS_TIME, 40, Color("9deaff"), 3, true)
	if attack_left > attack_cooldown - 0.15:
		if combo_step == 3:
			draw_arc(Vector2.ZERO, 76, 0, TAU, 48, Color(1.0, 0.65, 0.25, clampf((attack_left - attack_cooldown + 0.15) / 0.15, 0.0, 1.0)), 5, true)
		draw_arc(Vector2.ZERO, 48, -1.2 if facing_direction.x > 0 else 1.94, 1.2 if facing_direction.x > 0 else 4.34, 24, Color("ffda85"), 7, true)
