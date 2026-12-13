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
    recoil = maxf(0, recoil - delta)
    if windup > 0:
        windup -= delta
        velocity.x = 0
        velocity.y = minf(velocity.y + 1100 * delta, 850)
        move_and_slide()
        if position.y > 700:
            position = Vector2(get_tree().current_scene.safe_x(position.x), 470)
            velocity = Vector2.ZERO
        anim.flip_h = aim.x < 0
        anim.modulate = Color(1.5, 1.2, 0.8)
        if windup <= 0:
            fire_special()
        queue_redraw()
        return
    super._physics_process(delta)
    queue_redraw()
    anim.modulate = Color(1.15, 0.8, 0.8) if enraged else Color.WHITE
    if recoil > 0:
        anim.play("attack")
        anim.position.x = -aim.x * recoil * 18
    else:
        anim.position.x = 0
    if absf(target.global_position.x - global_position.x) > 700:
        return
    special_timer -= delta
    if special_timer <= 0:
        aim = (target.global_position - global_position).normalized()
        if aim == Vector2.ZERO:
            aim = Vector2.RIGHT
        attack_name = ["IRON BOULDER", "PLASMA VOLLEY", "SHADOW BARRAGE"][GameManager.current_level - 1]
        windup = 0.8 if not enraged else 0.6
        anim.stop()
        anim.play("attack")
        Audio.play_sfx("boss_warning")
func fire_special():
    Audio.play_sfx("boss_attack")
    anim.stop()
    anim.play("attack")
    recoil = 0.3
    var kind = GameManager.current_level - 1
    var angles = [0.0] if kind == 0 else [-0.20, 0.0, 0.20] if kind == 1 else [-0.38, -0.19, 0.0, 0.19, 0.38]
    if kind == 0 and enraged:
        angles = [-0.12, 0.12]
    for angle in angles:
        var shot = preload("res://scripts/boss_projectile.gd").new()
        shot.kind = kind
        shot.direction = aim.rotated(angle)
        shot.damage = special_damage
        shot.position = get_tree().current_scene.to_local(global_position + Vector2(aim.x * 32, -12))
        get_tree().current_scene.add_child(shot)
    attack_index += 1
    special_timer = 2.1 if enraged else 3.5
func _draw():
    super._draw()
    if windup > 0:
        var tint = [Color.ORANGE, Color.CYAN, Color.VIOLET][GameManager.current_level - 1]
        draw_dashed_line(Vector2(0,-12), aim * 220 + Vector2(0,-12), tint, 2, 10)
        draw_string(ThemeDB.fallback_font, Vector2(-65,-65), attack_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, tint)
