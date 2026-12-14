extends Node2D
const ENEMY = preload("res://scenes/enemies/Enemy.tscn")
const ITEM = preload("res://scenes/items/Item.tscn")
const BOSSES = [preload("res://scenes/bosses/IronCrusher.tscn"), preload("res://scenes/bosses/MechaTitan.tscn"), preload("res://scenes/bosses/DarkOverlord.tscn")]
const TITLES = ["City Under Attack", "Abandoned Factory", "Villain's Fortress"]
const BOSS_NAMES = ["Iron Crusher", "Mecha Titan", "Dark Overlord"]
@export_range(1,3) var level_number := 1
@export var boss_room := false
var entering := false
var door: Node2D
var remaining := 0
var boss: Node2D
var cleared := false
var arena_active := false
var arena_gate: StaticBody2D
var terrain: Array[Rect2] = []
var tile: Texture2D
var backdrop: Texture2D
var pits: Array[Rect2] = []
var checkpoint := Vector2(120,490)
var world_time := 0.0
var map_seed: int
var rng := RandomNumberGenerator.new()
var platforms: Array[Rect2] = []
@onready var player = $Player
func _ready():
    Audio.play_music(["city", "factory", "fortress"][level_number-1])
    GameManager.current_level = level_number
    GameManager.hammer_throw_unlocked = level_number >= 2
    GameManager.lightning_unlocked = level_number >= 2
    tile = load("res://assets/" + ["city", "factory", "fortress"][level_number-1] + "_tiles.png")
    backdrop = load("res://assets/" + ["city", "factory", "fortress"][level_number-1] + "_backdrop.jpg")
    if boss_room:
        setup_boss_room()
        return
    rng.randomize()
    map_seed = rng.seed
    print("Level seed: ", map_seed)
    var cursor := 0.0
    for i in range(level_number + 1):
        var x := 650.0 + i * 520.0 + rng.randf_range(-65.0, 65.0)
        var width := rng.randf_range(85.0, 105.0 + level_number * 15.0)
        terrain.append(Rect2(cursor,540,x-cursor,120))
        pits.append(Rect2(x,540,width,120))
        cursor = x + width
    terrain.append(Rect2(cursor,540,3600-cursor,120))
    terrain.append(Rect2(-32,0,32,660))
    terrain.append(Rect2(3600,0,32,660))
    for i in range(6):
        var x: float = 320.0 + i * 420.0 + rng.randf_range(-65.0, 65.0)
        var y: float = rng.randf_range(405.0, 455.0)
        platforms.append(Rect2(x,y,rng.randf_range(145.0,200.0),24))
        platforms.append(Rect2(x+145.0,y-rng.randf_range(80.0,105.0),120,24))
    terrain.append_array(platforms)
    for r in terrain:
        if r.size.y == 24 and platforms.find(r) % 2 == 0:
            add_breakable(r)
            continue
        var wall = StaticBody2D.new()
        wall.collision_layer = 4
        wall.collision_mask = 0
        var shape = CollisionShape2D.new()
        var rect = RectangleShape2D.new()
        rect.size = r.size
        shape.shape = rect
        shape.one_way_collision = r.size.y == 24
        wall.position = r.get_center()
        wall.add_child(shape)
        add_child(wall)
    player.position = Vector2(120,490)
    var camera = Camera2D.new()
    camera.limit_left = 0
    camera.limit_right = 3600
    camera.limit_top = 0
    camera.limit_bottom = 648
    camera.position_smoothing_enabled = true
    camera.position_smoothing_speed = 7
    camera.drag_horizontal_enabled = true
    camera.drag_left_margin = 0.12
    camera.drag_right_margin = 0.12
    player.add_child(camera)
    remaining = [5,8,12][level_number-1]
    for i in range(remaining):
        var enemy = ENEMY.instantiate()
        enemy.position = Vector2(safe_x(400 + i * 2500.0 / remaining + rng.randf_range(-65.0,65.0)), 500)
        enemy.max_health = [60, 105, 165][level_number-1]
        enemy.damage = [8, 13, 19][level_number-1]
        enemy.speed = [90.0, 112.0, 135.0][level_number-1]
        enemy.attack_interval = [1.15, 0.95, 0.8][level_number-1]
        enemy.variant = rng.randi_range(0, mini(3, level_number + 1))
        enemy.defeated.connect(mob_defeated.bind(enemy))
        add_child(enemy)
    for i in range(6):
        spawn_item(platforms[i*2].get_center() - Vector2(0,35), 1 if i == 2 else 4)
        spawn_item(Vector2(safe_x(650+i*450+rng.randf_range(-55.0,55.0)),510),0)
    spawn_item(platforms[1].get_center() - Vector2(0,35),2 if level_number == 1 else 3)
    for i in range(level_number + 2):
        var trap = preload("res://scripts/trap.gd").new()
        trap.position = Vector2(safe_x(560 + i * 510 + rng.randf_range(-75.0,75.0)), 540)
        trap.kind = level_number - 1
        trap.phase = i * 0.73
        add_child(trap)
    var motes = CPUParticles2D.new()
    motes.position = Vector2(1800,280)
    motes.amount = 75
    motes.lifetime = 8.0
    motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
    motes.emission_rect_extents = Vector2(1800,240)
    motes.direction = Vector2(0,-1)
    motes.gravity = Vector2(0,-4)
    motes.initial_velocity_min = 8
    motes.initial_velocity_max = 22
    motes.scale_amount_min = 1
    motes.scale_amount_max = 3
    motes.color = [Color(0.8,0.9,1,0.4),Color(1,0.6,0.25,0.5),Color(0.7,0.4,1,0.5)][level_number-1]
    add_child(motes)
    door = preload("res://scripts/boss_door.gd").new()
    door.position = Vector2(3440,540)
    add_child(door)
    $HUD.build(self)
    var intro = preload("res://scripts/chapter_intro.gd").new()
    intro.chapter = level_number
    add_child(intro)
    queue_redraw()
