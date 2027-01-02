class_name Synth
extends Node

const SR := 44100
const TBL := 4096
const CHORDS := [
	[110.0, 165.0, 262.0], [87.0, 175.0, 220.0], [131.0, 196.0, 330.0], [98.0, 147.0, 247.0],
	[110.0, 220.0, 262.0], [73.0, 147.0, 220.0], [87.0, 131.0, 262.0], [82.0, 165.0, 247.0],
]
const SCALE := [440.0, 494.0, 523.0, 587.0, 659.0, 784.0, 880.0, 988.0]

var player: AudioStreamPlayer
var pb: AudioStreamGeneratorPlayback
var ui_player: AudioStreamPlayer
var ui_pb: AudioStreamGeneratorPlayback
var started := false
var on := true
var ui_on := true
var buzz_on := true
var held := false
var key := 1.0
var zone := "palace"
var damp := 0.0
var duck_target := 1.0
var duck_cur := 1.0
var water_target := 0.0
var water_cur := 0.0
var beat := 0
var note := 4
var t_music := 0.0
var t_amb := 0.0
var voices: Array = []
var ui_voices: Array = []
var sine_tbl := PackedFloat32Array()

func _ready() -> void:
	sine_tbl.resize(TBL)
	for i in TBL:
		sine_tbl[i] = sin(TAU * float(i) / float(TBL))

func _gen_player() -> Array:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SR
	gen.buffer_length = 0.25
	var p := AudioStreamPlayer.new()
	p.stream = gen
	add_child(p)
	p.play()
	return [p, p.get_stream_playback()]

func start() -> void:
	if started:
		if not held and player != null:
			player.stream_paused = false
		return
	var a := _gen_player()
	player = a[0]
	pb = a[1]
	if pb != null:
		started = true
	var b := _gen_player()
	ui_player = b[0]
	ui_pb = b[1]
	started = true
	_add_noise(800.0, "bandpass", 0.0, -1.0, 0.0, "water")
	_add_noise(220.0, "lowpass", 0.025, -1.0, 0.0, "const")
	music()

func _add_noise(f: float, kind: String, v: float, d: float, delay: float, field: String) -> void:
	var q: float = 1.0 if kind == "bandpass" else 0.70710678
	var w0: float = TAU * clampf(f, 10.0, SR * 0.45) / float(SR)
	var cs: float = cos(w0)
	var al: float = sin(w0) / (2.0 * q)
	var b0 := 0.0
	var b1 := 0.0
	var b2 := 0.0
	if kind == "lowpass":
		b0 = (1.0 - cs) * 0.5
		b1 = 1.0 - cs
		b2 = b0
	elif kind == "highpass":
		b0 = (1.0 + cs) * 0.5
		b1 = -(1.0 + cs)
		b2 = b0
	else:
		b0 = al
		b1 = 0.0
		b2 = -al
	var a0: float = 1.0 + al
	voices.append({
		"noise": true, "v": v, "d": d, "delay": delay, "t": 0.0, "field": field,
		"b0": b0 / a0, "b1": b1 / a0, "b2": b2 / a0, "a1": (-2.0 * cs) / a0, "a2": (1.0 - al) / a0,
		"x1": 0.0, "x2": 0.0, "y1": 0.0, "y2": 0.0,
	})

func _tone_v(d: float, v: float) -> Dictionary:
	var atk: float = minf(0.5, d / 4.0)
	var rel: float = maxf(d - atk, 0.0001)
	return {
		"noise": false, "d": d, "v": v, "atk": atk, "rel": rel,
		"decay": pow(0.001 / maxf(v, 0.000001), 1.0 / (rel * float(SR))) if v > 0.0 else 0.0,
	}

func tone(f: float, d: float, v: float = 0.08, t: float = 0.0, type: String = "triangle", to: float = -1.0) -> void:
	if not started:
		return
	if to < 0.0:
		to = f
	var o := _tone_v(d, v)
	o["f0"] = f
	o["f1"] = to
	o["fcur"] = f
	o["finc"] = f / float(SR)
	o["fstep"] = f / float(SR)
	o["fmult"] = pow(to / f, 1.0 / (d * float(SR))) if to != f and f > 0.0 else 1.0
	o["delay"] = t
	o["t"] = 0.0
	o["kind"] = type
	o["phase"] = 0.0
	o["env"] = 0.0
	voices.append(o)

