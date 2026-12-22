extends Node
class_name DisguiseSystem

enum DisguiseKind { NONE, TINY_TUX, OVERLOADED_BELLHOP, LAMP_STEALTH }

const NAMES: Dictionary = {
	DisguiseKind.NONE: "Spy Coat",
	DisguiseKind.TINY_TUX: "Tiny Tux & Stache",
	DisguiseKind.OVERLOADED_BELLHOP: "Overloaded Bellhop",
	DisguiseKind.LAMP_STEALTH: "Lamp Stealth (Cloaked!)",
}

const DETECTION_MULTIPLIERS: Dictionary = {
	DisguiseKind.NONE: 1.0,
	DisguiseKind.TINY_TUX: 0.45,
	DisguiseKind.OVERLOADED_BELLHOP: 0.28,
	DisguiseKind.LAMP_STEALTH: 0.04,
}

var current_disguise: DisguiseKind = DisguiseKind.NONE
var tiny_tux_visual: Node3D
var lamp_visual: Node3D
var bellhop_visual: Node3D

signal disguise_changed(new_kind: int, label: String)

func cycle_disguise() -> void:
	var next_id: int = (int(current_disguise) + 1) % 4
	set_disguise(next_id as DisguiseKind)

func set_disguise(kind: DisguiseKind) -> void:
	current_disguise = kind
	if tiny_tux_visual != null:
		tiny_tux_visual.visible = (kind == DisguiseKind.TINY_TUX)
	if bellhop_visual != null:
		bellhop_visual.visible = (kind == DisguiseKind.OVERLOADED_BELLHOP)
	if lamp_visual != null:
		lamp_visual.visible = (kind == DisguiseKind.LAMP_STEALTH)
	emit_signal("disguise_changed", kind, String(NAMES.get(kind, "Spy Coat")))

func get_detection_multiplier() -> float:
	return float(DETECTION_MULTIPLIERS.get(current_disguise, 1.0))

func is_radar_cloaked() -> bool:
	return current_disguise == DisguiseKind.LAMP_STEALTH
