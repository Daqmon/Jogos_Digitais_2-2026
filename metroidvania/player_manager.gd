extends Node

var max_lives: int = 3
var current_lives: int = 3

# Create a new variable to remember what the health SHOULD be at the start of a run
var default_max_health: int = 5 # Change this to whatever your actual starting amount is!
var max_health: int = 5

var current_health: int = -1
var checkpoint_health: int = -1

func reset_game() -> void:
	current_lives = max_lives
	
	# 1. Strip away any upgrades and reset the max health
	max_health = default_max_health 
	
	# 2. Reset current health trackers so the first room knows to fill the hearts
	current_health = -1 
	checkpoint_health = -1
