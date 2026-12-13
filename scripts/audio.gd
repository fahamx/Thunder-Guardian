extends Node
const SOUNDS = {
	"player_hit": preload("res://assets/audio/player_hit.wav"),
	"player_hit_heavy": preload("res://assets/audio/player_hit_heavy.wav"),
	"enemy_attack": preload("res://assets/audio/swing.wav"),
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
const GROUPS = {"player_hit":"Damage", "player_hit_heavy":"Damage", "jump":"Movement", "dash":"Movement", "swing":"PlayerAttack", "throw":"PlayerAttack", "lightning":"PlayerAttack", "shoot":"EnemyAttack", "enemy_attack":"EnemyAttack", "boss_warning":"BossAttack", "boss_attack":"BossAttack", "hurt":"Damage", "hit":"Damage", "pickup":"Pickups", "defeat":"Events", "boss":"Events", "victory":"Events"}
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0
func play_sfx(key: String):
	if not SOUNDS.has(key):
		return
	var bus = GROUPS.get(key, "Events")
	if AudioServer.is_bus_mute(AudioServer.get_bus_index(bus)) or AudioServer.is_bus_mute(0):
		return
	var voice: AudioStreamPlayer = voices[next_voice]
	for candidate in voices:
		if not candidate.playing:
			voice = candidate
			break
	next_voice = (next_voice + 1) % voices.size()
	voice.stop()
	voice.bus = bus
	voice.volume_db = -4.0 if key.begins_with("player_hit") else -10.0
	voice.pitch_scale = randf_range(0.92, 1.08) if key in ["hit", "swing", "player_hit", "player_hit_heavy", "enemy_attack"] else 1.0
	voice.stream = SOUNDS[key]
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
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(16):
		var voice = AudioStreamPlayer.new()
		voice.volume_db = -10
		add_child(voice)
		voices.append(voice)
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = -15
	add_child(music_player)
func play_music(key: String):
	if not MUSIC.has(key):
		return
	var track: AudioStreamOggVorbis = MUSIC[key]
	track.loop = true
	music_player.bus = "BossMusic" if key == "boss_battle" else "Music"
	if music_player.stream == track and music_player.playing:
		return
	music_player.stream = track
	music_player.play()
