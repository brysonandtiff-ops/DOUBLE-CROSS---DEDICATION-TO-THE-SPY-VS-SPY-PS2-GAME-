@tool
extends EditorPlugin

const AUTOLOAD_NAME: String = "SireRecorder"
const AUTOLOAD_PATH: String = "res://addons/sire_recorder/sire_walkthrough_driver.gd"

func _enter_tree() -> void:
	if not ProjectSettings.has_setting("autoload/" + AUTOLOAD_NAME):
		add_autoload_singleton(AUTOLOAD_NAME, AUTOLOAD_PATH)

func _exit_tree() -> void:
	if ProjectSettings.has_setting("autoload/" + AUTOLOAD_NAME):
		remove_autoload_singleton(AUTOLOAD_NAME)
