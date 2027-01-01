extends Node

var muted: bool = false

func play_confirm() -> void:
	if muted:
		return
	# Procedural audio hook for controller-first feedback.

func play_ricochet() -> void:
	if muted:
		return

func play_shock() -> void:
	if muted:
		return

func play_goal() -> void:
	if muted:
		return

func play_goalie_clear() -> void:
	if muted:
		return
