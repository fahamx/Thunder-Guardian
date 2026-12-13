extends Control
func _ready():
    Audio.play_music("menu")
    var bg = ColorRect.new()
    bg.color = Color("14243b")
    bg.size = Vector2(1152,648)
    add_child(bg)
    var hero = Sprite2D.new()
    hero.texture = preload("res://assets/player_idle.png")
    hero.region_enabled = true
    hero.region_rect = Rect2(0,0,58,49)
    hero.position = Vector2(830,320)
    hero.scale = Vector2(6,6)
    hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    add_child(hero)
    var box = VBoxContainer.new()
    box.position = Vector2(90,160)
    box.custom_minimum_size.x = 520
    box.add_theme_constant_override("separation",22)
    add_child(box)
    var title = Label.new()
    title.text = "THUNDER GUARDIAN"
    title.add_theme_font_size_override("font_size",40)
    box.add_child(title)
    var sub = Label.new()
    sub.text = "STORMBOUND  /  Three chapters. One guardian."
    box.add_child(sub)
    var start = Button.new()
    start.text = "Start campaign"
    start.custom_minimum_size.y = 55
    box.add_child(start)
    start.pressed.connect(GameManager.restart_game)
    var settings = Button.new()
    settings.text = "Settings"
    box.add_child(settings)
    settings.pressed.connect(Settings.open)
    var quit = Button.new()
    quit.text = "Quit"
    box.add_child(quit)
    quit.pressed.connect(get_tree().quit)
    start.grab_focus()