func safe_x(x: float) -> float:
    if boss_room:
        return clampf(x, 85.0, 1067.0)
    var result: float = clampf(x, 80.0, 3500.0)
    for pit in pits:
        if result > pit.position.x - 65 and result < pit.end.x + 65:
            result = pit.end.x + 75
    return clampf(result, 80.0, 3500.0)
func _physics_process(delta):
    world_time += delta
    if player.dead:
        return
    if not boss_room and is_instance_valid(door):
        door.unlocked = remaining == 0
        if remaining == 0 and not entering and absf(player.position.x-door.position.x) < 55 and absf(player.position.y-510) < 65:
            enter_door()
    if player.is_on_floor() and absf(player.position.y - 526) < 5:
        var safe := true
        for pit in pits:
            if player.position.x > pit.position.x - 65 and player.position.x < pit.end.x + 65:
                safe = false
        for trap in get_tree().get_nodes_in_group("world_traps"):
            if absf(trap.position.x - player.position.x) < 65:
                safe = false
        if safe:
            checkpoint = Vector2(player.position.x, 490)
    if player.position.y > 700:
        player.recover_from_pit(checkpoint)
func spawn_item(pos: Vector2, kind: int):
    var item = ITEM.instantiate()
    item.position = pos
    item.kind = kind
    add_child(item)
func mob_defeated(enemy):
    remaining -= 1
    call_deferred("spawn_item", Vector2(safe_x(enemy.position.x),510), 4)
    if remaining == 0:
        queue_redraw()
func enter_door():
    entering = true
    player.set_physics_process(false)
    door.opening = true
    await get_tree().create_timer(0.8).timeout
    var overlay := CanvasLayer.new()
    overlay.layer = 100
    add_child(overlay)
    var fade := ColorRect.new()
    fade.color = Color.BLACK
    overlay.add_child(fade)
    fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fade.modulate.a = 0.0
    var tween := create_tween()
    tween.tween_property(fade, "modulate:a", 1.0, 0.45)
    await tween.finished
    GameManager.arena_soul = player.soul
    GameManager.arena_rage = player.rage
    get_tree().change_scene_to_file("res://scenes/levels/BossArena%d.tscn" % level_number)
func setup_boss_room():
    arena_active = true
    terrain = [Rect2(0,540,1152,120), Rect2(-32,-200,32,860), Rect2(1152,-200,32,860)]
    terrain.append(Rect2(220,420,180,24))
    terrain.append(Rect2(750,420,180,24))
    terrain.append(Rect2(480,345,150,24))
    for r in terrain:
        if r.size.y == 24:
            add_breakable(r)
            continue
        var wall := StaticBody2D.new()
        wall.collision_layer = 4
        wall.collision_mask = 0
        wall.position = r.get_center()
        var cs := CollisionShape2D.new()
        var rs := RectangleShape2D.new()
        rs.size = r.size
        cs.shape = rs
        cs.one_way_collision = r.size.y == 24
        wall.add_child(cs)
        add_child(wall)
    player.position = Vector2(180,490)
    player.soul = GameManager.arena_soul
    player.rage = GameManager.arena_rage
    checkpoint = player.position
    var camera := Camera2D.new()
    camera.limit_left = 0
    camera.limit_right = 1152
    camera.limit_top = 0
    camera.limit_bottom = 648
    player.add_child(camera)
    $HUD.build(self)
    spawn_boss()
    queue_redraw()
