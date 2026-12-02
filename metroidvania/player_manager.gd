extends Node

var max_lives: int = 3
var current_lives: int = 3

# Your existing health variables...
var current_health: int = -1
var checkpoint_health: int = -1

# Call this when starting a brand new game or retrying after Game Over
func reset_game() -> void:
	current_lives = max_lives
	current_health = -1
