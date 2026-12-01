extends Node2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var interact_prompt = $InteractPrompt 

@export var character_portrait: Texture2D
@export_multiline var monologue_lines: Array[String] = [
	"This area is finally quiet...",
	"I should take this and keep moving."
]

@export var next_unlock: Node 
var _next_interact_area: Area2D

func _ready() -> void:
	sprite.visible = false
	
	# Immediately lock the assigned door
	if next_unlock:
		if not next_unlock.is_node_ready():
			await next_unlock.ready
			
		for child in next_unlock.get_children():
			if child is Area2D:
				_next_interact_area = child
				_next_interact_area.monitorable = false
				_next_interact_area.monitoring = false
				break
				
		if next_unlock.has_node("InteractPrompt"):
			next_unlock.get_node("InteractPrompt").visible = false

# Triggered by ArenaLock
func reveal() -> void:
	sprite.visible = true
	if interact_prompt:
		interact_prompt.play("default") # This makes the bubble animate!

# Triggered by the Player pressing your interact button
func interact() -> void:
	if interact_prompt:
		interact_prompt.visible = false
		
	# 1. Build the Array[Dictionary] that your Manager expects
	var dialogue_data: Array[Dictionary] = []
	for line in monologue_lines:
		dialogue_data.append({
			"portrait": character_portrait,
			"text": line
		})
		
	# 2. Hand it over to your Autoload Manager to pause the game and show UI!
	DialogueManager.start_dialogue(dialogue_data)
	
	# 3. Wait right here until the Manager finishes its job
	await DialogueManager.dialogue_finished
	
	# 4. Now that they are done reading, unlock the door!
	if _next_interact_area:
		_next_interact_area.set_deferred("monitorable", true)
		_next_interact_area.set_deferred("monitoring", true)
		if next_unlock.has_node("InteractPrompt"):
			next_unlock.get_node("InteractPrompt").visible = true
			
	# Delete the item so it can't be read again
	queue_free()
