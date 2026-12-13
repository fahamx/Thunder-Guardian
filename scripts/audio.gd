extends Node
const SOUNDS = {
    "jump": preload("res://assets/audio/jump.wav"),
    "dash": preload("res://assets/audio/dash.wav"),
    "swing": preload("res://assets/audio/swing.wav"),
    "throw": preload("res://assets/audio/throw.wav"),
    "lightning": preload("res://assets/audio/lightning.wav"),
    "hurt": preload("res://assets/audio/hurt.wav"),
    "hit": preload("res://assets/audio/hit.wav"),
    "defeat": preload("res://assets/audio/defeat.wav"),
    "shoot": preload("res://assets/audio/shoot.wav"),
    "pickup": preload("res://assets/audio/pickup.wav"),
    "boss": preload("res://assets/audio/boss.wav"),
    "victory": preload("res://assets/audio/victory.wav"),
}
func play_sfx(key: String):
    if not SOUNDS.has(key):
        return
    var voice = AudioStreamPlayer.new()
    voice.stream = SOUNDS[key]
    voice.volume_db = -10
    add_child(voice)
    voice.finished.connect(voice.queue_free)
    voice.play()
