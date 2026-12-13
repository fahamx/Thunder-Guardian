extends Control
func _ready():
    Audio.play_music("victory_music")
    $VBox/Score.text = "Gold collected: %d" % GameManager.gold
    $VBox/Again.pressed.connect(GameManager.restart_game)
