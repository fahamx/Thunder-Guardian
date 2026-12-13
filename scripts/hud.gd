extends CanvasLayer
var level: Node2D
var surface: Control
var shown_health: float = -1.0
var refresh_left := 0.0
var settings_button: Button
func build(world):
    level = world
    for child in get_children():
        child.hide()
    surface = Control.new()
    surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(surface)
    surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    surface.draw.connect(paint)
    settings_button = Button.new()
    settings_button.text = "⚙"
    settings_button.tooltip_text = "Settings (Esc)"
    settings_button.focus_mode = Control.FOCUS_NONE
    settings_button.add_theme_font_size_override("font_size", 22)
    surface.add_child(settings_button)
    settings_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    settings_button.offset_left = -58
    settings_button.offset_right = -16
    settings_button.offset_top = 16
    settings_button.offset_bottom = 54
    settings_button.pressed.connect(Settings.open)
func _process(delta):
    if is_instance_valid(level) and is_instance_valid(level.player):
        if shown_health < 0.0:
            shown_health = level.player.health
        shown_health = move_toward(shown_health, float(level.player.health), delta * 75.0)
    refresh_left -= delta
    if refresh_left <= 0 and is_instance_valid(surface):
        refresh_left = 0.05
        surface.queue_redraw()
func label_at(pos: Vector2, value: String, size: int, tint: Color = Color.WHITE, width: float = -1.0, alignment: int = HORIZONTAL_ALIGNMENT_LEFT):
    surface.draw_string(ThemeDB.fallback_font, pos, value, alignment, width, size, tint)
func bar(rect: Rect2, fraction: float, tint: Color):
    surface.draw_rect(rect, Color(0.04,0.07,0.12,0.85))
    surface.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(fraction,0,1),rect.size.y)), tint)
func ability(pos: Vector2, action: String, name: String, glyph: String, ready: bool, cooldown: float = 0.0, duration: float = 1.0):
    var tint := Color("e9d8a9") if ready else Color("8491a3")
    var rect := Rect2(pos, Vector2(132,48))
    surface.draw_style_box(make_panel(), rect)
    label_at(pos + Vector2(9,30), glyph, 22, tint)
    label_at(pos + Vector2(42,19), name, 13, tint)
    var key: String = Settings.key_name(action).get_slice("/",0)
    label_at(pos + Vector2(42,36), "%.1fs" % cooldown if cooldown > 0.0 else key, 12, Color("b6c7da"))
    if cooldown > 0.0:
        bar(Rect2(pos + Vector2(5,44),Vector2(122,2)),1.0-cooldown/maxf(duration,0.01),Color("72c9ee"))
func make_panel() -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.04,0.07,0.12,0.78)
    style.set_corner_radius_all(7)
    return style
func paint():
    if not is_instance_valid(level) or not is_instance_valid(level.player):
        return
    var p = level.player
    var w: float = surface.size.x
    var h: float = surface.size.y
    var gold := Color("e9c47a")
    var center := Vector2(46,46)
    surface.draw_circle(center, 29, Color("23364c"))
    surface.draw_arc(center, 25, -PI/2, -PI/2 + TAU * float(p.soul)/99.0, 48, Color("80ddff"), 6, true)
    label_at(Vector2(17,51), str(p.soul), 16, Color("bceeff"), 58, HORIZONTAL_ALIGNMENT_CENTER)
    for i in range(5):
        var pos := Vector2(90 + i*28, 24)
        var fraction: float = clampf(float(p.health)*5.0/float(p.max_health)-i,0.0,1.0)
        surface.draw_rect(Rect2(pos,Vector2(23,22)),Color("293647"))
        surface.draw_rect(Rect2(pos+Vector2(2,2),Vector2(19*fraction,18)),Color("e4e9ef"))
    bar(Rect2(90,54,135,4),p.rage_left/10.0 if p.rage_left > 0.0 else p.rage/100.0,gold)
    if p.focus_progress > 0.0:
        bar(Rect2(90,64,135,4),p.focus_progress/1.2,Color("80ddff"))
    var x: float = w-148.0
    var y: float = h*0.5-85.0
    ability(Vector2(x,y),"attack","Attack","✦",p.hammer_available() and p.attack_left <= 0.0,p.attack_left,p.attack_cooldown)
    y += 54.0
    ability(Vector2(x,y),"dodge","Dash","»",p.dodge_cooldown <= 0.0,p.dodge_cooldown,0.95)
    if GameManager.hammer_throw_unlocked:
        y += 54.0
        ability(Vector2(x,y),"hammer_throw","Throw" if p.hammer_available() else "Returning","↗",p.hammer_available())
    y += 54.0
    ability(Vector2(x,y),"lightning","Spark · 33" if GameManager.current_level == 1 else "Thunder · 33","ϟ",p.soul >= 33 and p.lightning_left <= 0.0,p.lightning_left,5.0)
    y += 54.0
    ability(Vector2(x,y),"focus_heal","Heal · 33","+",p.soul >= 33 and p.health < p.max_health)
    if is_instance_valid(level.boss):
        var b = level.boss
        var bw: float = minf(400.0,w*0.35)
        var bx: float = (w-bw)*0.5
        label_at(Vector2(bx,23),level.BOSS_NAMES[level.level_number-1],16,gold,bw,HORIZONTAL_ALIGNMENT_CENTER)
        bar(Rect2(bx,32,bw,10),float(b.health)/maxf(float(b.max_health),1.0),Color("b64c82"))
        if b.state in ["recover","stagger"]:
            label_at(Vector2(bx,59),"Vulnerable",12,gold,bw,HORIZONTAL_ALIGNMENT_CENTER)
    elif level.remaining == 0 and not level.cleared:
        label_at(Vector2(w*0.5-100,h-22),"Boss gate open  →",14,gold,200,HORIZONTAL_ALIGNMENT_CENTER)
