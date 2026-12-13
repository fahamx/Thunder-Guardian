extends "res://scripts/enemy.gd"
@export var special_damage: int = 35
@export var special_radius: float = 120.0
var enraged := false
var special_timer := 5.0
func _physics_process(delta):
    super._physics_process(delta)
    if dead:
        return
    if health <= max_health / 2.0 and not enraged:
        enraged = true
        speed *= 1.4
        damage += 10
    var target = get_tree().get_first_node_in_group("player")
    if not is_instance_valid(target) or absf(target.global_position.x - global_position.x) > 650:
        return
    var previous_timer = special_timer
    special_timer -= delta
    if previous_timer >= 0.9 and special_timer < 0.9:
        Audio.play_sfx("boss_warning")
    if special_timer <= 0:
        Audio.play_sfx("boss_attack")
        var player = get_tree().get_first_node_in_group("player")
        if is_instance_valid(player) and global_position.distance_to(player.global_position) <= special_radius:
            player.take_damage(special_damage)
        special_timer = 3.0 if enraged else 5.0
func _draw():
    super._draw()
    if special_timer < 0.9:
        draw_circle(Vector2.ZERO, special_radius, Color(1, 0.2, 0.1, 0.15))
        draw_arc(Vector2.ZERO, special_radius, 0, TAU, 64, Color.ORANGE_RED, 2)
