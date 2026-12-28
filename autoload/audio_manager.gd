extends Node

var muted: bool = false

func play_confirm() -> void:
	if muted:
		return
	# Procedural audio hook for controller-first feedback.
