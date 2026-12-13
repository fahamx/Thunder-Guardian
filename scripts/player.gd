extends CharacterBody2D
signal health_changed(current, maximum)
@export var speed: float = 220.0
@export var max_health: int = 100
@export var attack_damage: int = 25
@export var attack_cooldown: float = 0.45
var health: int = 100
var facing_direction := Vector2.RIGHT
var attack_left := 0.0
var dodge_left := 0.0
var dodge_cooldown := 0.0
var dead := false
var hurt_left := 0.0
var coyote := 0.0
var air_jumps := 1
var jump_buffer := 0.0
var lightning_left := 0.0
var active_hammer: Node2D
const HAMMER = preload("res://scenes/weapons/Hammer.tscn")
@onready var attack_area: Area2D = $AttackArea
var anim: AnimatedSprite2D
var effects_visible := false
func _ready():
    anim = AnimatedSprite2D.new()
    anim.sprite_frames = preload("res://assets/player.tres")
    anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    anim.play("idle")
    add_child(anim)
    anim.scale = Vector2(1.35, 1.35)
    anim.position.y = -12
    add_to_group("player")
    health = max_health
func _physics_process(delta):
    if dead:
        return
    lightning_left = maxf(0, lightning_left - delta)
    attack_left = maxf(0, attack_left - delta)
    dodge_left = maxf(0, dodge_left - delta)
    dodge_cooldown = maxf(0, dodge_cooldown - delta)
    hurt_left = maxf(0, hurt_left - delta)
    coyote = 0.12 if is_on_floor() else maxf(0, coyote - delta)
    if is_on_floor():
        air_jumps = 1
    jump_buffer = maxf(0, jump_buffer - delta)
    if Input.is_action_just_pressed("jump"):
        jump_buffer = 0.12
    var axis = Input.get_axis("move_left", "move_right")
    if axis != 0 and dodge_left == 0:
        facing_direction = Vector2(signf(axis), 0)
    if jump_buffer > 0 and (coyote > 0 or air_jumps > 0):
        if coyote > 0:
            velocity.y = -560
        else:
            air_jumps -= 1
            velocity.y = -520
        coyote = 0
        jump_buffer = 0
        Audio.play_sfx("jump")
    velocity.y = minf(velocity.y + 1100 * delta, 850)
    if Input.is_action_just_pressed("dodge") and dodge_cooldown == 0:
        Audio.play_sfx("dash")
        dodge_left = 0.18
        dodge_cooldown = 0.95
    velocity.x = facing_direction.x * 650 if dodge_left > 0 else axis * speed * (1.15 if GameManager.boots else 1.0)
    move_and_slide()
    if position.y > 850:
        take_damage(999)
    if Input.is_action_just_pressed("attack") and attack_left == 0:
        Audio.play_sfx("swing")
        attack_left = attack_cooldown
        for body in attack_area.get_overlapping_bodies():
            if body.is_in_group("enemies"):
                body.take_damage(attack_damage + GameManager.bonus_damage)
    if Input.is_action_just_pressed("hammer_throw") and GameManager.hammer_throw_unlocked and not is_instance_valid(active_hammer):
        Audio.play_sfx("throw")
        var hammer = HAMMER.instantiate()
        hammer.player = self
        # Spawn above the floor, in front of the character.
        var launch_position = global_position + Vector2(facing_direction.x * 22.0, -22.0)
        # Throw in the last movement direction, independent of mouse position.
        hammer.direction = facing_direction
        hammer.position = get_tree().current_scene.to_local(launch_position)
        get_tree().current_scene.add_child(hammer)
        active_hammer = hammer
    if Input.is_action_just_pressed("lightning") and GameManager.lightning_unlocked and lightning_left == 0:
        Audio.play_sfx("lightning")
        lightning_left = 5.0
        for enemy in get_tree().get_nodes_in_group("enemies"):
            if global_position.distance_to(enemy.global_position) <= 180:
                enemy.take_damage(75)
    var pose = "idle"
    if dodge_left > 0:
        pose = "dodge"
    elif attack_left > 0:
        pose = "attack"
    elif not is_on_floor():
        pose = "walk_right"
    elif axis != 0:
        pose = "walk_right"
    anim.flip_h = facing_direction.x < 0
    anim.play(pose)
    anim.modulate.a = 0.55 if hurt_left > 0 else 1.0
    var show_effects = attack_left > attack_cooldown - 0.15 or lightning_left > 4.7
    if show_effects != effects_visible:
        effects_visible = show_effects
        queue_redraw()
func take_damage(amount: int):
    if dead or (amount < 999 and (dodge_left > 0 or hurt_left > 0)):
        return
    Audio.play_sfx("hurt")
    hurt_left = 0.65
    health = maxi(0, health - (roundi(amount * 0.8) if GameManager.shield else amount))
    health_changed.emit(health, max_health)
    if health == 0:
        dead = true
        get_tree().call_deferred("reload_current_scene")
func heal(amount: int):
    health = mini(max_health, health + amount)
    health_changed.emit(health, max_health)
func _draw():
    if attack_left > attack_cooldown - 0.15:
        draw_circle(Vector2.ZERO, 55, Color(0.3, 0.8, 1, 0.22))
        draw_arc(Vector2.ZERO, 55, 0, TAU, 48, Color.SKY_BLUE, 3)

    if lightning_left > 4.7:
        draw_circle(Vector2.ZERO, 180, Color(0.4, 0.7, 1, 0.18))
        draw_arc(Vector2.ZERO, 180, 0, TAU, 64, Color.WHITE, 4)
