extends Node

# Objects that stay locked until all conditions are cleared (e.g. LevelDoor, MonologueItem)
@export var locked_objects: Array[Node]
@export var enemies_to_defeat: Array[Node]
@export var required_dialogues: Array[Node]

# Optional custom HUD objective messages (leave empty for smart defaults)
@export var locked_objective_text: String = ""
@export var unlocked_objective_text: String = ""

var _interact_areas: Array[Area2D] = []
var _is_locked := true
var _total_enemies: int = 0
var _hud: HUD = null

func _ready() -> void:
	for enemy in enemies_to_defeat:
		if is_instance_valid(enemy):
			_total_enemies += 1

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
		
	var remaining_enemies: int = 0
	for enemy in enemies_to_defeat:
		if is_instance_valid(enemy) and not enemy.get("is_dead"):
			remaining_enemies += 1

	var remaining_dialogues: int = 0
	for dlg in required_dialogues:
		if is_instance_valid(dlg) and not dlg.get("dialogue_completed"):
			remaining_dialogues += 1

	if remaining_enemies == 0 and remaining_dialogues == 0:
		_unlock_prompt()
	else:
		_update_locked_objective(remaining_enemies, remaining_dialogues)

func _get_hud() -> HUD:
	if is_instance_valid(_hud):
		return _hud
	var player = get_tree().get_first_node_in_group("player")
	if player and player.get("hud") is HUD:
		_hud = player.hud
	return _hud

func _update_locked_objective(remaining_enemies: int, remaining_dialogues: int) -> void:
	var hud := _get_hud()
	if hud == null:
		return
	var defeated: int = _total_enemies - remaining_enemies
	var text: String = ""
	if not locked_objective_text.is_empty():
		if _total_enemies > 0 and remaining_enemies > 0:
			text = "%s (%d/%d)" % [locked_objective_text, defeated, _total_enemies]
		else:
			text = locked_objective_text
	elif remaining_enemies > 0 and remaining_dialogues > 0:
		text = "Limpe o andar (%d/%d) e converse" % [defeated, _total_enemies]
	elif remaining_enemies > 0:
		text = "Limpe o andar para avançar (%d/%d)" % [defeated, _total_enemies]
	elif remaining_dialogues > 0:
		text = "Converse para avançar"
	hud.set_objective(text, false)

func _unlock_prompt() -> void:
	if not _is_locked:
		return
	_is_locked = false
	print("Arena cleared! Unlocking everything...")
	
	# Turn all interaction boxes back on
	for area in _interact_areas:
		if is_instance_valid(area):
			area.set_deferred("monitorable", true)
			area.set_deferred("monitoring", true)
	
	# Reveal all bubbles and trigger custom reveals
	var unlocks_monologue := false
	for obj in locked_objects:
		if is_instance_valid(obj):
			if obj.has_node("InteractPrompt"):
				obj.get_node("InteractPrompt").visible = true
			if obj.has_method("reveal"):
				obj.reveal()
			if obj.get("monologue_lines") != null:
				unlocks_monologue = true

	var hud := _get_hud()
	if hud:
		if not unlocked_objective_text.is_empty():
			hud.set_objective(unlocked_objective_text, true)
		elif unlocks_monologue:
			hud.set_objective("Investigue o item na sala", false)
		else:
			hud.set_objective("Caminho livre! Prossiga", true)
			
	set_process(false)
