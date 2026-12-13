extends Area2D
var player: Node2D
var direction := Vector2.RIGHT
var origin: Vector2
var returning := false
var hits := {}
func _ready():
    var sprite = Sprite2D.new()
    sprite.texture = preload("res://assets/hammer.png")
    sprite.scale = Vector2(0.6, 0.6)
    add_child(sprite)
    origin = global_position
    body_entered.connect(hit)
func _physics_process(delta):
    if not is_instance_valid(player):
        queue_free()
        return
    rotation += delta * 15
    if returning:
        global_position = global_position.move_toward(player.global_position + Vector2(0, -22), 650 * delta)
        if global_position.distance_to(player.global_position + Vector2(0, -22)) < 15:
            queue_free()
    else:
        global_position += direction * 650 * delta
        if global_position.distance_to(origin) >= 350:
            returning = true
            hits.clear()
func hit(body):
    if body.is_in_group("enemies"):
        if not hits.has(body.get_instance_id()):
            hits[body.get_instance_id()] = true
            body.take_damage(40 + GameManager.bonus_damage, global_position)
    elif not returning:
        returning = true
        hits.clear()
