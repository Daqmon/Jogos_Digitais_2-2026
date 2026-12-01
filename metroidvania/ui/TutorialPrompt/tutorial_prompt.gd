extends CanvasLayer

# The list of messages to show in order
@export var messages : Array[String] = [
	"[A] [D] - Mover\nPressione [W] para continuar",
	"[J] - Atacar\n[K] - Pular\n[L] - Desviar",
	"Pressione [J] rapidamente para usar ataques sequenciais",
	"Aperte [S] + [K] (pulo) para descer de plataformas"
]

var current_index : int = 0

# Adjust this path if your Label is named differently or placed elsewhere
@onready var label: Label = $PanelContainer/Label

func _ready() -> void:
	if messages.size() > 0:
		label.text = messages[0]
		visible = true
		set_process_input(true)
	else:
		visible = false # Failsafe if the array is empty
		set_process_input(false)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("up"):
		current_index += 1
		
		# If there are still messages left, update the text
		if current_index < messages.size():
			label.text = messages[current_index]
		# If we ran out of messages, close the prompt
		else:
			visible = false
			set_process_input(false)
