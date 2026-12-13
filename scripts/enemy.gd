extends CharacterBody2D
signal defeated
@export var speed: float = 90.0
@export var max_health: int = 50
@export var damage: int = 10
@export var attack_range: float = 35.0
@export var attack_interval: float = 1.0
@export var body_radius: float = 14.0
@export var body_color: Color = Color.INDIAN_RED
@export_enum("Grunt", "Runner", "Brute", "Shooter") var variant: int = 0
var health: int
var dead := false
var attack_left := 0.0
var anim: AnimatedSprite2D
var target_player: Node2D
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
    if body_radius <= 20:
        match variant:
            1:
                speed *= 1.8
                max_health = maxi(20, roundi(max_health * 0.70))
                anim.modulate = Color("a9f6ff")
            2:
                speed *= 0.65
                max_health = roundi(max_health * 1.65)
                damage += 7
                anim.scale *= 1.25
                anim.modulate = Color("ffba91")
            3:
                attack_range = 220
                attack_interval = [1.8, 1.5, 1.2][clampi(GameManager.current_level - 1, 0, 2)]
                anim.modulate = Color("d5b4ff")
    health = max_health
func _physics_process(delta):
    if dead:
        return
    attack_left = maxf(0, attack_left - delta)
    if not is_instance_valid(target_player):
        target_player = get_tree().get_first_node_in_group("player")
    var player = target_player
    if not is_instance_valid(player):
        return
    var dx = player.global_position.x - global_position.x
    velocity.y = minf(velocity.y + 1100 * delta, 850)
    velocity.x = 0
    if absf(dx) < 650:
        if absf(dx) > attack_range - 5:
            velocity.x = signf(dx) * speed
        elif absf(player.global_position.y - global_position.y) < 55 and attack_left == 0:
            if variant == 3 and body_radius <= 20:
                var shot = preload("res://scripts/enemy_shot.gd").new()
                shot.position = get_tree().current_scene.to_local(global_position + Vector2(signf(dx) * 20, -8))
                shot.direction = Vector2(signf(dx), 0)
                shot.damage = damage
                get_tree().current_scene.add_child(shot)
                Audio.play_sfx("shoot")
            else:
                if body_radius > 20:
                    Audio.play_sfx("boss_attack")
                else:
                    Audio.play_sfx("enemy_attack")
                player.take_damage(damage)
            attack_left = attack_interval
    if is_on_floor() and velocity.x != 0:
        var ahead = global_position + Vector2(signf(velocity.x) * 24, 0)
        var query = PhysicsRayQueryParameters2D.create(ahead, ahead + Vector2(0, 65), 4)
        if get_world_2d().direct_space_state.intersect_ray(query).is_empty():
            velocity.y = -560
    move_and_slide()
    if position.y > 700:
        position = Vector2(get_tree().current_scene.safe_x(position.x), 470)
        velocity = Vector2.ZERO
    anim.play("attack" if attack_left > attack_interval - 0.3 else "walk" if absf(velocity.x) > 0 else "idle")
    if dx != 0:
        anim.flip_h = dx < 0
func take_damage(amount: int):
    if dead:
        return
    Audio.play_sfx("hit")
    health = maxi(0, health - amount)
    queue_redraw()
    if health == 0:
        Audio.play_sfx("defeat")
        dead = true
        defeated.emit()
        queue_free()
func _draw():
    if body_radius <= 20:
        draw_string(ThemeDB.fallback_font, Vector2(-23, -body_radius - 18), ["Grunt", "Runner", "Brute", "Shooter"][variant], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
    draw_rect(Rect2(-20, -body_radius - 12, 40, 5), Color.DARK_RED)
    draw_rect(Rect2(-20, -body_radius - 12, 40.0 * health / max_health, 5), Color.LIME_GREEN)
