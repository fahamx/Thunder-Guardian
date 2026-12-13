extends Node2D
var amount: int = 0
var direction: float = 1.0
var tint := Color("ffcf69")
var age := 0.0
func _ready():
    z_index = 12
func _process(delta: float):
    age += delta
    if age >= 0.48:
        queue_free()
    queue_redraw()
func _draw():
    var t := clampf(age / 0.48, 0.0, 1.0)
    var color := Color(tint, 1.0 - t)
    if t < 0.5:
        var radius := 12.0 + t * 65.0
        draw_arc(Vector2.ZERO, radius, -1.3 if direction > 0 else 1.84, 1.3 if direction > 0 else 4.44, 24, color, 4.0 * (1.0 - t), true)
        for i in range(7):
            var ray := Vector2(direction, 0).rotated(-1.1 + i * 0.36)
            draw_line(ray * radius * 0.5, ray * radius * 1.6, color, 3.0, true)
        draw_line(Vector2(-direction * 15, 12), Vector2(direction * 30, -20), Color(1, 1, 1, 1.0 - t * 2.0), 5.0, true)
    draw_string(ThemeDB.fallback_font, Vector2(-10, -22 - t * 35), str(amount), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, color)
