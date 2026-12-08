extends Node2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var interact_prompt = $InteractPrompt 

@export var character_portrait: Texture2D
@export_multiline var monologue_lines: Array[String] = [
	"This area is finally quiet...",
	"I should take this and keep moving."
]

# --- NEW: Checkbox to decide if this triggers the end of the game ---
@export var is_final_ending: bool = false 
# -------------------------------------------------------------------

@export var next_unlock: Node 
var _next_interact_area: Area2D
var has_interacted: bool = false
var dialogue_completed: bool = false

func _ready() -> void:
	sprite.visible = false
	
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

func reveal() -> void:
	sprite.visible = true
	if interact_prompt:
		interact_prompt.play("default")

func interact() -> void:
	if has_interacted:
		return
	has_interacted = true
	
	for child in get_children():
		if child is Area2D:
			child.set_deferred("monitorable", false)
			child.set_deferred("monitoring", false)
			break
	
	if interact_prompt:
		interact_prompt.visible = false
		
	var dialogue_data: Array[Dictionary] = []
	for line in monologue_lines:
		dialogue_data.append({
			"portrait": character_portrait,
			"text": line
		})
		
	DialogueManager.start_dialogue(dialogue_data)
	await DialogueManager.dialogue_finished
	dialogue_completed = true
	
	# --- NEW ENDING BRANCH ---
	if is_final_ending:
		# If the box is checked, go to the ending screen and stop running code!
		get_tree().change_scene_to_file("res://ending_screen.tscn")
		return 
	# -------------------------
	
	# If the box is NOT checked, do the normal door unlock routine:
	if _next_interact_area:
		_next_interact_area.set_deferred("monitorable", true)
		_next_interact_area.set_deferred("monitoring", true)
		if next_unlock.has_node("InteractPrompt"):
			next_unlock.get_node("InteractPrompt").visible = true
		var player = get_tree().get_first_node_in_group("player")
		if player and player.get("hud"):
			player.hud.set_objective("Caminho livre! Prossiga", true)
			
	queue_free()
