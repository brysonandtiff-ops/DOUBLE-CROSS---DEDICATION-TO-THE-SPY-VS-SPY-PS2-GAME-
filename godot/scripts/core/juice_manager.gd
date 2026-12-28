extends Node3D
class_name JuiceManager
## 4-voice polyphonic procedural SFX synth + adaptive spy-jazz bassline groove
## + zero-primitive confetti + HORIZON shockwaves.

const MIX_RATE: float = 22050.0
const MAX_VOICES: int = 4
const BASS_NOTES_HZ: Array[float] = [65.41, 77.78, 87.31, 92.50, 98.00, 87.31, 77.78, 73.42]

var _audio_player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _music_player: AudioStreamPlayer
var _music_playback: AudioStreamGeneratorPlayback
var music_enabled: bool = true
var _music_high_intensity: bool = false
var _music_step: int = 0
var _music_step_t: float = 0.0
var _music_phase: float = 0.0

var _voices: Array[Dictionary] = []
var _confetti_mesh_cache: ArrayMesh
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	music_enabled = GameSession.music_enabled
	for _i: int in range(MAX_VOICES):
		_voices.append({
			"active": false,
			"freq": 440.0,
			"end_freq": 440.0,
			"time": 0.0,
			"duration": 0.0,
			"phase": 0.0,
			"wave": 0, # 0=sine, 1=square, 2=triangle, 3=noise
			"gain": 0.25,
		})
	_audio_player = AudioStreamPlayer.new()
	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.1
	_audio_player.stream = gen
	_audio_player.volume_db = -8.0
	add_child(_audio_player)

	_music_player = AudioStreamPlayer.new()
	var mgen: AudioStreamGenerator = AudioStreamGenerator.new()
	mgen.mix_rate = MIX_RATE
	mgen.buffer_length = 0.12
	_music_player.stream = mgen
	_music_player.volume_db = -17.0
	add_child(_music_player)

	if DisplayServer.get_name() != "headless":
		_audio_player.play()
		_playback = _audio_player.get_stream_playback() as AudioStreamGeneratorPlayback
		_music_player.play()
		_music_playback = _music_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _exit_tree() -> void:
	# Drop live stream handles when leaving a match or returning to the menu.
	_playback = null
	_music_playback = null
	for player: AudioStreamPlayer in [_audio_player, _music_player]:
		if is_instance_valid(player):
			player.stop()
			player.stream = null

func set_music_intensity(high: bool) -> void:
	_music_high_intensity = high

func toggle_music() -> bool:
	music_enabled = not music_enabled
	GameSession.music_enabled = music_enabled
	return music_enabled

func _process(_delta: float) -> void:
	_pump_sfx()
	_pump_music()

func _pump_sfx() -> void:
	if _playback == null:
		return
	var any_active: bool = false
	for v: Dictionary in _voices:
		if bool(v["active"]):
			any_active = true
			break
	if not any_active:
		return

	var frames: int = _playback.get_frames_available()
	for _i: int in range(frames):
		var mix: float = 0.0
		for v: Dictionary in _voices:
			if not bool(v["active"]):
				continue
			var vt: float = float(v["time"])
			var vdur: float = maxf(0.001, float(v["duration"]))
			if vt >= vdur:
				v["active"] = false
				continue
			var t: float = clampf(vt / vdur, 0.0, 1.0)
			var freq: float = lerpf(float(v["freq"]), float(v["end_freq"]), t)
			var phase: float = fmod(float(v["phase"]) + freq / MIX_RATE, 1.0)
			v["phase"] = phase
			var env: float = (1.0 - t) * float(v["gain"])
			var wave: int = int(v["wave"])
			var sample: float = 0.0
			match wave:
				1: sample = 1.0 if phase < 0.5 else -1.0
				2: sample = 4.0 * absf(phase - 0.5) - 1.0
				3: sample = _rng.randf_range(-1.0, 1.0)
				_: sample = sin(phase * TAU)
			mix += sample * env
			v["time"] = vt + 1.0 / MIX_RATE
		mix = clampf(mix, -0.95, 0.95)
		_playback.push_frame(Vector2(mix, mix))

func _pump_music() -> void:
	if _music_playback == null:
		return
	var frames: int = _music_playback.get_frames_available()
	if not music_enabled:
		for _i: int in range(frames):
			_music_playback.push_frame(Vector2.ZERO)
		return
	var step_len: float = 0.22 if _music_high_intensity else 0.36
	for _i: int in range(frames):
		_music_step_t += 1.0 / MIX_RATE
		if _music_step_t >= step_len:
			_music_step_t = 0.0
			_music_step = (_music_step + 1) % BASS_NOTES_HZ.size()
		var freq: float = BASS_NOTES_HZ[_music_step] * (1.12 if _music_high_intensity and _music_step % 2 == 1 else 1.0)
		_music_phase = fmod(_music_phase + freq / MIX_RATE, 1.0)
		var env: float = maxf(0.0, 1.0 - (_music_step_t / step_len) * 1.15)
		var bass: float = (4.0 * absf(_music_phase - 0.5) - 1.0) * 0.40 * env
		_music_playback.push_frame(Vector2(bass, bass))

func _alloc_voice() -> Dictionary:
	for v: Dictionary in _voices:
		if not bool(v["active"]):
			return v
	return _voices[0]

