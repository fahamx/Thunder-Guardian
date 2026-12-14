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
var taunt_text := ""
var taunt_left := 0.0
var kind: int
var drawn_pose: Sprite2D
var pose_textures: Array[Texture2D] = []
var walk_distance := 0.0
var last_step := -1
var was_grounded := false
var foot_rows: Array = []
var arena_min := 2990.0
var arena_max := 3540.0
func _ready():
	super._ready()
	kind = clampi(GameManager.current_level - 1, 0, 2)
	floor_snap_length = 12.0
	foot_rows = [[332, 332, 332, 332, 318, 318, 318, 318, 332, 332, 336, 339, 318, 312, 320, 316, 350, 350, 350, 350, 344, 344, 344, 344, 318, 320, 318, 320, 347, 322, 347, 324, 342, 340, 340, 340, 304, 304, 303, 304, 348, 348, 348, 348, 330, 330, 332, 330], [330, 330, 326, 324, 320, 316, 318, 318, 318, 318, 316, 316, 314, 316, 316, 312, 350, 350, 350, 350, 344, 344, 344, 344, 340, 314, 316, 316, 318, 320, 320, 322, 344, 344, 344, 344, 310, 310, 310, 314, 348, 348, 348, 348, 328, 328, 328, 326], [340, 340, 340, 338, 316, 316, 316, 316, 338, 340, 340, 338, 316, 316, 320, 318, 350, 350, 350, 350, 344, 344, 344, 344, 340, 310, 340, 340, 298, 298, 304, 347, 348, 348, 348, 348, 308, 308, 314, 308, 348, 348, 348, 348, 328, 328, 330, 330]][kind]
	anim.scale *= 1.5
	anim.position.y = body_radius - 180.0 * anim.scale.y + 4.0
	var key: String = ["iron", "mecha", "dark"][kind]
	for i in range(48):
		pose_textures.append(load("res://assets/%s_cycle_%02d.png" % [key,i]))
	drawn_pose = Sprite2D.new()
	drawn_pose.z_index = 2
	drawn_pose.scale = anim.scale * 1.25
	drawn_pose.position.y = body_radius - 170.0 * drawn_pose.scale.y
	add_child(drawn_pose)
	pose_scale = anim.scale
	pose_position = anim.position
	state = "intro"
	state_left = 1.8
	duration = 1.8
	speak(0)
	update_drawn_pose()
func _physics_process(delta):
	if dead:
		return
	if not is_instance_valid(target_player):
		target_player = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(target_player):
		return
	taunt_left = maxf(0.0, taunt_left - delta)
	hit_left = maxf(0.0, hit_left - delta)
	state_left = maxf(0.0, state_left - delta)
	var next_phase: int = 3 if health <= max_health * 0.35 else 2 if health <= max_health * 0.7 else 1
	if next_phase > phase:
		phase = next_phase
		speak(phase - 1)
		enraged = phase == 3
		chain.clear()
		clear_hazards()
		Audio.play_sfx("boss")
		enter_state("transition", 1.5)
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
			if attack_name in ["CHARGE", "ROCKET DASH", "LEAP"]:
				desired = aim.x * (330.0 if attack_name == "LEAP" else 440.0)
				if not active_hit and absf(dx) < 65.0 and absf(target_player.global_position.y-global_position.y) < 65.0:
					active_hit = true
					target_player.take_damage(special_damage, global_position, true)
			if state_left <= 0.0:
				if chain.is_empty():
					enter_state("recover", 2.0 if phase == 3 else 2.4)
				else:
					enter_state("link", 0.38)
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
	var before_move := global_position
	move_and_slide()
	if is_on_floor():
		if not was_grounded:
			spawn_foot_dust()
		if absf(global_position.x - before_move.x) > 0.1:
			walk_distance += absf(global_position.x - before_move.x)
			var step := int(walk_distance / 48.0)
			if step != last_step:
				last_step = step
				spawn_foot_dust()
	was_grounded = is_on_floor()
	position.x = clampf(position.x, arena_min, arena_max)
	if position.y > 700:
		position = Vector2(get_tree().current_scene.safe_x(position.x), 470)
		velocity = Vector2.ZERO
	update_pose(delta)
	update_drawn_pose()
	queue_redraw()
func enter_state(next: String, seconds: float):
	state = next
	state_left = seconds
	duration = seconds
	windup = seconds if next == "windup" else 0.0
