extends Node2D

signal dialogue_finished

@onready var emote: Sprite2D = $Emote # Assuming Emote is a Sprite2D

func _ready() -> void:
	# Hide the emote bubble by default when the scene loads
	if emote:
		emote.hide()

# The Player script requires this exact function name to work!
func interact() -> void:
	print("Player interacted with Friendgirl!")
	
	# TODO: Trigger your dialogue plugin/text box here
	
	# Emit this when the dialogue finishes so ArenaLocks can open
	dialogue_finished.emit()

# We will connect the TriggerZone to these below:
func _on_trigger_zone_area_entered(area: Area2D) -> void:
	if area.name == "InteractionBox" and emote:
		emote.show()

func _on_trigger_zone_area_exited(area: Area2D) -> void:
	if area.name == "InteractionBox" and emote:
		emote.hide()
