class_name VoicePlayer
extends Node

var synth: Synth
var player: AudioStreamPlayer
var muted := false
var token := 0
var cache: Dictionary = {}
var active := false
var on_done: Callable = Callable()

func _ready() -> void:
	player = AudioStreamPlayer.new()
	add_child(player)
	player.finished.connect(_on_finished)
	_preload()

func _preload() -> void:
	var raw := ""
	if FileAccess.file_exists("res://assets/voice/manifest.json"):
		raw = FileAccess.get_file_as_string("res://assets/voice/manifest.json")
	if raw == "":
		return
	var man = JSON.parse_string(raw)
	if typeof(man) != TYPE_DICTIONARY:
		return
	for k in man.keys():
		var st := _load_stream(str(k))
		if st != null:
			cache[str(k)] = st

func _load_stream(k: String) -> AudioStream:
	var path := "res://assets/voice/%s.mp3" % k
	var st: AudioStream = null
	if ResourceLoader.exists(path):
		st = load(path) as AudioStream
	if st == null and FileAccess.file_exists(path):
		var mp3 := AudioStreamMP3.new()
		mp3.data = FileAccess.get_file_as_bytes(path)
		st = mp3
	return st

func _stream(k: String) -> AudioStream:
	if cache.has(k):
		return cache[k]
	var st := _load_stream(k)
	cache[k] = st
	return st

func _on_finished() -> void:
	_fire(token)

func _fire(my: int) -> void:
	if my != token or not active:
		return
	active = false
	token += 1
	player.stop()
	if synth != null:
		synth.duck(false)
	var d := on_done
	on_done = Callable()
	if d.is_valid():
		d.call()

func hush() -> void:
	active = false
	on_done = Callable()
	token += 1
	player.stop()
	if synth != null:
		synth.duck(false)

func set_muted(m: bool) -> void:
	muted = m
	player.volume_db = -80.0 if m else 0.0

func speak(who: String, text: String, done: Callable = Callable()) -> void:
	hush()
	active = true
	on_done = done
	token += 1
	var my := token
	if synth != null:
		synth.duck(true)
	var st := _stream(Rules.voice_key(who, text))
	if st == null:
		_finish_later(my, 2.4)
		return
	player.stream = st
	player.volume_db = -80.0 if muted else 0.0
	player.play()
	if not player.playing:
		_finish_later(my, 2.4)
		return
	_finish_later(my, maxf(2.4, st.get_length() + 1.0))

func _finish_later(my: int, sec: float) -> void:
	var t := get_tree().create_timer(sec)
	t.timeout.connect(func():
		if my == token:
			_fire(my)
	)

func voice_pause(p: bool) -> void:
	if player.playing:
		player.stream_paused = p
