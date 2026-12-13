extends Node2D
var ghost: bool = false
var texture: Texture2D
var flip: bool = false
var sprite_scale := Vector2.ONE
var age: float = 0.0
func _ready():
    z_index = 0
func _process(delta: float):
    age += delta
    if age >= 0.22:
        queue_free()
    queue_redraw()
func _draw():
    var t: float = clampf(age / 0.22, 0.0, 1.0)
    if ghost and texture != null:
        var dimensions: Vector2 = texture.get_size() * sprite_scale
        draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
        draw_texture_rect(texture, Rect2(-dimensions * 0.5, dimensions), false, Color(0.3, 0.8, 1.0, 0.32 * (1.0 - t)))
    else:
        for i in range(8):
            var side: float = -1.0 if i % 2 == 0 else 1.0
            var pos := Vector2(side * (5.0 + i * 2.0 + t * 22.0), -sin(t * PI) * (5.0 + i))
            draw_circle(pos, 3.0 * (1.0 - t), Color(0.8, 0.85, 0.9, 0.65 * (1.0 - t)))