func play_sfx(kind: String) -> void:
	var v: Dictionary = _alloc_voice()
	v["active"] = true
	v["time"] = 0.0
	v["phase"] = 0.0
	v["wave"] = 0
	v["gain"] = 0.24
	match kind:
		"dash":
			v["freq"] = 520.0; v["end_freq"] = 180.0; v["duration"] = 0.16; v["wave"] = 3; v["gain"] = 0.20
		"reclaim":
			v["freq"] = 480.0; v["end_freq"] = 960.0; v["duration"] = 0.18; v["wave"] = 2
		"dossier":
			v["freq"] = 587.0; v["end_freq"] = 1175.0; v["duration"] = 0.34; v["wave"] = 2
		"bumper":
			v["freq"] = 180.0; v["end_freq"] = 840.0; v["duration"] = 0.24; v["wave"] = 0; v["gain"] = 0.28
		"boing":
			v["freq"] = 190.0; v["end_freq"] = 740.0; v["duration"] = 0.28; v["wave"] = 0
		"bounce":
			v["freq"] = 240.0; v["end_freq"] = 620.0; v["duration"] = 0.22; v["wave"] = 2
		"punch":
			v["freq"] = 260.0; v["end_freq"] = 70.0; v["duration"] = 0.16; v["wave"] = 1; v["gain"] = 0.28
		"magnet":
			v["freq"] = 320.0; v["end_freq"] = 980.0; v["duration"] = 0.30; v["wave"] = 2
		"glitch":
			v["freq"] = 920.0; v["end_freq"] = 140.0; v["duration"] = 0.34; v["wave"] = 1
		"hack":
			v["freq"] = 440.0; v["end_freq"] = 1180.0; v["duration"] = 0.26; v["wave"] = 2
		"defuse":
			v["freq"] = 620.0; v["end_freq"] = 1080.0; v["duration"] = 0.20; v["wave"] = 0
		"blackout":
			v["freq"] = 360.0; v["end_freq"] = 72.0; v["duration"] = 0.40; v["wave"] = 1
		"crash":
			v["freq"] = 175.0; v["end_freq"] = 45.0; v["duration"] = 0.36; v["wave"] = 3; v["gain"] = 0.30
		"siren":
			v["freq"] = 310.0; v["end_freq"] = 890.0; v["duration"] = 0.45; v["wave"] = 1
		"phase2":
			v["freq"] = 140.0; v["end_freq"] = 960.0; v["duration"] = 0.55; v["wave"] = 1; v["gain"] = 0.26
		"victory":
			v["freq"] = 523.0; v["end_freq"] = 1046.0; v["duration"] = 0.50; v["wave"] = 2
		"tick":
			v["freq"] = 880.0; v["end_freq"] = 880.0; v["duration"] = 0.06; v["wave"] = 0; v["gain"] = 0.14
		"snap":
			v["freq"] = 140.0; v["end_freq"] = 65.0; v["duration"] = 0.16; v["wave"] = 3
		"intel":
			v["freq"] = 520.0; v["end_freq"] = 1040.0; v["duration"] = 0.25; v["wave"] = 2
		"passage":
			v["freq"] = 280.0; v["end_freq"] = 560.0; v["duration"] = 0.18; v["wave"] = 0
		"alert":
			v["freq"] = 820.0; v["end_freq"] = 440.0; v["duration"] = 0.22; v["wave"] = 1
		_:
			v["freq"] = 400.0; v["end_freq"] = 520.0; v["duration"] = 0.12

func spawn_popup(world_pos: Vector3, text_msg: String, color: Color = Color("#FF9F1C")) -> void:
	var lbl: Label3D = Label3D.new()
	lbl.text = text_msg
	lbl.modulate = color
	lbl.outline_modulate = Color("#0D121C")
	lbl.outline_size = 10
	lbl.font_size = 42
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = world_pos + Vector3(0.0, 3.4, 0.0)
	add_child(lbl)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y + 1.35, 0.85).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.85).set_delay(0.25)
	tw.chain().tween_callback(lbl.queue_free)

func spawn_shockwave(world_pos: Vector3, accent: Color = Color("#2CE6FF"), max_radius: float = 3.2) -> void:
	var mat: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(accent.r, accent.g, accent.b, 0.85), "pulse_speed": 6.0, "fresnel_power": 1.6}
	)
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = LowPolyMeshKit.make_ring(0.55, 0.95, 16, mat)
	ring.position = world_pos + Vector3(0.0, 0.25, 0.0)
	add_child(ring)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(max_radius, 1.0, max_radius), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(ring.queue_free)

func spawn_confetti(world_pos: Vector3, accent: Color = Color("#FF2FA6")) -> void:
	if _confetti_mesh_cache == null:
		_confetti_mesh_cache = LowPolyMeshKit.make_box(Vector3(0.12, 0.12, 0.03), null)
	var particles: CPUParticles3D = CPUParticles3D.new()
	particles.position = world_pos + Vector3(0.0, 1.2, 0.0)
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.amount = 22
	particles.lifetime = 0.9
	particles.mesh = _confetti_mesh_cache
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = accent
	mat.emission_enabled = true
	mat.emission = accent
	mat.emission_energy_multiplier = 1.8
	particles.material_override = mat
	particles.direction = Vector3.UP
	particles.spread = 65.0
	particles.initial_velocity_min = 4.0
	particles.initial_velocity_max = 8.5
	particles.gravity = Vector3(0.0, -13.0, 0.0)
	add_child(particles)
	var tw: Tween = create_tween()
	tw.tween_interval(1.2)
	tw.tween_callback(particles.queue_free)

func trigger_hitstop(duration: float = 0.04) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Engine.time_scale = 0.25
	get_tree().create_timer(duration, true, false, true).timeout.connect(func() -> void:
		Engine.time_scale = 1.0
	)
