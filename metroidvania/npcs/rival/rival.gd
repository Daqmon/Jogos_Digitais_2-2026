extends Node2D

@export var portrait : Texture2D
@export var dialogue_lines : Array[String]

var rival_face = preload("res://npcs/rival/sprites/Rival-portrait.png")
var player_face = preload("res://player/sprites/player_portrait.png")


func interact() -> void:
	var conversation: Array[Dictionary] = [
		{"portrait": rival_face, "text": "Finalmente. Olha só quem resolveu aparecer."},
		{"portrait": player_face, "text": "Hm?"},
		{"portrait": rival_face, "text": "Ande logo! Vai ficar aí com essa cara até quando?"},
		{"portrait": rival_face, "text": "Parece até que você não se importa com as vidas dos nossos colegas."},
		{"portrait": player_face, "text": "Vidas?"},
		{"portrait": player_face, "text": "Eu vim buscar o meu videogame que eu tinha deixado com o Jou."},
		{"portrait": rival_face, "text": "Er..."},
		{"portrait": rival_face, "text": "É bem a sua cara mesmo tentar utilizar o humor a fim de amenizar uma situação pavorosa."},
		{"portrait": rival_face, "text": "Bem, eu não espararia menos do meu rival."},
		{"portrait": rival_face, "text": "Mas é sério, não temos tempo a parder!"},
		{"portrait": player_face, "text": "..."},
		{"portrait": rival_face, "text": "..."},
		{"portrait": rival_face, "text": "Você não tá vendo que a escola está completamente amaldiçoada?"},
		{"portrait": player_face, "text": "..."},
		{"portrait": player_face, "text": "Ah, é?"},
		{"portrait": rival_face, "text": "Pensei que você veio pois ficou sabendo que a escola estava sendo atacada por algum tipo de ser sobrenatural!"},
		{"portrait": rival_face, "text": "Afinal, todos sabem que nós dois somos os melhores lutadores desta escola!"},
		{"portrait": player_face, "text": "Mas que droga. Só queria poder jogar o novo Super Theft Simulator VI."},
		{"portrait": player_face, "text": "Acabei de comprar o cartucho novo e-"},
		{"portrait": rival_face, "text": "Depois! Agora temos que correr para acabar com a raiz do mal."},
		{"portrait": rival_face, "text": "Que está assolando a nossa bela escola enquanto falamos!"},
		{"portrait": player_face, "text": "Mas peraí."},
		{"portrait": player_face, "text": "Cê tava me esperando aqui fora enquanto as pessoas estavam sendo atacadas aí dentro?"},
		{"portrait": rival_face, "text": "Ah-"},
		{"portrait": rival_face, "text": "Não tem com o que se preocupar."},
		{"portrait": rival_face, "text": "A escola foi completamente evacuada assim que tudo isso começou. Já faz uma meia hora."},
		{"portrait": rival_face, "text": "(Vejo que você ainda possui apreço pela vida alheia. Ao menos isso...)"},
		{"portrait": player_face, "text": "?"},
		{"portrait": rival_face, "text": "Ahem. Talvez eu devesse ter dito 'futuro profissional dos nossos colegas'"},
		{"portrait": rival_face, "text": "Enfim. A entidade surgiu de repente e o seu ponto de origem ainda é desconhecido."},
		{"portrait": rival_face, "text": "Seja onde for, de lá ela parece estar emanando uma aura maldita capaz de manifestar aberrações sobrenaturais!"},
		{"portrait": rival_face, "text": "Proponho que nos separemos e busquemos pelo núcleo desta catástrofe."},
		{"portrait": player_face, "text": "Tá bem. Vou dar uma olhada na sala do Jou primeiro."},
		{"portrait": rival_face, "text": "Perfeito, você cuida das salas deste andar então!"},
		{"portrait": rival_face, "text": "Vamos lá!"}
	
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
