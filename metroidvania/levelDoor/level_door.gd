extends Node2D

@export_file("*.tscn") var next_level_path : String

@onready var interact_prompt: AnimatedSprite2D = $InteractPrompt

func _ready() -> void:
	# Make it visible and looping the moment the level starts
	interact_prompt.visible = true
	interact_prompt.play("default")

func interact() -> void:
	if next_level_path != "":
		# Optional: Hide it the moment they trigger the door
		interact_prompt.visible = false 
		get_tree().change_scene_to_file(next_level_path)
	else:
		print("Warning: No level selected for this door!")
