extends Node2D
var radius: float = 14.0
var elapsed: float = 0.0
func _ready():
    z_index = 0
func _physics_process(delta: float):
    elapsed += delta
    if elapsed < 0.05:
        return
    elapsed = 0.0
    var query = PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 240), 4)
    var hit = get_world_2d().direct_space_state.intersect_ray(query)
    visible = not hit.is_empty()
    if visible:
        var point: Vector2 = hit["position"]
        var distance: float = maxf(0.0, point.y - global_position.y)
        $Blob.position.y = distance + 2.0
        $Blob.scale = Vector2(radius / 16.0, 1.0) * lerpf(1.0, 0.45, clampf(distance / 240.0, 0.0, 1.0))
        $Blob.modulate.a = lerpf(0.65, 0.12, clampf(distance / 240.0, 0.0, 1.0))
func setup():
    var blob = Polygon2D.new()
    blob.name = "Blob"
    var points = PackedVector2Array()
    for i in range(24):
        var angle: float = TAU * i / 24.0
        points.append(Vector2(cos(angle) * 18.0, sin(angle) * 5.0))
    blob.polygon = points
    blob.color = Color(0.015, 0.02, 0.04)
    add_child(blob)
