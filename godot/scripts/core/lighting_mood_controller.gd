extends Node
class_name LightingMoodController

enum Mood { DAYLIGHT_STEALTH, GOLDEN_GALA, BLACKOUT_ALERT, LOCKDOWN_CRIMSON }

@export var world_env_path: NodePath
@export var key_light_path: NodePath
var current_mood: Mood = Mood.GOLDEN_GALA

var _tween: Tween
var _accent_lights: Array[OmniLight3D] = []
var _pulse_time: float = 0.0

const MOOD_NAMES: Dictionary = {
	Mood.DAYLIGHT_STEALTH: "DAYLIGHT STEALTH",
	Mood.GOLDEN_GALA: "GOLDEN GALA",
	Mood.BLACKOUT_ALERT: "BLACKOUT ALERT",
	Mood.LOCKDOWN_CRIMSON: "LOCKDOWN CRIMSON",
}

const MOOD_PRESETS: Dictionary = {
	Mood.DAYLIGHT_STEALTH: {
		"bg": Color("#0B1624"),
		"ambient": Color("#334E68"),
		"ambient_energy": 0.68,
		"key_color": Color("#CFEFFF"),
		"key_energy": 1.18,
		"fill_energy": 1.25,
		"fog": Color("#0F1D2E"),
		"fog_density": 0.008,
	},
	Mood.GOLDEN_GALA: {
		"bg": Color("#15233B"),
		"ambient": Color("#A7A2CD"),
		"ambient_energy": 0.69,
		"key_color": Color("#FFD8AB"),
		"key_energy": 0.67,
		"fill_energy": 0.62,
		"fog": Color("#483A57"),
		"fog_density": 0.009,
	},
	Mood.BLACKOUT_ALERT: {
		"bg": Color("#0B101C"),
		"ambient": Color("#1A2438"),
		"ambient_energy": 0.42,
		"key_color": Color("#88A8FF"),
		"key_energy": 0.62,
		"fill_energy": 1.15,
		"fog": Color("#0C1220"),
		"fog_density": 0.014,
	},
	Mood.LOCKDOWN_CRIMSON: {
		"bg": Color("#240D13"),
		"ambient": Color("#5C1924"),
		"ambient_energy": 0.56,
		"key_color": Color("#FF7052"),
		"key_energy": 1.10,
		"fill_energy": 1.95,
		"fog": Color("#2B0E14"),
		"fog_density": 0.013,
	},
}

signal mood_applied(mood_name: String)

func _ready() -> void:
	_spawn_lobby_accent_lights()
	apply_mood(current_mood, true)

func _spawn_lobby_accent_lights() -> void:
	var configs: Array[Dictionary] = [
		{"pos": Vector3(-5.8, 3.8, 2.2), "col": Color("#2CE6FF")},
		{"pos": Vector3(5.8, 3.8, 2.2), "col": Color("#FF2FA6")},
	]
	for cfg: Dictionary in configs:
		var omni: OmniLight3D = OmniLight3D.new()
		omni.position = cfg["pos"]
		omni.light_color = cfg["col"]
		omni.light_energy = 1.45
		omni.omni_range = 13.0
		omni.shadow_enabled = false
		add_child(omni)
		_accent_lights.append(omni)

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("cycle_lighting_mood"):
		var next_idx: int = (int(current_mood) + 1) % 4
		apply_mood(next_idx as Mood)
	if current_mood == Mood.LOCKDOWN_CRIMSON:
		_pulse_time += delta * 5.2
		var p: float = 0.65 + 0.35 * absf(sin(_pulse_time))
		for l: OmniLight3D in _accent_lights:
			l.light_color = Color("#FF3B30").lerp(Color("#FF9F1C"), p)
			l.light_energy = 1.3 + p * 0.9

func apply_mood(mood: Mood, instant: bool = false) -> void:
	current_mood = mood
	var preset: Dictionary = MOOD_PRESETS[mood]
	var world_env: WorldEnvironment = get_node_or_null(world_env_path) as WorldEnvironment
	var key_light: DirectionalLight3D = get_node_or_null(key_light_path) as DirectionalLight3D

	if _tween != null and _tween.is_valid():
		_tween.kill()

	if key_light != null:
		key_light.shadow_enabled = true
		key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		key_light.directional_shadow_max_distance = 34.0

	if world_env != null and world_env.environment != null:
		world_env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
		world_env.environment.glow_enabled = true
		world_env.environment.glow_intensity = 0.60
		world_env.environment.glow_bloom = 0.14
		world_env.environment.glow_hdr_threshold = 1.0
		world_env.environment.fog_enabled = true

	var fill_e: float = float(preset["fill_energy"])
	if instant or not is_inside_tree():
		if world_env != null and world_env.environment != null:
			world_env.environment.background_color = preset["bg"]
			world_env.environment.ambient_light_color = preset["ambient"]
			world_env.environment.ambient_light_energy = float(preset["ambient_energy"])
			world_env.environment.fog_light_color = preset["fog"]
			world_env.environment.fog_density = float(preset["fog_density"])
		if key_light != null:
			key_light.light_color = preset["key_color"]
			key_light.light_energy = float(preset["key_energy"])
		if _accent_lights.size() >= 2:
			_accent_lights[0].light_color = Color("#2CE6FF") if mood != Mood.LOCKDOWN_CRIMSON else Color("#FF3B30")
			_accent_lights[1].light_color = Color("#FF2FA6") if mood != Mood.LOCKDOWN_CRIMSON else Color("#FF9F1C")
			_accent_lights[0].light_energy = fill_e
			_accent_lights[1].light_energy = fill_e
	else:
		_tween = create_tween()
		_tween.set_parallel(true)
		if world_env != null and world_env.environment != null:
			_tween.tween_property(world_env.environment, "background_color", preset["bg"], 0.45)
			_tween.tween_property(world_env.environment, "ambient_light_color", preset["ambient"], 0.45)
			_tween.tween_property(world_env.environment, "ambient_light_energy", float(preset["ambient_energy"]), 0.45)
			_tween.tween_property(world_env.environment, "fog_light_color", preset["fog"], 0.45)
			_tween.tween_property(world_env.environment, "fog_density", float(preset["fog_density"]), 0.45)
		if key_light != null:
			_tween.tween_property(key_light, "light_color", preset["key_color"], 0.45)
			_tween.tween_property(key_light, "light_energy", float(preset["key_energy"]), 0.45)
		if _accent_lights.size() >= 2:
			_tween.tween_property(_accent_lights[0], "light_color", Color("#2CE6FF") if mood != Mood.LOCKDOWN_CRIMSON else Color("#FF3B30"), 0.45)
			_tween.tween_property(_accent_lights[1], "light_color", Color("#FF2FA6") if mood != Mood.LOCKDOWN_CRIMSON else Color("#FF9F1C"), 0.45)
			_tween.tween_property(_accent_lights[0], "light_energy", fill_e, 0.45)
			_tween.tween_property(_accent_lights[1], "light_energy", fill_e, 0.45)

	emit_signal("mood_applied", String(MOOD_NAMES.get(mood, "GOLDEN GALA")))