func retry_boss():
    if cleared or not arena_active:
        get_tree().reload_current_scene()
        return
    for platform in get_tree().get_nodes_in_group("breakable_platforms"):
        platform.restore()
    if is_instance_valid(boss):
        boss.dead = true
        boss.remove_from_group("enemies")
        boss.queue_free()
    for hazard in get_tree().get_nodes_in_group("boss_hazards"):
        hazard.queue_free()
    for shot in get_tree().get_nodes_in_group("boss_shots"):
        shot.queue_free()
    if is_instance_valid(player.active_hammer):
        player.active_hammer.queue_free()
        player.active_hammer = null
    player.position = Vector2(180,490)
    player.velocity = Vector2.ZERO
    player.dead = false
    player.hurt_left = 1.0
    player.hit_stun = 0.0
    player.dodge_left = 0.0
    player.attack_left = 0.0
    player.lightning_left = 0.0
    player.soul = 0
    player.rage = 0.0
    player.rage_left = 0.0
    player.heal(player.max_health)
    spawn_boss()
func spawn_boss():
    if player.dead:
        return
    Audio.play_music("boss_battle")
    Audio.play_sfx("boss")
    player.heal(100)
    boss = BOSSES[level_number-1].instantiate()
    boss.position = Vector2(850,501)
    boss.arena_min = 85.0
    boss.arena_max = 1067.0
    boss.body_radius *= 1.5
    var collision = boss.get_node("CollisionShape2D")
    collision.shape = collision.shape.duplicate()
    collision.shape.radius *= 1.5
    boss.defeated.connect(boss_defeated)
    add_child(boss)
func boss_defeated():
    if not cleared and not player.dead:
        Audio.play_sfx("victory")
        cleared = true
        if is_instance_valid(arena_gate):
            arena_gate.queue_free()
        for shot in get_tree().get_nodes_in_group("boss_shots"):
            shot.queue_free()
        for hazard in get_tree().get_nodes_in_group("boss_hazards"):
            hazard.queue_free()
        queue_redraw()
        player.set_physics_process(false)
        var outro = preload("res://scripts/chapter_intro.gd").new()
        outro.chapter = level_number
        outro.victory = true
        add_child(outro)
        await outro.finished
        GameManager.next_level()
func _unhandled_input(event):
    if event.is_action_pressed("retry") and not event.is_echo():
        if arena_active and not cleared:
            call_deferred("retry_boss")
        else:
            get_tree().call_deferred("reload_current_scene")
func _draw():
    var sky = [Color("253d60"),Color("202b38"),Color("29203e")][level_number-1]
    var stone = [Color("8d8273"),Color("596675"),Color("665178")][level_number-1]
    draw_texture_rect(backdrop, Rect2(0,0,1152 if boss_room else 3600,648), false)
    for pit in pits:
        draw_rect(pit, Color("10111e"))
        for i in range(int(pit.position.x), int(pit.end.x), 18):
            draw_colored_polygon(PackedVector2Array([Vector2(i,648),Vector2(i+9,608),Vector2(i+18,648)]),Color("b56b52"))
    for r in terrain:
        if r in breakable_rects:
            continue
        draw_rect(r,stone.darkened(0.25))
        if tile != null:
            for x in range(int(r.position.x),int(r.end.x),32):
                var w = minf(32,r.end.x-x)
                draw_texture_rect_region(tile,Rect2(x,r.position.y,w,minf(24,r.size.y)),Rect2(0,0,32,32))
        draw_line(r.position,Vector2(r.end.x,r.position.y),stone.lightened(0.4),3)
        if r.size.y <= 24:
            continue
        for x in range(int(r.position.x),int(r.end.x),48):
            draw_line(Vector2(x,r.position.y+24),Vector2(x,r.end.y),stone.darkened(0.45),1)

var breakable_rects: Array[Rect2] = []
func add_breakable(r: Rect2):
    breakable_rects.append(r)
    var platform = preload("res://scripts/breakable_platform.gd").new()
    platform.size = r.size
    platform.position = r.get_center()
    platform.tint = [Color("8d8273"),Color("596675"),Color("665178")][level_number-1]
    add_child(platform)
