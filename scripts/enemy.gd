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
var state := "patrol"
var state_left := 0.0
var attack_dir := 1.0
var patrol_dir := 1.0
var health: int
var dead := false
var attack_left := 0.0
var anim: AnimatedSprite2D
var target_player: Node2D
var hit_left: float = 0.0
var knockback: float = 0.0
var health_bar: Node2D
var rethink := 0.0
var flank_dir := 1.0
var base_tint: Color = Color.WHITE
func _ready():
    anim = AnimatedSprite2D.new()
    var key = ["raider", "robot", "shadow"][clampi(GameManager.current_level - 1, 0, 2)]
    if body_radius > 20:
        key = ["iron", "mecha", "dark"][clampi(GameManager.current_level - 1, 0, 2)]
    anim.sprite_frames = load("res://assets/" + key + ".tres")
    anim.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    anim.play("idle")
    add_child(anim)
    anim.scale = Vector2.ONE * (0.27 if body_radius > 20 else 0.22)
    anim.position.y = body_radius - (180.0 if body_radius > 20 else 140.0) * anim.scale.y + 4.0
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
    health_bar = Node2D.new()
    health_bar.z_index = 20
    add_child(health_bar)
    health_bar.draw.connect(draw_health_bar)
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
    state_left = maxf(0.0, state_left - delta)
    var distance: float = absf(dx)
    var aligned: bool = absf(player.global_position.y - global_position.y) < 55.0
    var direction: float = signf(dx) if dx != 0 else attack_dir
    var desired := 0.0
    rethink = maxf(0.0, rethink - delta)
    if rethink <= 0.0:
        rethink = randf_range(0.5, 1.1)
        flank_dir = -1.0 if randf() < 0.5 else 1.0
    var nearby_attackers := 0
    var separation := 0.0
    for other in get_tree().get_nodes_in_group("enemies"):
        if other == self or other.dead or other.body_radius > 20:
            continue
        var gap: Vector2 = global_position - other.global_position
        if absf(gap.y) < 45.0 and absf(gap.x) < 45.0:
            separation += signf(gap.x) if absf(gap.x) > 1.0 else flank_dir
        if other.state == "windup" and other.global_position.distance_to(player.global_position) < 150.0:
            nearby_attackers += 1
    match state:
        "windup":
            if state_left <= 0.0:
                if variant == 3 and body_radius <= 20:
                    var shot = preload("res://scripts/enemy_shot.gd").new()
                    shot.position = get_tree().current_scene.to_local(global_position + Vector2(attack_dir * 20, -8))
                    shot.direction = Vector2(attack_dir, 0)
                    shot.damage = damage
                    get_tree().current_scene.add_child(shot)
                    Audio.play_sfx("shoot")
                else:
                    Audio.play_sfx("boss_attack" if body_radius > 20 else "enemy_attack")
                    if aligned and distance <= attack_range + 12.0 and direction == attack_dir:
                        player.take_damage(damage, global_position, body_radius > 20 or variant == 2)
                state = "recover"
                state_left = [0.18, 0.10, 0.32, 0.22][variant]
                attack_left = maxf(state_left, attack_interval * [0.48, 0.35, 0.65, 0.65][variant])
        "recover":
            desired = -attack_dir * speed * 0.35 if variant == 3 else 0.0
            if state_left <= 0.0:
                state = "approach"
        _:
            if distance > 650.0:
                state = "patrol"
                if state_left <= 0.0:
                    patrol_dir *= -1.0
                    state_left = randf_range(0.8, 1.8)
                desired = patrol_dir * speed * 0.35
            else:
                state = "approach"
                if aligned and distance <= attack_range + 4.0 and attack_left <= 0.0 and (nearby_attackers < 2 or variant == 3):
                    state = "windup"
                    attack_dir = direction
                    state_left = [0.19, 0.12, 0.36, 0.24][variant] + randf_range(0.0, 0.04)
                elif variant == 3 and distance < 125.0:
                    desired = -direction * speed
                elif distance > attack_range - 5.0:
                    desired = direction * speed * 1.15
    if state == "approach":
        if distance > attack_range + 12.0:
            desired += clampf(separation, -1.0, 1.0) * speed * 0.30
        elif nearby_attackers >= 2 and variant != 3:
            desired = -direction * speed * 0.20
        if is_on_floor() and distance < 180.0 and player.global_position.y < global_position.y - 65.0 and variant != 3:
            velocity.y = -510.0
        if variant == 1 and distance > attack_range and distance < 120.0:
            desired *= 1.25
    velocity.x = move_toward(velocity.x, desired, (1800.0 if state == "windup" else 1300.0) * delta)
    if is_on_floor() and absf(velocity.x) > 1.0:
        var ahead = global_position + Vector2(signf(velocity.x) * 24, 0)
        var query = PhysicsRayQueryParameters2D.create(ahead, ahead + Vector2(0, 65), 4)
        if get_world_2d().direct_space_state.intersect_ray(query).is_empty():
            if state == "approach" and distance > 90.0 and direction == signf(velocity.x):
                velocity.y = -560
            else:
                velocity.x = 0.0
                patrol_dir *= -1.0
    move_and_slide()
    if position.y > 700:
        position = Vector2(get_tree().current_scene.safe_x(position.x), 470)
        velocity = Vector2.ZERO
    anim.play("attack" if state == "windup" or state == "recover" else "walk" if absf(velocity.x) > 0 else "idle")
    health_bar.queue_redraw()
    anim.flip_h = (attack_dir if state == "windup" else direction) < 0
    anim.modulate = Color(1.6, 1.2, 0.65) if state == "windup" else base_tint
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
        attack_left = maxf(attack_left, 0.12)
        state = "recover"
        state_left = 0.12
    var impact = preload("res://scripts/impact_fx.gd").new()
    impact.amount = amount
    impact.direction = away
    get_tree().current_scene.add_child(impact)
    impact.global_position = global_position + Vector2(0, -10)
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
    health_bar.queue_redraw()
    queue_redraw()
    if health == 0:
        Audio.play_sfx("defeat")
        dead = true
        defeated.emit()
        queue_free()
func _draw():
    pass
func draw_health_bar():
    if dead or health >= max_health or body_radius > 20:
        return
    var frame := anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
    var top: float = anim.position.y - frame.get_height() * absf(anim.scale.y) * 0.5 - 10.0
    health_bar.draw_rect(Rect2(-23, top, 46, 7), Color("111827"))
    health_bar.draw_rect(Rect2(-21, top+2, 42.0 * health / max_health, 3), Color("ed7777"))
