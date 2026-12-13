extends Node2D
var mode := "pillar"
var tint := Color.ORANGE
var damage := 20
var warning := 0.65
var lifetime := 0.6
var age := 0.0
var spent := false
var direction := Vector2.RIGHT
var extent := 70.0
var owner_boss: Node2D
func _ready():
    z_index = 6
    add_to_group("boss_hazards")
func _physics_process(delta: float):
    if not is_instance_valid(owner_boss) or owner_boss.dead:
        queue_free()
        return
    var previous_age := age
    age += delta
    if previous_age < warning and age >= warning and mode in ["pillar", "floor"]:
        var impact = preload("res://scripts/arena_impact.gd").new()
        impact.tint = tint
        impact.strength = 1.2 if mode == "floor" else 0.8
        impact.position = position
        get_parent().add_child(impact)
        for platform in get_tree().get_nodes_in_group("breakable_platforms"):
            if absf(platform.global_position.x-global_position.x) <= extent + platform.size.x/2 and (mode == "pillar" or platform.global_position.y >= global_position.y-150):
                platform.damage_platform(1)
    if age >= warning + lifetime:
        queue_free()
        return
    if age >= warning and not spent:
        var p = get_tree().get_first_node_in_group("player")
        if is_instance_valid(p):
            var offset: Vector2 = p.global_position - global_position
            var hit := false
            match mode:
                "sweep":
                    var ray := beam_direction()
                    hit = offset.dot(ray) > 0 and offset.dot(ray) < extent and absf(offset.cross(ray)) < 22
                "ring":
                    hit = absf(offset.length() - ring_radius()) < 23
                "floor":
                    hit = absf(offset.x) < extent and offset.y > -42 and offset.y < 24
                _:
                    hit = absf(offset.x) < extent and offset.y > -220 and offset.y < 30
            if hit:
                spent = true
                p.take_damage(damage, global_position, true)
    queue_redraw()
func beam_direction() -> Vector2:
    return direction.rotated(lerpf(-0.48, 0.48, clampf((age-warning)/lifetime, 0, 1)))
func ring_radius() -> float:
    return 30.0 + extent * clampf((age-warning)/lifetime, 0, 1)
func _draw():
    var active := age >= warning
    var c := Color(tint, 0.85 if active else 0.35)
    match mode:
        "sweep":
            var ray := beam_direction()
            draw_line(Vector2.ZERO, ray*extent, c, 34 if active else 4, true)
            if active:
                draw_line(Vector2.ZERO, ray*extent, Color.WHITE, 8, true)
        "ring":
            draw_arc(Vector2.ZERO, ring_radius(), 0, TAU, 64, c, 18 if active else 3, true)
        "floor":
            draw_rect(Rect2(-extent,-30,extent*2,30), c)
            for i in range(0, int(extent*2), 24):
                draw_line(Vector2(i-extent,0),Vector2(i-extent+10,-30),Color.WHITE if active else c,2)
        _:
            draw_rect(Rect2(-extent,-220,extent*2,220),Color(tint,0.22 if active else 0.09))
            draw_line(Vector2(0,-220),Vector2.ZERO,c,extent if active else 3,true)
            draw_line(Vector2(-extent,0),Vector2(extent,0),c,5)
