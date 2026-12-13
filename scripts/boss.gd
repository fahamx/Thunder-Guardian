extends "res://scripts/enemy.gd"
@export var special_damage: int = 35
@export var special_radius: float = 120.0
var enraged := false
var special_timer := 3.0
var windup := 0.0
var aim := Vector2.RIGHT
var attack_index := 0
var attack_name := ""
var recoil := 0.0
var chain: Array[String] = []
var last_move := ""
var phase := 1
func _physics_process(delta):
	if dead:
		return
	if health <= max_health / 2.0 and not enraged:
		enraged = true
		speed *= 1.2
		damage += 5
	if not is_instance_valid(target_player):
		target_player = get_tree().get_first_node_in_group("player")
	var target = target_player
	if not is_instance_valid(target):
		return
	phase = 3 if health <= max_health * 0.35 else 2 if health <= max_health * 0.70 else 1
	recoil = maxf(0, recoil - delta)
	if windup > 0:
		hit_left = maxf(0.0, hit_left - delta)
		windup -= delta
		velocity.x = 0
		velocity.y = minf(velocity.y + 1100 * delta, 850)
		move_and_slide()
		if position.y > 700:
			position = Vector2(get_tree().current_scene.safe_x(position.x), 470)
			velocity = Vector2.ZERO
		anim.flip_h = aim.x < 0
		anim.modulate = Color(2.4, 2.4, 2.4) if hit_left > 0.08 else Color(1.5, 1.2, 0.8)
		if windup <= 0:
			fire_special()
		queue_redraw()
		return
	super._physics_process(delta)
	queue_redraw()
	anim.modulate = Color(2.4, 2.4, 2.4) if hit_left > 0.08 else (Color(1.15, 0.8, 0.8) if enraged else Color.WHITE)
	if recoil > 0:
		anim.play("attack")
		anim.position.x = -aim.x * recoil * 18
	else:
		anim.position.x = 0
	if absf(target.global_position.x - global_position.x) > 700:
		return
	special_timer -= delta
	if special_timer <= 0:
		if chain.is_empty():
			build_chain()
		start_move()
func build_chain():
	var kind: int = GameManager.current_level - 1
	var patterns: Array = [["BOULDER", "SLAM"], ["SLAM", "BOULDER"], ["BOULDER", "BOULDER"]] if kind == 0 else [["PLASMA", "BURST"], ["BURST", "PLASMA"], ["PLASMA", "SLAM"]] if kind == 1 else [["SHADOW", "SLAM"], ["BURST", "SHADOW"], ["SHADOW", "BURST"]]
	chain.assign(patterns.pick_random())
	if phase >= 2:
		chain.append("SLAM" if kind == 0 else "BURST")
	if phase == 3:
		chain.append("BOULDER" if kind == 0 else "PLASMA" if kind == 1 else "SHADOW")
func start_move():
	attack_name = chain.pop_front()
	aim = (target_player.global_position - global_position).normalized()
	if aim == Vector2.ZERO:
		aim = Vector2.RIGHT
	windup = 0.85 if attack_name == "SLAM" else 0.65 if phase == 1 else 0.48
	state = "recover"
	state_left = 0.5
	anim.stop()
	anim.play("attack")
	Audio.play_sfx("boss_warning")
func fire_special():
	Audio.play_sfx("boss_attack")
	anim.stop()
	anim.play("attack")
	recoil = 0.3
	var kind: int = GameManager.current_level - 1
	if attack_name == "SLAM":
		if is_instance_valid(target_player) and absf(target_player.global_position.x - global_position.x) <= special_radius and absf(target_player.global_position.y - global_position.y) < 55.0:
			target_player.take_damage(special_damage, global_position, true)
		for side in [-1.0, 1.0]:
			spawn_shot(Vector2(side, 0), kind)
	else:
		var angles: Array = [0.0] if attack_name == "BOULDER" else [-0.2, 0.0, 0.2] if attack_name == "PLASMA" else [-0.38,-0.19,0.0,0.19,0.38]
		for angle in angles:
			spawn_shot(aim.rotated(angle), kind)
	last_move = attack_name
	attack_index += 1
	special_timer = 0.38 if not chain.is_empty() else 2.5 if phase == 3 else 3.2
	state = "recover"
	state_left = special_timer
func spawn_shot(dir: Vector2, kind: int):
	var shot = preload("res://scripts/boss_projectile.gd").new()
	shot.kind = kind
	shot.direction = dir
	shot.damage = special_damage
	shot.position = get_tree().current_scene.to_local(global_position + Vector2(dir.x * 32, -12))
	get_tree().current_scene.add_child(shot)
func _draw():
	super._draw()
	if windup > 0:
		var tint = [Color.ORANGE, Color.CYAN, Color.VIOLET][GameManager.current_level - 1]
		if attack_name == "SLAM":
			draw_line(Vector2(-special_radius,body_radius), Vector2(special_radius,body_radius), tint, 4)
		else:
			draw_dashed_line(Vector2(0,-12), aim * 220 + Vector2(0,-12), tint, 2, 10)
		draw_string(ThemeDB.fallback_font, Vector2(-65,-65), attack_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, tint)
