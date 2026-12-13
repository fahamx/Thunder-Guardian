extends Area2D
var kind := 0
var direction := Vector2.RIGHT
var damage := 20
var age := 0.0
var spent := false
func _ready():
    add_to_group("boss_shots")
    collision_layer = 0
    collision_mask = 1
    var shape = CollisionShape2D.new()
    var circle = CircleShape2D.new()
    circle.radius = 13 if kind == 0 else 9
    shape.shape = circle
    add_child(shape)
    body_entered.connect(hit)
func _physics_process(delta):
    age += delta
    position += direction * [310.0, 440.0, 370.0][kind] * delta
    if age > 3.0:
        queue_free()
    queue_redraw()
func hit(body):
    if spent:
        return
    if body.is_in_group("player"):
        spent = true
        body.take_damage(damage, body.global_position - direction * 32.0, true)
        queue_free()
func _draw():
    var tint = [Color.ORANGE, Color.CYAN, Color.VIOLET][kind]
    for i in range(1,5):
        draw_circle(-direction * i * 9, 10.0-i, Color(tint, 0.25))
    if kind == 0:
        draw_set_transform(Vector2.ZERO, age * 7)
        draw_colored_polygon(PackedVector2Array([Vector2(-13,-8),Vector2(-5,-14),Vector2(10,-10),Vector2(14,4),Vector2(3,13),Vector2(-12,8)]), Color("a58b72"))
        draw_line(Vector2(-5,-12),Vector2(4,10),Color.ORANGE,3)
    else:
        draw_set_transform(Vector2.ZERO, direction.angle())
        draw_colored_polygon(PackedVector2Array([Vector2(18,0),Vector2(-8,-9),Vector2(-16,0),Vector2(-8,9)]), tint)
        draw_line(Vector2(-8,0),Vector2(12,0),Color.WHITE,3)
