extends Node2D

@export var portrait : Texture2D
@export var dialogue_lines : Array[String]


func interact() -> void:
	print("The Rival's interact function was triggered!")
	if dialogue_lines.size() > 0:
		DialogueManager.start_dialogue(portrait, dialogue_lines)

func _on_emote_zone_body_entered(body: Node2D) -> void:
	print("Something entered! It is named: ", body.name)
	if body.name == "Player":
		$Emote.visible = true
		$Emote.play("intro")


func _on_emote_zone_body_exited(body: Node2D) -> void:
	print("It worked again")
	if body.name == "Player":
		$Emote.play("outro")


func _on_emote_animation_finished() -> void:
	if $Emote.animation == "intro":
		$Emote.play("default")
	if $Emote.animation == "outro":
		$Emote.visible = false
		$Emote.stop()
