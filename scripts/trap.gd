extends Node2D
var kind := 0
var phase := 0.0
var clock := 0.0
var player: Node2D
func _ready():
    add_to_group("world_traps")
    player = get_tree().get_first_node_in_group("player")
func _physics_process(delta):
    clock += delta
    if not is_instance_valid(player):
        return
    var t := fposmod(clock + phase, 3.2 - kind * 0.25)
    if t > 1.9 and t < 2.65:
        var height := 38.0 if kind == 0 else 75.0 if kind == 1 else 110.0
        if absf(player.global_position.x - global_position.x) < 43 and player.global_position.y > global_position.y - height - 14 and player.global_position.y < global_position.y + 10:
            player.take_damage(12 + kind * 5, global_position)
    queue_redraw()
func _draw():
    var t := fposmod(clock + phase, 3.2 - kind * 0.25)
    var active := t > 1.9 and t < 2.65
    var warning := t > 1.2 and t <= 1.9
    draw_rect(Rect2(-38,-7,76,7),Color("596275"))
    if warning:
        draw_rect(Rect2(-38,-10,76,4),Color.ORANGE)
    if not active:
        return
    if kind == 0:
        for i in range(4):
            var x := -36.0 + i * 18
            draw_colored_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+9,-38),Vector2(x+18,0)]),Color("d8e1ed"))
    else:
        var h := 75.0 if kind == 1 else 110.0
        var tint := Color("ff9c43") if kind == 1 else Color("bd79ff")
        for i in range(5):
            var x := -32.0 + i * 16
            draw_line(Vector2(x,0),Vector2(x+sin(clock*20+i)*8,-h),tint,7)
