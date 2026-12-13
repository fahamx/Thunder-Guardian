extends CanvasLayer
var level: Node2D
var surface: Control
func build(world):
    level = world
    for child in get_children():
        child.hide()
    surface = Control.new()
    surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(surface)
    surface.draw.connect(paint)
var refresh_left := 0.0
func _process(delta):
    refresh_left -= delta
    if refresh_left <= 0 and is_instance_valid(surface):
        refresh_left = 0.1
        surface.queue_redraw()
func label_at(pos: Vector2, value: String, size: int, tint: Color = Color.WHITE):
    surface.draw_string(ThemeDB.fallback_font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint)
func panel(rect: Rect2):
    surface.draw_rect(rect, Color("101d30"))
    surface.draw_rect(rect, Color("425d79"), false, 1)
func bar(rect: Rect2, fraction: float, tint: Color):
    surface.draw_rect(rect, Color("28364a"))
    surface.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(fraction,0,1),rect.size.y)), tint)
func paint():
    if not is_instance_valid(level):
        return
    var p = level.player
    var gold = Color("f2c66d")
    var muted = Color("a9bdd4")
    panel(Rect2(16,12,310,84))
    label_at(Vector2(30,35), "GUARDIAN  /  VITALITY", 16, muted)
    bar(Rect2(30,44,280,17),float(p.health)/p.max_health,Color("e65c69"))
    label_at(Vector2(30,82), "%d / %d HP" % [p.health,p.max_health],16)
    label_at(Vector2(190,82), "GOLD  %d" % GameManager.gold,16,gold)
    panel(Rect2(340,12,470,84))
    label_at(Vector2(356,35), "CHAPTER  0%d  /  03" % level.level_number,15,gold)
    label_at(Vector2(356,59), level.TITLES[level.level_number-1],23)
    label_at(Vector2(356,82), "Enemies remaining: %d" % level.remaining if level.remaining > 0 else "Boss gate open — head right",15,muted)
    panel(Rect2(824,12,312,84))
    label_at(Vector2(838,35), "ABILITIES",15,muted)
    label_at(Vector2(838,57), Settings.key_name("dodge") + " Dash" if p.dodge_cooldown <= 0 else Settings.key_name("dodge") + " %.1fs" % p.dodge_cooldown,15)
    label_at(Vector2(980,57), (Settings.key_name("hammer_throw") + " Ready" if p.hammer_available() else "Hammer away") if GameManager.hammer_throw_unlocked else Settings.key_name("hammer_throw") + " Locked",15,Color.WHITE if GameManager.hammer_throw_unlocked else muted)
    label_at(Vector2(838,80), (Settings.key_name("lightning") + " Lightning" if p.lightning_left <= 0 else Settings.key_name("lightning") + " %.1fs" % p.lightning_left) if GameManager.lightning_unlocked else Settings.key_name("lightning") + " Locked",15)
    label_at(Vector2(980,80), "Jump + jump",15,muted)
    panel(Rect2(16,106,270,48))
    label_at(Vector2(28,125), "THUNDER RAGE %.1fs" % p.rage_left if p.rage_left > 0.0 else "RAGE %d%%  |  COMBO %d" % [int(p.rage), p.combo_step],14,gold)
    bar(Rect2(28,133,246,10), p.rage_left / 10.0 if p.rage_left > 0.0 else p.rage / 100.0,gold)
    if is_instance_valid(level.boss):
        var b = level.boss
        panel(Rect2(306,106,540,65))
        label_at(Vector2(320,129), level.BOSS_NAMES[level.level_number-1] + ("  /  ENRAGED" if b.enraged else ""),18,gold)
        bar(Rect2(320,139,512,15),float(b.health)/b.max_health,Color("b64c82"))
        label_at(Vector2(700,129), "%d / %d" % [b.health,b.max_health],14)
    panel(Rect2(16,610,1120,28))
    label_at(Vector2(30,630), "%s/%s Move   %s Jump   %s Attack   %s Retry   ESC Settings" % [Settings.key_name("move_left"), Settings.key_name("move_right"), Settings.key_name("jump"), Settings.key_name("attack"), Settings.key_name("retry")],15,muted)