func build_chain(distance: float):
	var patterns: Array
	match kind:
		0: patterns = [["SWING", "SWING", "QUAKE"], ["LEAP", "QUAKE"], ["CHARGE", "DEBRIS", "SWING"]]
		1: patterns = [["PLASMA", "SWEEP", "PLASMA"], ["RAIN", "ROCKET DASH"], ["FLOOR", "SWEEP"]]
		_: patterns = [["BLINK SLASH", "RING", "BLINK SLASH"], ["PORTALS", "VOID"], ["SHADOW", "RING", "BLINK SLASH"]]
	var index: int = randi_range(0, 2)
	if kind == 0 and distance > 200.0:
		index = 1 + randi_range(0, 1)
	if kind == 1 and target_player.global_position.y < 440.0:
		index = 0
	if index == last_pattern:
		index = (index + 1) % 3
	last_pattern = index
	chain.assign(patterns[index])
	if phase == 1 and chain.size() > 2:
		chain.remove_at(1)
	if phase == 3:
		chain.append(["DEBRIS", "RAIN", "PORTALS"][kind])
	if phase >= 2 and randf() < 0.55:
		chain.append("SUMMON")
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
		var x: float = get_tree().current_scene.safe_x(clampf(mark.x - signf(aim.x)*85.0, arena_min, arena_max))
		position = Vector2(x, 470)
		velocity = Vector2.ZERO
		aim = (mark - global_position).normalized()
	var seconds: float = 0.95 if attack_name in ["QUAKE", "LASER", "MISSILE", "VOID", "SWEEP", "FLOOR", "RAIN", "DEBRIS", "PORTALS", "RING", "LEAP"] else 0.72
	enter_state("windup", seconds - 0.08 * (phase-1))
	Audio.play_sfx("boss_warning")
func execute_move():
	Audio.play_sfx("boss_attack")
	active_hit = false
	enter_state("active", 0.85 if attack_name == "LEAP" else 0.48 if attack_name in ["CHARGE", "ROCKET DASH"] else 0.55)
	if attack_name == "LEAP":
		velocity.y = -480.0
	anim.stop()
	anim.play("attack")
	var fx = preload("res://scripts/boss_burst.gd").new()
	fx.kind = kind
	fx.move_name = attack_name
	fx.aim = aim
	fx.position = get_tree().current_scene.to_local(mark if attack_name in ["MISSILE", "VOID"] else global_position)
	get_tree().current_scene.add_child(fx)
	if attack_name in ["QUAKE", "SWING", "BLINK SLASH", "CHARGE", "ROCKET DASH"]:
		var impact = preload("res://scripts/arena_impact.gd").new()
		impact.tint = [Color.ORANGE, Color.CYAN, Color.VIOLET][kind]
		impact.position = get_tree().current_scene.to_local(Vector2(clampf(global_position.x + signf(aim.x)*55, arena_min, arena_max),540))
		get_tree().current_scene.add_child(impact)
		for platform in get_tree().get_nodes_in_group("breakable_platforms"):
			if absf(platform.global_position.x-global_position.x) < 190 + platform.size.x/2 and absf(platform.global_position.y-global_position.y) < 170:
				platform.damage_platform(1)
	match attack_name:
		"SUMMON":
			speak(3)
			for i in range(2 if phase == 2 else 3):
				var spirit = preload("res://scripts/boss_spirit.gd").new()
				spirit.owner_boss = self
				spirit.kind = kind
				spirit.damage = maxi(8, roundi(special_damage * 0.5))
				spirit.position = get_tree().current_scene.to_local(Vector2(clampf(global_position.x + (i-1)*90, arena_min, arena_max), global_position.y-90-i*18))
				spirit.add_to_group("boss_shots")
				get_tree().current_scene.add_child(spirit)
		"SWEEP":
			hazard("sweep", global_position, 650.0, 0.55, 1.1, aim)
		"RAIN", "DEBRIS":
			for i in range(3 if phase < 3 else 4):
				var x := clampf(mark.x + (i-1)*125.0, arena_min, arena_max)
				hazard("pillar", Vector2(x,540), 42.0, 0.65+i*0.22, 0.42)
		"FLOOR":
			hazard("floor", Vector2(clampf(mark.x,arena_min+100,arena_max-100),540), 115.0, 0.7, 1.5)
		"RING":
			hazard("ring", global_position, 280.0, 0.55, 1.15)
		"PORTALS":
			for i in range(3):
				hazard("pillar", Vector2(clampf(mark.x+(i-1)*155.0,arena_min,arena_max),540), 38.0, 0.7+i*0.25, 0.5)
		"LEAP":
			hazard("floor", Vector2(clampf(mark.x,arena_min,arena_max),540), 85.0, 0.8, 0.4)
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
	var actual: int = roundi(amount * 1.35) if vulnerable else maxi(1, roundi(amount * (0.85 if kind == 0 and phase < 3 else 1.0)))
	super.take_damage(actual, source)
	if dead:
		return
	if not vulnerable:
		stagger += actual
		if stagger >= max_health * 0.22:
			stagger = 0.0
			chain.clear()
			clear_hazards()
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
	if state in ["windup", "active"]:
		var wave: float = sin(progress * PI)
		match attack_name:
			"SWING", "BLINK SLASH":
				tilt = aim.x * (-0.35 if state == "windup" else 0.55 * wave)
			"LEAP", "QUAKE":
				stretch = Vector2(0.85, 1.25) if state == "active" else Vector2(1.2, 0.72)
			"CHARGE", "ROCKET DASH":
				tilt = aim.x * 0.45
				stretch = Vector2(1.2, 0.85)
			"SUMMON", "PORTALS", "RING":
				stretch = Vector2.ONE * (1.0 + wave * 0.23)
				tint = Color(1.3, 0.85, 1.6)
			"SWEEP", "PLASMA", "RAIN":
				tilt = -aim.x * 0.15 * wave
				tint = Color(0.65, 1.5, 1.8)
	if phase == 3 and state not in ["windup", "recover", "stagger"]:
		tint = tint * Color(1.35,0.8,0.85,1.0)
		stretch *= 1.08
	anim.flip_h = aim.x < 0 if state in ["windup","active"] else target_player.global_position.x < global_position.x
	anim.scale = anim.scale.lerp(pose_scale*stretch, minf(delta*15,1.0))
	anim.rotation = lerpf(anim.rotation, tilt, minf(delta*15,1.0))
	anim.position = pose_position + Vector2(0, -12.0 * sin(progress * PI) if state == "active" and attack_name in ["SUMMON", "PORTALS", "RING"] else 0.0)
	anim.modulate = Color(2.4,2.4,2.4) if hit_left > 0.08 else tint
