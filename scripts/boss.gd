extends "res://scripts/enemy.gd"
@export var special_damage: int = 35
@export var special_radius: float = 120.0
var enraged := false
var phase := 1
var windup := 0.0
var chain: Array[String] = []
var chain_total := 0
var chain_step := 0
var attack_name := ""
var last_pattern := -1
var aim := Vector2.RIGHT
var mark := Vector2.ZERO
var duration := 1.0
var stagger := 0.0
var pose_scale := Vector2.ONE
var pose_position := Vector2.ZERO
var active_hit := false
var kind: int
func _ready():
	super._ready()
	kind = clampi(GameManager.current_level - 1, 0, 2)
	pose_scale = anim.scale
	pose_position = anim.position
	state = "intro"
	state_left = 1.2
func _physics_process(delta):
	if dead:
		return
	if not is_instance_valid(target_player):
		target_player = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(target_player):
		return
	hit_left = maxf(0.0, hit_left - delta)
	state_left = maxf(0.0, state_left - delta)
	var next_phase: int = 3 if health <= max_health * 0.35 else 2 if health <= max_health * 0.7 else 1
	if next_phase > phase:
		phase = next_phase
		enraged = phase == 3
		chain.clear()
		enter_state("transition", 1.15)
	var dx: float = target_player.global_position.x - global_position.x
	var desired := 0.0
	match state:
		"intro", "transition", "stagger", "recover":
			if state_left <= 0.0:
				enter_state("approach", 1.4)
		"approach":
			var preferred: float = [95.0, 240.0, 150.0][kind]
			if absf(dx) > preferred + 35.0:
				desired = signf(dx) * speed * 1.7
			elif absf(dx) < preferred - 35.0:
				desired = -signf(dx) * speed
			if state_left <= 0.0 or absf(absf(dx) - preferred) < 35.0:
				build_chain(absf(dx))
				start_move()
		"windup":
			windup = state_left
			if state_left <= 0.0:
				execute_move()
		"active":
			if attack_name == "CHARGE" or attack_name == "ROCKET DASH":
				desired = aim.x * 440.0
				if not active_hit and absf(dx) < 65.0 and absf(target_player.global_position.y-global_position.y) < 65.0:
					active_hit = true
					target_player.take_damage(special_damage, global_position, true)
			if state_left <= 0.0:
				if chain.is_empty():
					enter_state("recover", 1.65 if phase == 3 else 2.0)
				else:
					enter_state("link", 0.28)
		"link":
			if state_left <= 0.0:
				start_move()
	velocity.x = move_toward(velocity.x, desired, 1800.0 * delta)
	if is_on_floor() and absf(velocity.x) > 1.0:
		var ahead := global_position + Vector2(signf(velocity.x)*45.0, 0)
		var ray := PhysicsRayQueryParameters2D.create(ahead, ahead + Vector2(0, 85), 4)
		if get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			velocity.x = 0.0
	velocity.y = minf(velocity.y + 1100.0 * delta, 850.0)
	move_and_slide()
	if position.y > 700:
		position = Vector2(get_tree().current_scene.safe_x(position.x), 470)
		velocity = Vector2.ZERO
	update_pose(delta)
	queue_redraw()
func enter_state(next: String, seconds: float):
	state = next
	state_left = seconds
	duration = seconds
	windup = seconds if next == "windup" else 0.0
func build_chain(distance: float):
	var patterns: Array
	match kind:
		0: patterns = [["SWING", "SWING", "QUAKE"], ["CHARGE", "QUAKE"], ["BOULDER", "CHARGE"]]
		1: patterns = [["PLASMA", "LASER", "PLASMA"], ["MISSILE", "ROCKET DASH"], ["LASER", "MISSILE"]]
		_: patterns = [["BLINK SLASH", "SHADOW", "BLINK SLASH"], ["VOID", "SHADOW"], ["SHADOW", "VOID", "BLINK SLASH"]]
	var index: int = randi_range(0, 2)
	if kind == 0 and distance > 200.0:
		index = 1 + randi_range(0, 1)
	if index == last_pattern:
		index = (index + 1) % 3
	last_pattern = index
	chain.assign(patterns[index])
	if phase == 1 and chain.size() > 2:
		chain.remove_at(1)
	if phase == 3:
		chain.append(["QUAKE", "MISSILE", "VOID"][kind])
	chain_total = chain.size()
	chain_step = 0
func start_move():
	attack_name = chain.pop_front()
	chain_step += 1
	aim = (target_player.global_position - global_position).normalized()
	if aim == Vector2.ZERO:
		aim = Vector2.RIGHT
	mark = target_player.global_position
	if attack_name == "BLINK SLASH":
		var x: float = get_tree().current_scene.safe_x(mark.x - signf(aim.x)*85.0)
		position = Vector2(x, 470)
		velocity = Vector2.ZERO
		aim = (mark - global_position).normalized()
	var seconds: float = 0.95 if attack_name in ["QUAKE", "LASER", "MISSILE", "VOID"] else 0.72
	enter_state("windup", seconds - 0.08 * (phase-1))
	Audio.play_sfx("boss_warning")