func blip(f: float, d: float, v: float, t: float = 0.0, to: float = -1.0) -> void:
	if not started or not ui_on:
		return
	if to < 0.0:
		to = f
	var o := _tone_v(d, v)
	o["atk"] = 0.006
	o["rel"] = maxf(d - 0.006, 0.0001)
	o["decay"] = pow(0.001 / maxf(v, 0.000001), 1.0 / (float(o["rel"]) * float(SR))) if v > 0.0 else 0.0
	o["f0"] = f
	o["f1"] = to
	o["fcur"] = f
	o["finc"] = f / float(SR)
	o["fstep"] = f / float(SR)
	o["fmult"] = pow(to / f, 1.0 / (d * float(SR))) if to != f and f > 0.0 else 1.0
	o["delay"] = t
	o["t"] = 0.0
	o["kind"] = "sine"
	o["phase"] = 0.0
	o["env"] = 0.0
	ui_voices.append(o)

func hiss(f: float, d: float, v: float, t: float = 0.0, type: String = "bandpass") -> void:
	if not started:
		return
	_add_noise(f, type, v, d, t, "")

func hold(p: bool) -> void:
	held = p
	if started and player != null:
		player.stream_paused = p

func ambience(z: String, wetness: float) -> void:
	zone = z
	damp = wetness
	water_target = wetness * 0.11

func mute() -> bool:
	on = not on
	return on

func duck(d: bool) -> void:
	duck_target = 0.4 if d else 1.0

func set_key(c: int) -> void:
	key = [1.0, 0.944, 1.06, 0.891, 1.122][clampi(c, 0, 4)]

func music() -> void:
	if not (started and on and not held):
		return
	var ch: Array = []
	for f in CHORDS[beat % 8]:
		ch.append(float(f) * key)
	beat += 1
	for f in ch:
		tone(f, 5.6, 0.03, 0.0, "sine")
	tone(float(ch[0]) / 2.0, 4.0, 0.04, 0.0, "sine")
	for i in 6:
		tone(float(ch[i % 3]) * 2.0, 1.0, 0.012, float(i) * 0.8)
		if beat % 4 > 1 and randf() < 0.5:
			note = clampi(note + int(randf() * 5.0) - 2, 0, 7)
			tone(float(SCALE[note]), 1.6, 0.022, float(i) * 0.8, "sine")

func ambient() -> void:
	if not (started and on and not held):
		return
	var r := randf()
	var q := randf()
	if q < 0.008:
		tone(340.0, 0.4, 0.028, 0.0, "sine", 300.0)
		tone(300.0, 0.9, 0.028, 0.55, "sine", 255.0)
	elif q < 0.02:
		var ns := [1568.0, 2093.0, 2637.0]
		for i in 3:
			tone(ns[i], 1.8, 0.008, float(i) * 0.19, "sine")
	if damp > 0.45 and q > 0.93:
		for i in 3:
			tone(170.0 + q * 60.0, 0.09, 0.018, float(i) * 0.13, "square", 120.0)
	if zone == "market" and q > 0.9:
		tone(2450.0, 0.16, 0.02, 0.0, "square")
		tone(2440.0, 0.3, 0.018, 0.28, "square")
	if (zone == "forest" or zone == "garden") and q > 0.85:
		for i in 3:
			tone(3100.0 - float(i) * 260.0, 0.16, 0.012, float(i) * 0.2, "sine", 2500.0 - float(i) * 200.0)
	if (zone == "forest" or zone == "garden") and r < 0.5:
		var f: float = 2200.0 + randf() * 1600.0
		for i in int(1.0 + r * 6.0):
			tone(f, 0.09, 0.014, float(i) * 0.12, "sine", f * 1.35)
	elif zone == "market":
		hiss(350.0 + r * 500.0, 0.5, 0.035)
		if r < 0.12:
			tone(1320.0, 1.4, 0.025, 0.0, "sine")
	elif zone == "cave" and r < 0.5:
		tone(900.0 + r * 900.0, 0.25, 0.035, 0.0, "sine", 500.0)
	elif zone == "ruin" and r < 0.25:
		tone(300.0, 1.8, 0.018, 0.0, "sine", 260.0)
	elif zone == "palace" and r < 0.07:
		tone(392.0, 3.5, 0.035, 0.0, "sine")
		tone(784.0, 2.5, 0.012, 0.0, "sine")
	elif zone == "field" and r < 0.3:
		for i in 4:
			tone(4200.0, 0.04, 0.006, float(i) * 0.07, "square")
	if r > 0.93:
		hiss(400.0, 2.5, 0.018, 0.0, "lowpass")

