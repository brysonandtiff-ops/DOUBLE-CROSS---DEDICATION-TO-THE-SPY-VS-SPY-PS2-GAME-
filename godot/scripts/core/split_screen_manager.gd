extends CanvasLayer
class_name SplitScreenManager

enum LayoutMode { SPLIT_VERTICAL, SPLIT_HORIZONTAL, SINGLE_PLAYER }
@export var current_mode: LayoutMode = LayoutMode.SPLIT_VERTICAL

@onready var split_container: BoxContainer = $SplitContainer
@onready var p1_container: SubViewportContainer = $SplitContainer/P1Container
@onready var p2_container: SubViewportContainer = $SplitContainer/P2Container
@onready var divider: ColorRect = $SplitContainer/NeonDivider
@onready var p1_viewport: SubViewport = $SplitContainer/P1Container/P1Viewport
@onready var p2_viewport: SubViewport = $SplitContainer/P2Container/P2Viewport
@onready var p1_camera: Camera3D = $SplitContainer/P1Container/P1Viewport/P1Camera
@onready var p2_camera: Camera3D = $SplitContainer/P2Container/P2Viewport/P2Camera

var p1_target: Node3D
var p2_target: Node3D
var hotel_framing := false
var lamp_closeup := false
var lockdown_fov_boost: float = 0.0
@export var camera_offset: Vector3 = Vector3(0.0, 8.2, 9.2)

var _lift := [0.0, 0.0]
var _shake: Dictionary = {1: 0.0, 2: 0.0}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	p1_viewport.world_3d = get_viewport().world_3d
	p2_viewport.world_3d = get_viewport().world_3d
	current_mode = clampi(GameSession.preferred_split_layout, 0, 1) as LayoutMode
	apply_layout(current_mode)

func add_camera_shake(player_id: int, amount: float = 0.38) -> void:
	_shake[player_id] = minf(0.85, float(_shake.get(player_id, 0.0)) + amount)

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_split_mode"):
		var next_mode: int = (int(current_mode) + 1) % 3
		apply_layout(next_mode as LayoutMode)
	_follow_target(p1_camera, p1_target, 1, delta)
	_follow_target(p2_camera, p2_target, 2, delta)

func _follow_target(cam: Camera3D, target: Node3D, pid: int, delta: float) -> void:
	if cam == null or target == null:
		return
	var lead: Vector3 = Vector3.ZERO
	if target is CharacterBody3D:
		var vel: Vector3 = (target as CharacterBody3D).velocity
		lead = Vector3(clampf(vel.x * 0.14, -1.2, 1.2), 0.0, clampf(vel.z * 0.14, -1.2, 1.2))
	var mezz_lift: Vector3 = Vector3(0.0, 1.1, 0.8) if target.global_position.y > 2.0 else Vector3.ZERO
	# Preserve a clear retreat when either player runs. The bluff only
	# punches in on an idle spy with open floor behind the camera.
	var focus := lamp_closeup and target.global_position.z >= 4.0 and lead.length() < 0.12
	var offset := camera_offset
	if hotel_framing:
		var open_floor := smoothstep(-2.5, 4.0, target.global_position.z)
		offset = Vector3(0, 8.0, 6.4).lerp(Vector3(-0.85 if pid == 1 else 0.85, 5.50, 7.16), open_floor)
		if focus:
			offset = Vector3(-1.05 if pid == 1 else 1.05, 2.16, 6.38)
			if current_mode == LayoutMode.SPLIT_HORIZONTAL:
				offset.z = 6.99
	var desired: Vector3 = target.global_position + offset + mezz_lift + lead
	cam.global_position = cam.global_position.lerp(desired, minf(1.0, delta * 7.5))

	var jitter: Vector3 = Vector3.ZERO
	var s: float = float(_shake.get(pid, 0.0))
	if s > 0.0:
		jitter = Vector3(_rng.randf_range(-s, s), _rng.randf_range(-s, s), 0.0)
		_shake[pid] = maxf(0.0, s - delta * 1.9)

	var look_fov := 60.0 if DisplayServer.is_touchscreen_available() else 55.5
	var target_fov: float = (look_fov if focus else (58.0 if hotel_framing else 75.0)) + lockdown_fov_boost + s * 4.5
	cam.fov = lerpf(cam.fov, target_fov, minf(1.0, delta * 6.0))
	_lift[pid - 1] = lerpf(_lift[pid - 1], 0.13 if focus else 0.0, minf(1.0, delta * 7.5))
	cam.look_at(target.global_position + Vector3(0.0, 1.8 + _lift[pid - 1], 0.0) + lead * 0.35 + jitter, Vector3.UP)

func apply_layout(mode: LayoutMode) -> void:
	current_mode = mode
	match mode:
		LayoutMode.SINGLE_PLAYER:
			p2_container.visible = false
			divider.visible = false
			split_container.vertical = false
		LayoutMode.SPLIT_HORIZONTAL:
			split_container.vertical = true
			p2_container.visible = true
			divider.visible = true
			divider.custom_minimum_size = Vector2(0, 4)
		LayoutMode.SPLIT_VERTICAL:
			split_container.vertical = false
			p2_container.visible = true
			divider.visible = true
			divider.custom_minimum_size = Vector2(4, 0)