func execute_move():
	Audio.play_sfx("boss_attack")
	active_hit = false
	enter_state("active", 0.48 if attack_name in ["CHARGE", "ROCKET DASH"] else 0.30)
	anim.stop()
	anim.play("attack")
	var fx = preload("res://scripts/boss_burst.gd").new()
	fx.kind = kind
	fx.move_name = attack_name
	fx.aim = aim
	fx.position = get_tree().current_scene.to_local(mark if attack_name in ["MISSILE", "VOID"] else global_position)
	get_tree().current_scene.add_child(fx)
	match attack_name:
		"SWING", "BLINK SLASH":
			if absf(target_player.global_position.x-global_position.x) < 125.0 and absf(target_player.global_position.y-global_position.y) < 75.0 and (target_player.global_position.x-global_position.x)*aim.x >= 0.0:
				target_player.take_damage(special_damage, global_position, true)
		"QUAKE":
			for side in [-1.0, 1.0]:
				spawn_shot(Vector2(side,0), global_position + Vector2(side*35, 15))
		"LASER":
			var offset: Vector2 = target_player.global_position - global_position
			if offset.dot(aim) > 0 and offset.dot(aim) < 650 and absf(offset.cross(aim)) < 25:
				target_player.take_damage(special_damage, global_position, true)
		"MISSILE", "VOID":
			if absf(target_player.global_position.x-mark.x) < 65 and absf(target_player.global_position.y-mark.y) < 85:
				target_player.take_damage(special_damage, mark - Vector2(0,40), true)
		"BOULDER", "PLASMA", "SHADOW":
			var angles: Array = [0.0] if kind == 0 else [-0.18,0.0,0.18] if kind == 1 else [-0.36,-0.18,0.0,0.18,0.36]
			for angle in angles:
				spawn_shot(aim.rotated(angle), global_position + Vector2(aim.x*32,-12))
func spawn_shot(dir: Vector2, origin: Vector2):
	var shot = preload("res://scripts/boss_projectile.gd").new()
	shot.kind = kind
	shot.direction = dir
	shot.damage = special_damage
	shot.position = get_tree().current_scene.to_local(origin)
	get_tree().current_scene.add_child(shot)
func take_damage(amount: int, source: Vector2 = Vector2.INF):
	if state in ["intro", "transition"]:
		return
	var vulnerable: bool = state in ["recover", "stagger"]
	var actual: int = roundi(amount * 1.25) if vulnerable else amount
	super.take_damage(actual, source)
	if dead:
		return
	if not vulnerable:
		stagger += actual
		if stagger >= max_health * 0.22:
			stagger = 0.0
			chain.clear()
			enter_state("stagger", 1.7)
func update_pose(delta: float):
	var progress: float = 1.0 - state_left / maxf(duration, 0.01)
	var stretch := Vector2.ONE
	var tilt := 0.0
	var tint := Color.WHITE
	if state == "windup":
		anim.play("idle")
		stretch = Vector2(1.0 + progress*0.16, 1.0-progress*0.20)
		tilt = -aim.x * progress * 0.22
		tint = Color(1.5,1.2,0.75)
	elif state == "active":
		stretch = Vector2(1.18,0.9)
		tilt = aim.x * 0.18 * (1.0-progress)
	elif state in ["recover", "stagger"]:
		anim.play("idle")
		stretch = Vector2(1.1,0.85)
		tilt = 0.12
		tint = Color(0.7,1.0,1.0)
	elif state in ["intro", "transition"]:
		anim.play("idle")
		stretch = Vector2.ONE * (1.0 + sin(progress*PI)*0.22)
		tint = Color(1.5,0.8,1.5)
	else:
		anim.play("walk" if absf(velocity.x)>10 else "idle")
	anim.flip_h = aim.x < 0 if state in ["windup","active"] else target_player.global_position.x < global_position.x
	anim.scale = anim.scale.lerp(pose_scale*stretch, minf(delta*15,1.0))
	anim.rotation = lerpf(anim.rotation, tilt, minf(delta*15,1.0))
	anim.position = pose_position
	anim.modulate = Color(2.4,2.4,2.4) if hit_left > 0.08 else tint
func _draw():
	super._draw()
	var tint: Color = [Color.ORANGE, Color.CYAN, Color.VIOLET][kind]
	if state in ["windup", "active"]:
		var strong: bool = state == "active"
		var color := Color(tint, 0.95 if strong else 0.5)
		match attack_name:
			"MISSILE", "VOID":
				var p := to_local(mark)
				draw_rect(Rect2(p-Vector2(65,85),Vector2(130,170)),Color(tint,0.14))
				draw_line(p-Vector2(0,240),p,color,18 if strong else 3)
			"QUAKE":
				draw_line(Vector2(-220,body_radius),Vector2(220,body_radius),color,12 if strong else 3)
			"LASER":
				draw_line(Vector2.ZERO,aim*650,color,38 if strong else 3)
			"SWING", "BLINK SLASH":
				var angle: float = 0.0 if aim.x >= 0 else PI
				draw_arc(Vector2.ZERO,115,angle-0.8,angle+0.8,24,color,14 if strong else 3)
			_:
				draw_dashed_line(Vector2.ZERO,aim*260,color,4,12)
		draw_string(ThemeDB.fallback_font,Vector2(-65,-85),attack_name,HORIZONTAL_ALIGNMENT_LEFT,-1,15,tint)
	elif state in ["intro","transition","stagger","recover"]:
		draw_string(ThemeDB.fallback_font,Vector2(-65,-85),state.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,15,tint)
