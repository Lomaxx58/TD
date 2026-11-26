extends Node
## Gestor de audio: música con fundido y efectos con límite de voces.

const MUSIC_DIR := "res://audio/music/"
const SFX_DIR := "res://audio/sfx/"
const VOICES := 24

var music_a: AudioStreamPlayer
var music_b: AudioStreamPlayer
var current_music := ""
var players: Array = []
var cache := {}
var last_play := {}
var music_volume := 0.7
var sfx_volume := 0.8


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music_a = AudioStreamPlayer.new()
	music_b = AudioStreamPlayer.new()
	for p in [music_a, music_b]:
		p.volume_db = -80
		add_child(p)
	for i in VOICES:
		var s := AudioStreamPlayer.new()
		add_child(s)
		players.append(s)


func _lin(v: float) -> float:
	return linear_to_db(max(v, 0.0001))


func set_volumes(music: float, sfx_v: float) -> void:
	music_volume = music
	sfx_volume = sfx_v
	var active := music_a if music_a.playing else music_b
	if active.playing:
		active.volume_db = _lin(music_volume)


func play_music(name: String, fade := 0.8, loop := true) -> void:
	if name == current_music:
		return
	current_music = name
	var path := MUSIC_DIR + name + ".ogg"
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop
	var old := music_a if music_a.playing else music_b
	var new_p := music_b if old == music_a else music_a
	new_p.stream = stream
	new_p.volume_db = -60
	new_p.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(new_p, "volume_db", _lin(music_volume), fade).set_trans(Tween.TRANS_SINE)
	if old.playing:
		tw.tween_property(old, "volume_db", -60.0, fade)
		tw.chain().tween_callback(old.stop)


func stop_music(fade := 0.6) -> void:
	current_music = ""
	for p in [music_a, music_b]:
		if p.playing:
			var tw := create_tween()
			tw.tween_property(p, "volume_db", -60.0, fade)
			tw.tween_callback(p.stop)


func sfx(name: String, vol := 1.0, pitch_var := 0.08, min_gap := 0.045) -> void:
	if sfx_volume <= 0.001:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(last_play.get(name, -1.0)) < min_gap:
		return
	last_play[name] = now
	var stream: AudioStream = cache.get(name)
	if stream == null:
		var path := SFX_DIR + name + ".wav"
		if not ResourceLoader.exists(path):
			return
		stream = load(path)
		cache[name] = stream
	var best: AudioStreamPlayer = null
	for p in players:
		if not p.playing:
			best = p
			break
	if best == null:
		return
	best.stream = stream
	best.volume_db = _lin(sfx_volume * vol)
	best.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	best.play()