func _vibrate(ms: int) -> void:
	if not buzz_on or ms <= 0:
		return
	if not (OS.has_feature("mobile") or OS.has_feature("web")):
		return
	Input.vibrate_handheld(ms)

func _buzz(pattern) -> void:
	if not buzz_on:
		return
	var parts: Array = pattern if pattern is Array else [pattern]
	var delay := 0.0
	for i in parts.size():
		var ms: int = int(parts[i])
		if i % 2 == 0:
			if delay <= 0.0:
				_vibrate(ms)
			else:
				var t := get_tree().create_timer(delay)
				t.timeout.connect(func(): _vibrate(ms))
		delay += float(ms) / 1000.0

func sfx_ui() -> void:
	_buzz(12)
	blip(196.0, 0.09, 0.12, 0.0, 130.0)
	blip(784.0, 0.22, 0.04, 0.008)
	blip(1175.0, 0.3, 0.022, 0.035)

func sfx_back() -> void:
	_buzz(8)
	blip(587.0, 0.14, 0.045, 0.0, 523.0)
	blip(392.0, 0.22, 0.045, 0.06)

func sfx_hover() -> void:
	blip(1568.0, 0.05, 0.012)

func sfx_type(who: String = "") -> void:
	var m := {"paedyn": 720.0, "kai": 290.0, "kitt": 390.0, "adena": 880.0, "elara": 810.0, "voss": 190.0, "guard": 250.0, "shop": 310.0}
	tone(float(m.get(who, 1100.0)) * (0.94 + randf() * 0.12), 0.04, 0.012)

func sfx_connect() -> void:
	var fs := [392.0, 494.0, 587.0, 784.0, 988.0]
	for i in fs.size():
		tone(fs[i], 1.1, 0.06, float(i) * 0.07)
	hiss(5000.0, 0.5, 0.025, 0.2, "highpass")

func sfx_step(surface: String) -> void:
	if surface == "wood":
		tone(130.0, 0.09, 0.1, 0.0, "square", 80.0)
	else:
		hiss((1900.0 if surface == "stone" else 700.0) * (0.7 + randf() * 0.6), 0.07, 0.09 if surface == "stone" else 0.07)

func sfx_page() -> void:
	if not ui_on:
		return
	hiss(3000.0, 0.18, 0.05, 0.0, "highpass")
	hiss(2200.0, 0.12, 0.04, 0.1, "highpass")

func sfx_map() -> void:
	if not ui_on:
		return
	hiss(1200.0, 0.35, 0.08)
	tone(330.0, 0.3, 0.04, 0.1)

func sfx_clue() -> void:
	_buzz([20, 40, 20])
	var vs := [
		[523.0, 659.0, 784.0, 1047.0],
		[587.0, 740.0, 880.0, 1175.0],
		[494.0, 622.0, 740.0, 988.0],
	]
	var v: Array = vs[int(randf() * 3.0) % 3]
	for i in v.size():
		tone(float(v[i]), 0.7, 0.08, float(i) * 0.1)
		tone(float(v[i]) * 2.0, 0.5, 0.015, float(i) * 0.1 + 0.05, "sine")

func sfx_bad() -> void:
	_buzz([60, 40, 60])
	tone(150.0, 0.25, 0.08, 0.0, "sawtooth")
	tone(110.0, 0.35, 0.08, 0.12, "sawtooth")

func sfx_chapter() -> void:
	hiss(200.0, 1.8, 0.12, 0.0, "lowpass")
	var fs := [196.0, 247.0, 294.0, 392.0]
	for i in fs.size():
		tone(fs[i], 2.4, 0.09, float(i) * 0.22)

