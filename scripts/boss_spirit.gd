extends Node2D
var owner_boss: Node2D
var kind := 0
var age := 0.0
var damage := 12
var aim := Vector2.ZERO
var launched := false
func _physics_process(delta):
    if not is_instance_valid(owner_boss) or owner_boss.dead:
        queue_free()
        return
    age += delta
    var player = get_tree().get_first_node_in_group("player")
    if not is_instance_valid(player):
        queue_free()
        return
    if age < 1.0:
        aim = (player.global_position-global_position).normalized()
    else:
        global_position += aim * 230.0 * delta
        if global_position.distance_to(player.global_position) < 23.0:
            player.take_damage(damage, global_position, false)
            queue_free()
    if age > 3.5:
        queue_free()
    queue_redraw()
func _draw():
    var tint: Color = [Color.ORANGE, Color.CYAN, Color.VIOLET][kind]
    for i in range(4,0,-1):
        draw_circle(-aim*i*7, 8+i, Color(tint,0.12))
    draw_circle(Vector2.ZERO, 13, Color(tint,0.35))
    draw_colored_polygon(PackedVector2Array([Vector2(-10,8),Vector2(-9,-8),Vector2(0,-15),Vector2(9,-8),Vector2(10,8),Vector2(0,3)]), tint)
    draw_circle(Vector2(-4,-4),2,Color.WHITE)
    draw_circle(Vector2(4,-4),2,Color.WHITE)
    if age < 1.0:
        draw_dashed_line(Vector2.ZERO,aim*130,Color(tint,0.6),2,8)
        draw_arc(Vector2.ZERO,20,0,TAU*age,32,tint,3)
