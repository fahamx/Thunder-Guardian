extends Control
func _ready():
    $VBox/Score.text = "Gold collected: %d" % GameManager.gold
    $VBox/Again.pressed.connect(GameManager.restart_game)