func _process(delta: float) -> void:
	if not started:
		return
	duck_cur = lerpf(duck_cur, duck_target, 1.0 - exp(-delta / 0.2))
	water_cur = lerpf(water_cur, water_target, 1.0 - exp(-delta / 0.4))
	if not ui_voices.is_empty():
		_render(ui_voices, ui_pb, 1.0, 512)
	if held:
		return
	t_music += delta
	if t_music >= 4.8:
		t_music -= 4.8
		if on:
			music()
	t_amb += delta
	if t_amb >= 0.65:
		t_amb -= 0.65
		if on:
			ambient()
	_render(voices, pb, (1.0 if on else 0.0) * duck_cur, 1024)

func _render(list: Array, out: AudioStreamGeneratorPlayback, gain: float, cap: int) -> void:
	if out == null or list.is_empty():
		return
	var avail: int = out.get_frames_available()
	if avail <= 0:
		return
	var n: int = mini(avail, cap)
	if n <= 0:
		return
	var dt: float = 1.0 / float(SR)
	var tbl := sine_tbl
	var mix := PackedFloat32Array()
	mix.resize(n)
	mix.fill(0.0)
	var water_now: float = water_cur
	var i: int = list.size() - 1
	while i >= 0:
		var v: Dictionary = list[i]
		var vt: float = float(v.t)
		var delay: float = float(v.delay)
		var dur: float = float(v.d)
		var dead := false
		if v.noise:
			var b0: float = float(v.b0)
			var b1: float = float(v.b1)
			var b2: float = float(v.b2)
			var a1: float = float(v.a1)
			var a2: float = float(v.a2)
			var x1: float = float(v.x1)
			var x2: float = float(v.x2)
			var y1: float = float(v.y1)
			var y2: float = float(v.y2)
			var vg: float = water_now if v.field == "water" else float(v.v)
			var decay_base: float = 0.001 / maxf(vg, 0.0001) if dur >= 0.0 else 0.0
			for s in n:
				var lt: float = vt - delay
				vt += dt
				if lt < 0.0:
					continue
				if dur >= 0.0 and lt >= dur:
					dead = true
					break
				var x: float = randf() * 2.0 - 1.0
				var y: float = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
				x2 = x1
				x1 = x
				y2 = y1
				y1 = y
				if vg > 0.0:
					var env: float = vg * pow(decay_base, lt / dur) if dur >= 0.0 else vg
					mix[s] += y * env
			v.x1 = x1
			v.x2 = x2
			v.y1 = y1
			v.y2 = y2
		else:
			var vv: float = float(v.v)
			var atk: float = float(v.atk)
			var decay: float = float(v.decay)
			var env2: float = float(v.env)
			var fmult: float = float(v.fmult)
			var fcur: float = float(v.fcur)
			var fstep: float = float(v.fstep)
			var phase: float = float(v.phase)
			var kind: String = v.kind
			var is_sine: bool = kind == "sine"
			var is_square: bool = kind == "square"
			var is_saw: bool = kind == "sawtooth"
			var atk_add: float = vv * dt / maxf(atk, 0.0001)
			var inv_sr: float = 1.0 / float(SR)
			for s in n:
				var lt2: float = vt - delay
				vt += dt
				if lt2 < 0.0:
					continue
				if lt2 >= dur:
					dead = true
					break
				if lt2 < atk:
					env2 += atk_add
					if env2 > vv:
						env2 = vv
				else:
					env2 *= decay
				if fmult != 1.0:
					fcur *= fmult
					fstep = fcur * inv_sr
				phase += fstep
				if phase >= 1.0:
					phase -= 1.0
				var wv: float
				if is_sine:
					wv = tbl[int(phase * float(TBL)) & (TBL - 1)]
				elif is_square:
					wv = 1.0 if phase < 0.5 else -1.0
				elif is_saw:
					wv = 2.0 * phase - 1.0
				elif phase < 0.25:
					wv = 4.0 * phase
				elif phase < 0.75:
					wv = 2.0 - 4.0 * phase
				else:
					wv = 4.0 * phase - 4.0
				mix[s] += wv * env2
			v.env = env2
			v.fcur = fcur
			v.fstep = fstep
			v.phase = phase
		v.t = vt
		if dead:
			list.remove_at(i)
		i -= 1
	var g: float = clampf(gain, 0.0, 1.0)
	var buf := PackedVector2Array()
	buf.resize(n)
	for s in n:
		var smp: float = clampf(mix[s] * g, -1.0, 1.0)
		buf[s] = Vector2(smp, smp)
	out.push_buffer(buf)
