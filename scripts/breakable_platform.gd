extends StaticBody2D
var size := Vector2(160,24)
var health := 2
var broken := false
var tint := Color("82736a")
var age := 0.0
var debris: Array[Vector2] = []
func _ready():
    collision_layer = 4
    collision_mask = 0
    add_to_group("breakable_platforms")
    var cs := CollisionShape2D.new()
    cs.name = "CollisionShape2D"
    var shape := RectangleShape2D.new()
    shape.size = size
    cs.shape = shape
    cs.one_way_collision = true
    add_child(cs)
    set_process(false)
func damage_platform(amount: int):
    if broken:
        return
    health = maxi(0, health-amount)
    if health == 0:
        broken = true
        $CollisionShape2D.set_deferred("disabled", true)
        age = 0.0
        debris.clear()
        for i in range(12):
            debris.append(Vector2(randf_range(-120,120),randf_range(-180,-50)))
        set_process(true)
    queue_redraw()
func restore():
    health = 2
    broken = false
    $CollisionShape2D.set_deferred("disabled", false)
    set_process(false)
    queue_redraw()
func _process(delta: float):
    age += delta
    queue_redraw()
    if age > 1.2:
        set_process(false)
func _draw():
    if broken:
        for i in range(debris.size()):
            var p := Vector2((float(i)/12.0-0.5)*size.x,0)+debris[i]*age+Vector2(0,360*age*age)
            draw_rect(Rect2(p,Vector2(10,8)),Color(tint,clampf(1.2-age,0,1)))
        return
    draw_rect(Rect2(-size/2,size),tint.darkened(0.25))
    draw_line(Vector2(-size.x/2,-size.y/2),Vector2(size.x/2,-size.y/2),tint.lightened(0.4),3)
    for i in range(3 if health == 1 else 1):
        var x := (i-1)*size.x/4
        draw_polyline(PackedVector2Array([Vector2(x,-12),Vector2(x+8,-3),Vector2(x-3,4),Vector2(x+5,12)]),Color("30252a"),3 if health == 1 else 1)
