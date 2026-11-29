extends Node2D

@export var portrait : Texture2D
@export var dialogue_lines : Array[String]

var rival_face = preload("res://npcs/rival/sprites/Rival-portrait.png")
var player_face = preload("res://player/sprites/player_portrait.png")


func interact() -> void:
	var conversation: Array[Dictionary] = [
		{"portrait": rival_face, "text": "Boa tarde"},
		{"portrait": player_face, "text": "Que que tem de bom?"},
		{"portrait": rival_face, "text": "Então fodase"}
	]
	
	DialogueManager.start_dialogue(conversation)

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
