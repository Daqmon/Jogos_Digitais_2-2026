extends Node

# This is now an Array, so you can assign multiple objects to a single lock!
@export var locked_objects: Array[Node] 
@export var enemies_to_defeat: Array[Node]

var _interact_areas: Array[Area2D] = []
var _is_locked := true

func _ready() -> void:
	for obj in locked_objects:
		if not obj: continue
		
		# Wait for each object to finish its own setup
		if not obj.is_node_ready():
			await obj.ready
			
		# Find the Area2D inside each object
		for child in obj.get_children():
			if child is Area2D:
				_interact_areas.append(child)
				child.monitorable = false
				child.monitoring = false
				break
				
		# Hide the bubble for each object
		if obj.has_node("InteractPrompt"):
			obj.get_node("InteractPrompt").visible = false

func _process(_delta: float) -> void:
	if not _is_locked:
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
	_is_locked = false
	print("Arena cleared! Unlocking everything...")
	
	# Turn all interaction boxes back on
	for area in _interact_areas:
		if is_instance_valid(area):
			area.set_deferred("monitorable", true)
			area.set_deferred("monitoring", true)
	
	# Reveal all bubbles and trigger custom reveals
	for obj in locked_objects:
		if is_instance_valid(obj):
			if obj.has_node("InteractPrompt"):
				obj.get_node("InteractPrompt").visible = true
			if obj.has_method("reveal"):
				obj.reveal()
			
	set_process(false)
