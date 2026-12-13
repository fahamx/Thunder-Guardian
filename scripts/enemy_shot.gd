extends Area2D
var direction := Vector2.RIGHT
var damage := 8
var lifetime := 2.0
func _ready():
    collision_layer = 0
    collision_mask = 1
    var shape = CollisionShape2D.new()
    var circle = CircleShape2D.new()
    circle.radius = 6
    shape.shape = circle
    add_child(shape)
    body_entered.connect(_hit)
func _physics_process(delta):
    position += direction * 320 * delta
    lifetime -= delta
    if lifetime <= 0:
        queue_free()
func _hit(body):
    if body.is_in_group("player"):
        body.take_damage(damage, body.global_position - direction * 32.0)
    queue_free()
func _draw():
    draw_circle(Vector2.ZERO, 7, Color.MEDIUM_PURPLE)
    draw_circle(Vector2.ZERO, 3, Color.WHITE)
