extends CanvasLayer
signal finished
var chapter: int = 1
var victory: bool = false
func _ready():
    layer = 90
    var panel := ColorRect.new()
    panel.color = Color("080d18")
    add_child(panel)
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    panel.mouse_filter = Control.MOUSE_FILTER_STOP
    var label := Label.new()
    label.text = "BOSS DEFEATED" if victory else ["CHAPTER I\nFallen City", "CHAPTER II\nMechanical Factory\nThunder Strike unlocked", "CHAPTER III\nDark Fortress"][chapter-1]
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", 36)
    label.add_theme_color_override("font_color", Color("e9c47a"))
    panel.add_child(label)
    label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    if not victory:
        get_tree().paused = true
    process_mode = Node.PROCESS_MODE_ALWAYS
    var tween := create_tween()
    if victory:
        panel.modulate.a = 0.0
        tween.tween_property(panel, "modulate:a", 1.0, 0.6)
        tween.tween_interval(1.4)
    else:
        tween.tween_interval(1.6)
        tween.tween_property(panel, "modulate:a", 0.0, 0.65)
    await tween.finished
    if not victory:
        get_tree().paused = false
    finished.emit()
    queue_free()