func _draw():
	super._draw()
	var tint: Color = [Color.ORANGE, Color.CYAN, Color.VIOLET][kind]
	if taunt_left > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(-180,-180), taunt_text, HORIZONTAL_ALIGNMENT_CENTER, 360, 17, Color.WHITE)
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
		draw_string(ThemeDB.fallback_font,Vector2(-65,-145),attack_name,HORIZONTAL_ALIGNMENT_LEFT,-1,15,tint)
	elif state in ["intro","transition","stagger","recover"]:
		draw_string(ThemeDB.fallback_font,Vector2(-65,-145),state.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,15,tint)

func hazard(mode: String, origin: Vector2, extent: float, warning: float, lifetime: float, direction: Vector2 = Vector2.RIGHT):
	var effect = preload("res://scripts/boss_hazard.gd").new()
	effect.mode = mode
	effect.owner_boss = self
	effect.tint = [Color.ORANGE, Color.CYAN, Color.VIOLET][kind]
	effect.damage = special_damage
	effect.extent = extent
	effect.warning = warning
	effect.lifetime = lifetime
	effect.direction = direction
	effect.position = get_tree().current_scene.to_local(origin)
	get_tree().current_scene.add_child(effect)
func clear_hazards():
	for shot in get_tree().get_nodes_in_group("boss_shots"):
		shot.queue_free()
	for effect in get_tree().get_nodes_in_group("boss_hazards"):
		if effect.owner_boss == self:
			effect.queue_free()

func speak(index: int):
	var lines = [["Your storm cannot break my iron!", "My armor cracks, not my will!", "Face the fury of iron!", "Rise, fallen warriors!"], ["Threat detected.", "Activating combat protocol.", "Reactor limit removed.", "Deploying support units."], ["Even thunder fades in the abyss.", "The shadows awaken.", "Your light ends here.", "Come forth, lost souls!"]]
	taunt_text = lines[kind][index]
	taunt_left = 2.6

func update_drawn_pose():
	var progress := clampf(1.0-state_left/maxf(duration,0.01),0.0,1.0)
	var tick := int(Time.get_ticks_msec() / 125.0)
	var frames: Array[int] = [0,1,2,3,16,17,18,19]
	var index := tick % frames.size()
	var special := attack_name in ["QUAKE", "DEBRIS", "FLOOR", "RAIN", "PORTALS", "VOID", "RING", "SUMMON", "SHADOW"]
	var alternate := attack_name in ["LEAP", "CHARGE", "ROCKET DASH", "SWEEP"]
	var base := 32 if alternate else 16 if special else 0
	var row := 12 if special or alternate else 8
	match state:
		"approach":
			frames = [4,5,6,7,20,21,22,23]
			if absf(velocity.x) > 10.0 and is_on_floor():
				frames = [4,5,6,7]
				index = int(walk_distance / 24.0) % frames.size()
			else:
				frames = [0,1,2,3]
				index = tick % frames.size()
		"windup":
			frames = [base+row,base+row+1]
			index = mini(int(progress*2),1)
		"active":
			frames = [base+row+2,base+row+3]
			index = mini(int(progress*2),1)
		"link", "recover", "stagger":
			frames = [base+row+3,base+row+2,0,1,2,3]
			index = mini(int(progress*frames.size()),frames.size()-1)
		"intro", "transition":
			frames = [32,33,34,35,44,45,46,47]
			index = mini(int(progress*frames.size()),frames.size()-1)
	var frame_index := frames[index]
	drawn_pose.texture = pose_textures[frame_index]
	drawn_pose.flip_h = anim.flip_h
	drawn_pose.modulate = anim.modulate
	var foot_y: float = float(foot_rows[frame_index])
	drawn_pose.position.y = body_radius - (foot_y - drawn_pose.texture.get_height() * 0.5) * drawn_pose.scale.y
	anim.visible = false

func spawn_foot_dust():
	var dust = preload("res://scripts/motion_fx.gd").new()
	get_tree().current_scene.add_child(dust)
	dust.global_position = global_position + Vector2(0, body_radius)
