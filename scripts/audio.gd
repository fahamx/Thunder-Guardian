extends Node
const SOUNDS = {
    "boss_warning": preload("res://assets/audio/boss_warning.wav"),
    "boss_attack": preload("res://assets/audio/boss_attack.wav"),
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

const MUSIC = {
    "city": preload("res://assets/audio/city.ogg"),
    "factory": preload("res://assets/audio/factory.ogg"),
    "fortress": preload("res://assets/audio/fortress.ogg"),
    "boss_battle": preload("res://assets/audio/boss_battle.ogg"),
    "menu": preload("res://assets/audio/menu.ogg"),
    "victory_music": preload("res://assets/audio/victory_music.ogg"),
}
var music_player: AudioStreamPlayer
func _ready():
    music_player = AudioStreamPlayer.new()
    music_player.volume_db = -15
    add_child(music_player)
func play_music(key: String):
    if not MUSIC.has(key):
        return
    var track: AudioStreamOggVorbis = MUSIC[key]
    track.loop = true
    music_player.stream = track
    music_player.play()
