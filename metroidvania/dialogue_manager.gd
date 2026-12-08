extends Node

var dialogue_ui : CanvasLayer = null

var current_portrait : Texture2D
var current_lines : Array[Dictionary] = []
var current_index : int = 0
var is_active : bool = false

signal dialogue_finished

func _ready() -> void:
	# This tells Godot: "Even if the game pauses, keep listening for inputs!"
	process_mode = Node.PROCESS_MODE_ALWAYS

func start_dialogue(dialogue_data: Array[Dictionary]) -> void:
	if is_active or dialogue_ui == null or dialogue_data.is_empty():
		return 

	current_lines = dialogue_data
	current_index = 0
	is_active = true
	get_tree().paused = true 
	
	# Extract the data for the first line
	var line_data = current_lines[current_index]
	dialogue_ui.show_dialogue(line_data["portrait"], line_data["text"])

func _unhandled_input(event: InputEvent) -> void:
	if not is_active:
		return
		
	# Skip the entire dialogue with Pause / Esc (and consume it so the pause menu doesn't open)
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_end_dialogue()
		return
		
	if event.is_action_pressed("up"):
		get_viewport().set_input_as_handled() 
		_advance_dialogue()

func _advance_dialogue() -> void:
	current_index += 1
	if current_index < current_lines.size():
		# Extract the data for the next line
		var line_data = current_lines[current_index]
		dialogue_ui.show_dialogue(line_data["portrait"], line_data["text"])
	else:
		_end_dialogue()

func _end_dialogue() -> void:
	is_active = false
	dialogue_ui.hide()
	get_tree().paused = false # Unpause the game
	dialogue_finished.emit()
