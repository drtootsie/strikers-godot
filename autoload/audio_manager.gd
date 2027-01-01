extends Node

var muted: bool = false

func play_confirm() -> void:
	if muted:
		return
	# Procedural audio hook for controller-first feedback.

func play_powerup() -> void:
	if muted:
		return

func play_relic_pick() -> void:
	if muted:
		return
