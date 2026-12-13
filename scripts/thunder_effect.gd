extends Node2D
const DURATION: float = 0.42
var age: float = 0.0
var targets: Array[Vector2] = []
var bolts: Array[PackedVector2Array] = []
var rng := RandomNumberGenerator.new()
var flash: ColorRect
func _ready() -> void:
    z_index = 20
    rng.randomize()
    var overlay := CanvasLayer.new()
    overlay.layer = 0
    add_child(overlay)
    flash = ColorRect.new()
    flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay.add_child(flash)
    flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    flash.color = Color(0.65, 0.85, 1.0, 0.16)
    rebuild()
func rebuild() -> void:
    bolts.clear()
    for point in targets:
        var path := PackedVector2Array()
        for i in range(9):
            var t: float = float(i) / 8.0
            var jitter: float = rng.randf_range(-25.0, 25.0) if i > 0 and i < 8 else 0.0
            path.append(point + Vector2(jitter, -460.0 * (1.0 - t)))
        bolts.append(path)
        for i in [2, 4, 6]:
            var start: Vector2 = path[i]
            var end: Vector2 = start + Vector2(rng.randf_range(-65.0, 65.0), rng.randf_range(35.0, 85.0))
            bolts.append(PackedVector2Array([start, start.lerp(end, 0.5) + Vector2(12, -8), end]))
func _process(delta: float) -> void:
    var old_tick: int = int(age * 30.0)
    age += delta
    if age >= DURATION:
        queue_free()
        return
    if int(age * 30.0) != old_tick and age < 0.22:
        rebuild()
    flash.color.a = maxf(0.0, 0.16 * (1.0 - age / 0.12))
    queue_redraw()
func _draw() -> void:
    var fade: float = maxf(0.0, 1.0 - age / DURATION)
    for path in bolts:
        draw_polyline(path, Color(0.2, 0.5, 1.0, fade * 0.22), 16.0, true)
        draw_polyline(path, Color(0.35, 0.8, 1.0, fade * 0.8), 5.0, true)
        draw_polyline(path, Color(0.95, 0.99, 1.0, fade), 2.0, true)
    for point in targets:
        for i in range(12):
            var angle: float = float(i) * TAU / 12.0
            var direction := Vector2.from_angle(angle)
            var start: Vector2 = point + direction * age * 150.0
            draw_line(start, start + direction * 12.0 * fade, Color(0.8, 0.95, 1.0, fade), 2.0, true)
