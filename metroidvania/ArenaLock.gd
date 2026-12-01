extends Node

@export var locked_object: Node 
@export var enemies_to_defeat: Array[Node]

var _interact_area: Area2D

func _ready() -> void:
	if locked_object:
		# Wait for the door's _ready() function to finish so it doesn't overwrite us!
		if not locked_object.is_node_ready():
			await locked_object.ready
			
		# 1. Automatically find the Area2D inside your door
		for child in locked_object.get_children():
			if child is Area2D:
				_interact_area = child
				break
		
		# 2. Turn off the door's trigger box
		if _interact_area:
			_interact_area.monitorable = false
			_interact_area.monitoring = false
			
		# 3. Hide the InteractPrompt bubble
		if locked_object.has_node("InteractPrompt"):
			locked_object.get_node("InteractPrompt").visible = false

func _process(_delta: float) -> void:
	if not _interact_area or _interact_area.monitorable:
		return 
		
	var all_cleared := true
	
	for enemy in enemies_to_defeat:
		if is_instance_valid(enemy):
			if not enemy.get("is_dead"):
				all_cleared = false
				break
				
	if all_cleared:
		_unlock_prompt()

func _unlock_prompt() -> void:
	print("Arena cleared! Unlocking the door...")
	
	# Turn the interaction box back on
	_interact_area.set_deferred("monitorable", true)
	_interact_area.set_deferred("monitoring", true)
	
	# Make the bubble visible again
	if locked_object.has_node("InteractPrompt"):
		locked_object.get_node("InteractPrompt").visible = true
		
	set_process(false)
