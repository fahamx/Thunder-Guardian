extends Node2D
var kind: int = 0
var move_name: String = ""
var aim: Vector2 = Vector2.RIGHT
var age: float = 0.0
func _ready():
    z_index = 5
func _process(delta: float):
    age += delta
    if age >= 0.55:
        queue_free()
    queue_redraw()
func _draw():
    var t: float = clampf(age / 0.55, 0.0, 1.0)
    var tint: Color = [Color.ORANGE, Color.CYAN, Color.VIOLET][kind]
    var fade: float = 1.0 - t
    if move_name == "LASER":
        draw_line(Vector2.ZERO, aim * 650.0, Color(tint, fade * 0.3), 48.0 * fade + 2.0, true)
        draw_line(Vector2.ZERO, aim * 650.0, Color(Color.WHITE, fade), 12.0 * fade + 1.0, true)
    elif move_name in ["SWING", "BLINK SLASH"]:
        draw_arc(Vector2.ZERO, 85.0 + 30.0 * t, aim.angle()-0.8, aim.angle()+0.8, 40, Color(tint, fade), 20.0 * fade + 1.0, true)
    elif move_name in ["MISSILE", "VOID"]:
        draw_line(Vector2(0,-250), Vector2.ZERO, Color(tint, fade), 40.0 * fade + 1.0, true)
    elif move_name == "QUAKE":
        draw_line(Vector2(-220*t,26), Vector2(220*t,26), Color(tint,fade), 14.0*fade+1.0,true)
    for i in range(20):
        var angle: float = TAU * float(i) / 20.0
        var ray: Vector2 = Vector2.from_angle(angle)
        var pos: Vector2 = ray * (15.0 + t * 95.0)
        draw_line(pos, pos + ray * (8.0 + 16.0 * fade), Color(tint, fade), 2.0, true)
