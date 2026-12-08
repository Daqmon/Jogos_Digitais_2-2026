extends Node2D

signal dialogue_finished

# 1. Preload your portraits just like you did for the Rival
var friendgirl_face = preload("res://npcs/friendgirl/sprites/friendgirl_portrait.png") 
var player_face = preload("res://player/sprites/player_portrait.png")

var player_node: Node2D = null
var has_interacted: bool = false
var dialogue_completed: bool = false

func interact() -> void:
	if has_interacted:
		return
	has_interacted = true
	
	# Disable interaction and emote permanently for this scene instance
	$TriggerZone.set_deferred("monitorable", false)
	$TriggerZone.set_deferred("monitoring", false)
	$EmoteZone.set_deferred("monitoring", false)
	$Emote.visible = false
	$Emote.stop()
	
	var target_player = player_node if player_node else get_tree().get_first_node_in_group("player")
	
	var conversation: Array[Dictionary] = [
		{"portrait": friendgirl_face, "text": "Ah! NAITO!"},
		{"portrait": player_face, "text": "?!"},
		{"portrait": friendgirl_face, "text": "Quero dizer... Oi, Naito. Tranquilo?"},
		{"portrait": player_face, "text": "Tranquilo...?"},
		{"portrait": player_face, "text": "As aulas foram canceladas. O que cê tá fazendo aqui?"},
		{"portrait": friendgirl_face, "text": "Bem... eu... é..."},
		{"portrait": friendgirl_face, "text": "Soube que a escola estava sendo atacada e então vim ajudar."},
		{"portrait": player_face, "text": "Você não é do clube de artes marciais e espadas."},
		{"portrait": player_face, "text": "Quem é você?"},
		{"portrait": friendgirl_face, "text": "N-não lembra de mim? Como pode!"},
		{"portrait": friendgirl_face, "text": "Já te dei 'oi' umas dez vezes. Você até mexeu a cabeça como resposta!"},
		{"portrait": friendgirl_face, "text": "Nunca reparou em mim? Nem por um instantezinho?"},
		{"portrait": friendgirl_face, "text": "Droga!"},
		{"portrait": player_face, "text": "..."},
		{"portrait": player_face, "text": "..."},
		{"portrait": player_face, "text": "Tá certo... Olha, tenho que voltar lá dentro."},
		{"portrait": player_face, "text": "Preciso encontrar o meu videogame. E, dependendo do caso, até parar essa maldiç-"},
		{"portrait": friendgirl_face, "text": "Eu sei onde tá o seu videogame."},
		{"portrait": player_face, "text": "É? Como sabe?"},
		{"portrait": friendgirl_face, "text": "Eu vi você emprestando pra alguém da minha sala."},
		{"portrait": player_face, "text": "Você é da sala do Jou?"},
		{"portrait": friendgirl_face, "text": "Não sabe nem qual é a minha sala..."},
		{"portrait": friendgirl_face, "text": "Estudamos na mesma escola há sete anos..."},
		{"portrait": friendgirl_face, "text": "Enfim! Esse Jou deixou o seu jogo em uma das mesas do refeitório."},
		{"portrait": friendgirl_face, "text": "Acabou indo pro achados e perdidos."},
		{"portrait": friendgirl_face, "text": "Eu queria ter pego para poder te entregar depois, mas-"},
		{"portrait": player_face, "text": "Achados e perdidos..."},
		{"portrait": player_face, "text": "Fica no porão."},
		{"portrait": player_face, "text": "Tô com um mau pressentimento."},
		{"portrait": friendgirl_face, "text": "Espere!"},
		{"portrait": friendgirl_face, "text": "Realmente posso ajudar. Não sou de nenhum clube de luta..."},
		{"portrait": friendgirl_face, "text": "Mas sou a líder do clube das artes obscuras da felicidade e discórdia."},
		{"portrait": player_face, "text": "É o quê?"},
		{"portrait": friendgirl_face, "text": "Só me dá um segundo!"},
		{"portrait": friendgirl_face, "text": "..."},
		{"portrait": friendgirl_face, "text": "Feito! Isso vai te ajudar."},
		{"portrait": player_face, "text": "Huh. Nada mal. Valeu."},
		{"portrait": friendgirl_face, "text": "D-E N-A-D-A."},
		{"portrait": friendgirl_face, "text": "E lembre-se do nome da habilidade que hoje salvou a sua vida!"},
		{"portrait": friendgirl_face, "text": "É..."},
		{"portrait": friendgirl_face, "text": "A Incrível Bênção das Artes Obscuras da CAMILE!"},
		{"portrait": player_face, "text": "... Tá certo. Obrigado, Camile."},
		{"portrait": friendgirl_face, "text": "YES!"},
		{"portrait": friendgirl_face, "text": "Ahem. Tá, vá! Ande logo antes que o prédio desabe!"},
		{"portrait": friendgirl_face, "text": "Pra mim já deu."},
		{"portrait": friendgirl_face, "text": "Essa conver- magia acabou com a minha energia."},
		{"portrait": friendgirl_face, "text": "Adeus!"},
		{"portrait": player_face, "text": "Adeus."},
	]
	
	# 3. Start the dialogue UI
	DialogueManager.start_dialogue(conversation)
	await DialogueManager.dialogue_finished
	
	# 2. APPLY THE UPGRADE TO OUR LOCKED VARIABLE (once per run)
	if target_player and not PlayerManager.camile_buff_granted:
		PlayerManager.camile_buff_granted = true
		PlayerManager.max_health += 1
		PlayerManager.current_health = PlayerManager.max_health
		
		target_player.health.max_health = PlayerManager.max_health
		target_player.health.current_health = PlayerManager.max_health
		
		# 3. USE THE HARD RESET (Now 100% crash-free!)
		# This bypasses the broken tween overlap and forces the HUD
		# to do its beautiful pop-in intro animation for all hearts!
		target_player.hud._displayed_health = -1
		target_player.hud.bind_health(target_player.health)
		target_player.play_blessing_effect()
		target_player.hud.play_health_upgrade_glow()
		
	dialogue_completed = true
	dialogue_finished.emit()

# --- Your exact Emote animations from the Rival ---
func _on_emote_zone_body_entered(body: Node2D) -> void:
	if has_interacted:
		return
	if body.name == "Player":
		player_node = body
		$Emote.visible = true
		$Emote.play("intro")

func _on_emote_zone_body_exited(body: Node2D) -> void:
	if has_interacted:
		return
	if body.name == "Player":
		player_node = null
		$Emote.play("outro")

func _on_emote_animation_finished() -> void:
	if $Emote.animation == "intro":
		$Emote.play("default")
	if $Emote.animation == "outro":
		$Emote.visible = false
		$Emote.stop()
