extends Node2D
var direction: float = 1.0
var life: float = 0.65
func _physics_process(delta: float):
    var start := global_position
    var end := start + Vector2(direction * 440.0 * delta, 0)
    var query := PhysicsRayQueryParameters2D.create(start, end, 4)
    if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
        queue_free()
        return
    global_position = end
    for enemy in get_tree().get_nodes_in_group("enemies"):
        if enemy.global_position.distance_to(global_position) < 35.0:
            enemy.take_damage(25, start)
            queue_free()
            return
    life -= delta
    if life <= 0.0:
        queue_free()
    queue_redraw()
func _draw():
    draw_circle(Vector2.ZERO, 12, Color(0.2, 0.6, 1.0, 0.25))
    draw_circle(Vector2.ZERO, 6, Color("bcefff"))
    draw_polyline(PackedVector2Array([Vector2(-direction*30, 4), Vector2(-direction*18,-5), Vector2(-direction*10,3), Vector2.ZERO]), Color("7dd3fc"), 3.0, true)
