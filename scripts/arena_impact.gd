extends Node2D
var tint := Color.ORANGE
var age := 0.0
var strength := 1.0
var pieces: Array[Vector2] = []
var camera: Camera2D
var original_offset := Vector2.ZERO
func _ready():
    z_index = 5
    add_to_group("boss_shots")
    for i in range(18):
        pieces.append(Vector2(randf_range(-180,180),randf_range(-260,-65))*strength)
    camera = get_viewport().get_camera_2d()
    if is_instance_valid(camera):
        original_offset = camera.offset
func _process(delta: float):
    age += delta
    if is_instance_valid(camera) and age < 0.23:
        camera.offset = original_offset + Vector2(sin(age*95),cos(age*77))*5.0*strength*(1.0-age/0.23)
    elif is_instance_valid(camera) and age-delta < 0.23:
        camera.offset = original_offset
    if age > 5.0:
        queue_free()
    queue_redraw()
func _exit_tree():
    if is_instance_valid(camera) and age < 0.23:
        camera.offset = original_offset
func _draw():
    var fade := clampf((5.0-age)/1.5,0,1)
    for side in [-1.0,1.0]:
        var p := Vector2.ZERO
        for i in range(5):
            var q := Vector2(side*(i+1)*19*strength, 4.0+sin(i*2.4)*6.0)
            draw_line(p,q,Color(0.08,0.06,0.09,fade),5,true)
            draw_line(p,q,Color(tint,fade*0.7),1.5,true)
            p=q
    if age < 0.65:
        draw_arc(Vector2.ZERO, 8+age*210*strength, PI,TAU,32,Color(tint,1-age/0.65),3,true)
    for v in pieces:
        var p := v*age+Vector2(0,380*age*age)
        if p.y < 4:
            draw_circle(p,3.0*strength,Color(tint,clampf(1-age,0,1)))
