extends CharacterBody2D
signal defeated
@export var speed: float = 90.0
@export var max_health: int = 50
@export var damage: int = 10
@export var attack_range: float = 35.0
@export var attack_interval: float = 1.0
@export var body_radius: float = 14.0
@export var body_color: Color = Color.INDIAN_RED
var health: int
var dead := false
var attack_left := 0.0
var anim: AnimatedSprite2D
func _ready():
    anim = AnimatedSprite2D.new()
    var key = ["raider", "robot", "shadow"][clampi(GameManager.current_level - 1, 0, 2)]
    if body_radius > 20:
        key = ["iron", "mecha", "dark"][clampi(GameManager.current_level - 1, 0, 2)]
    anim.sprite_frames = load("res://assets/" + key + ".tres")
    anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    anim.play("idle")
    add_child(anim)
    anim.scale = Vector2(1.35, 1.35)
    anim.position.y = -body_radius * 0.6
    add_to_group("enemies")
    health = max_health
func _physics_process(delta):
    if dead:
        return
    attack_left = maxf(0, attack_left - delta)
    var player = get_tree().get_first_node_in_group("player")
    if not is_instance_valid(player):
        return
    var dx = player.global_position.x - global_position.x
    velocity.y = minf(velocity.y + 1100 * delta, 850)
    velocity.x = 0
    if absf(dx) < 650:
        if absf(dx) > attack_range - 5:
            velocity.x = signf(dx) * speed
        elif absf(player.global_position.y - global_position.y) < 55 and attack_left == 0:
            player.take_damage(damage)
            attack_left = attack_interval
    move_and_slide()
    anim.play("attack" if attack_left > attack_interval - 0.3 else "walk" if absf(velocity.x) > 0 else "idle")
    if dx != 0:
        anim.flip_h = dx < 0
    queue_redraw()
func take_damage(amount: int):
    if dead:
        return
    health = maxi(0, health - amount)
    if health == 0:
        dead = true
        defeated.emit()
        queue_free()
func _draw():
    draw_rect(Rect2(-20, -body_radius - 12, 40, 5), Color.DARK_RED)
    draw_rect(Rect2(-20, -body_radius - 12, 40.0 * health / max_health, 5), Color.LIME_GREEN)
