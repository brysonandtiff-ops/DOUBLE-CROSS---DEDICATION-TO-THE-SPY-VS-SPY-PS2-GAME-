extends Area3D
class_name ChainTrap

@export var linked_traps: Array[NodePath] = []
@export var step_delay_seconds: float = 0.35

var _busy: bool = false
signal chain_started(origin: Node3D)

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if _busy or not body.is_in_group("spies"):
		return
	_busy = true
	emit_signal("chain_started", self)
	for path in linked_traps:
		var trap_node := get_node_or_null(path)
		if trap_node and trap_node.has_method("fire_from_chain"):
			trap_node.fire_from_chain(body)
		await get_tree().create_timer(step_delay_seconds).timeout
	_busy = false
