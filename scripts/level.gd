extends Node2D
const ENEMY = preload("res://scenes/enemies/Enemy.tscn")
const ITEM = preload("res://scenes/items/Item.tscn")
const BOSSES = [preload("res://scenes/bosses/IronCrusher.tscn"), preload("res://scenes/bosses/MechaTitan.tscn"), preload("res://scenes/bosses/DarkOverlord.tscn")]
const TITLES = ["City Under Attack", "Abandoned Factory", "Villain's Fortress"]
const BOSS_NAMES = ["Iron Crusher", "Mecha Titan", "Dark Overlord"]
@export_range(1,3) var level_number := 1
var remaining := 0
var boss: Node2D
var cleared := false
var terrain: Array[Rect2] = []
var tile: Texture2D
@onready var player = $Player
func _ready():
    Audio.play_music(["city", "factory", "fortress"][level_number-1])
    GameManager.current_level = level_number
    GameManager.hammer_throw_unlocked = level_number >= 2
    GameManager.lightning_unlocked = level_number >= 3
    tile = load("res://assets/" + ["city", "factory", "fortress"][level_number-1] + "_tiles.png")
    terrain.append(Rect2(0,540,3600,120))
    terrain.append(Rect2(-32,0,32,660))
    terrain.append(Rect2(3600,0,32,660))
    for i in range(6):
        terrain.append(Rect2(350+i*450,440-(i%2)*20,180,24))
        terrain.append(Rect2(530+i*450,340,120,24))
    for r in terrain:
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
    player.add_child(camera)
    remaining = [5,8,12][level_number-1]
    for i in range(remaining):
        var enemy = ENEMY.instantiate()
        enemy.position = Vector2(400 + i * 2600.0 / remaining, 500)
        enemy.max_health = 40 + level_number * 10
        enemy.damage = 5 + level_number * 2
        enemy.variant = i % 4
        enemy.defeated.connect(mob_defeated.bind(enemy))
        add_child(enemy)
    for i in range(6):
        spawn_item(Vector2(440+i*450,415-(i%2)*20), 1 if i == 2 else 4)
        spawn_item(Vector2(650+i*450,510),0)
    spawn_item(Vector2(580,310),2 if level_number == 1 else 3)
    $HUD/Info.add_theme_font_size_override("font_size",22)
    $HUD/Status.add_theme_font_size_override("font_size",18)
    queue_redraw()
func spawn_item(pos: Vector2, kind: int):
    var item = ITEM.instantiate()
    item.position = pos
    item.kind = kind
    add_child(item)
func mob_defeated(enemy):
    remaining -= 1
    call_deferred("spawn_item", Vector2(enemy.position.x,510), 4)
    if remaining == 0:
        call_deferred("spawn_boss")
func spawn_boss():
    if player.dead:
        return
    Audio.play_music("boss_battle")
    Audio.play_sfx("boss")
    player.heal(100)
    boss = BOSSES[level_number-1].instantiate()
    boss.position = Vector2(3350,470)
    boss.defeated.connect(boss_defeated)
    add_child(boss)
func boss_defeated():
    if not cleared and not player.dead:
        Audio.play_sfx("victory")
        cleared = true
        GameManager.next_level()
func _process(_delta):
    $HUD/Info.text = "CHAPTER %d  /  %s     |     HP %d/%d     GOLD %d" % [level_number,TITLES[level_number-1],player.health,player.max_health,GameManager.gold]
    $HUD/Health.value = player.health
    $HUD/Status.text = "Defeat enemies: %d remaining" % remaining if remaining > 0 else "Boss ahead — travel right!"
    if is_instance_valid(boss):
        $HUD/Status.text = "%s  |  %d/%d HP" % [BOSS_NAMES[level_number-1],boss.health,boss.max_health]
    $HUD/Controls.text = "A/D Move   SPACE Double jump   LMB Attack   SHIFT Dash   Q %s   E %s   R Retry" % ["Throw" if GameManager.hammer_throw_unlocked else "Locked", "Lightning" if GameManager.lightning_unlocked else "Locked"]
func _unhandled_key_input(event):
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
        get_tree().call_deferred("reload_current_scene")
func _draw():
    var sky = [Color("253d60"),Color("202b38"),Color("29203e")][level_number-1]
    var stone = [Color("8d8273"),Color("596675"),Color("665178")][level_number-1]
    draw_rect(Rect2(0,0,3600,648),sky)
    draw_circle(Vector2(780,180),85,sky.lightened(0.38))
    for i in range(32):
        var x = i*120.0
        var h = 110.0 + (i*73)%230
        var r = Rect2(x,540-h,100,h)
        draw_rect(r,sky.darkened(0.35))
        if level_number != 2:
            draw_colored_polygon(PackedVector2Array([Vector2(x-8,540-h),Vector2(x+50,500-h),Vector2(x+108,540-h)]),sky.darkened(0.48))
        for j in range(3):
            draw_rect(Rect2(x+22,555-h+j*35,12,19),sky.lightened(0.22))
            draw_rect(Rect2(x+65,555-h+j*35,12,19),sky.lightened(0.22))
    for r in terrain:
        draw_rect(r,stone.darkened(0.25))
        if tile != null:
            for x in range(int(r.position.x),int(r.end.x),32):
                var w = minf(32,r.end.x-x)
                draw_texture_rect_region(tile,Rect2(x,r.position.y,w,minf(24,r.size.y)),Rect2(0,0,32,32))
        draw_line(r.position,Vector2(r.end.x,r.position.y),stone.lightened(0.4),3)
        for x in range(int(r.position.x),int(r.end.x),48):
            draw_line(Vector2(x,r.position.y+24),Vector2(x,r.end.y),stone.darkened(0.45),1)
    draw_string(ThemeDB.fallback_font,Vector2(3230,460),"BOSS GATE",HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color.GOLD)
