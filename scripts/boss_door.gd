extends Node2D
var unlocked := false
var opening := false
var progress := 0.0
func _process(delta: float):
    if opening:
        progress = minf(1.0, progress + delta / 0.8)
    queue_redraw()
func _draw():
    var glow := Color("e9c47a") if unlocked else Color("7d8494")
    draw_rect(Rect2(-65,-174,130,174), Color("292533"))
    draw_rect(Rect2(-51,-154,102,154), Color("080d18"))
    draw_arc(Vector2(0,-120), 57, PI, TAU, 32, glow, 5, true)
    for side in [-1,1]:
        var x: float = -48.0 if side == -1 else 0.0
        var width: float = 48.0 * (1.0-progress)
        if side == 1:
            x = 48.0-width
        draw_rect(Rect2(x,-150,width,150),Color("514657"))
        draw_rect(Rect2(x,-150,width,150),glow,false,2)
    var caption := "ENTER" if unlocked else "SEALED"
    draw_string(ThemeDB.fallback_font,Vector2(-65,-190),caption,HORIZONTAL_ALIGNMENT_CENTER,130,16,glow)
