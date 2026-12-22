@tool
extends EditorPlugin

const AUTOLOAD_NAME: String = "HorizonInspector"
const AUTOLOAD_PATH: String = "res://addons/sire_horizon_inspector/horizon_dev_inspector.gd"

func _enter_tree() -> void:
	if not ProjectSettings.has_setting("autoload/" + AUTOLOAD_NAME):
		add_autoload_singleton(AUTOLOAD_NAME, AUTOLOAD_PATH)

func _exit_tree() -> void:
	if ProjectSettings.has_setting("autoload/" + AUTOLOAD_NAME):
		remove_autoload_singleton(AUTOLOAD_NAME)
