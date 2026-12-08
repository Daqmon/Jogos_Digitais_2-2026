extends Node

# Default starting max health for a fresh run
var default_max_health: int = 5
var max_health: int = 5

var current_health: int = -1
var checkpoint_health: int = -1
var camile_buff_granted: bool = false

func reset_game() -> void:
	# 1. Strip away any upgrades and reset the max health
	max_health = default_max_health
	camile_buff_granted = false
	
	# 2. Reset current health trackers so the first room knows to fill the hearts
	current_health = -1
	checkpoint_health = -1
