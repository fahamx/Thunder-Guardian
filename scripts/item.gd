extends Area2D
@export_enum("Potion", "Crystal", "Shield", "Boots", "Gold") var kind: int = 0
var collected := false
func _ready():
    var sprite = Sprite2D.new()
    sprite.texture = load("res://assets/" + ["potion", "crystal", "shield", "boots", "gold"][kind] + ".png")
    sprite.scale = Vector2(0.5, 0.5)
    add_child(sprite)
    body_entered.connect(collect)
func collect(body):
    if collected or not body.is_in_group("player"):
        return
    if kind == 0 and body.health == body.max_health:
        return
    collected = true
    Audio.play_sfx("pickup")
    match kind:
        0: body.heal(30)
        1: GameManager.bonus_damage += 10
        2: GameManager.shield = true
        3: GameManager.boots = true
        4: GameManager.gold += 10
    queue_free()
