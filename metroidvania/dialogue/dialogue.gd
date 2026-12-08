extends CanvasLayer

@onready var portrait: TextureRect = $Portrait
@onready var dialogue_text: RichTextLabel = $DialogueText
@onready var hint_label: Label = $HintLabel

func _ready() -> void:
	hide()
	# The UI tells the manager: "I exist, send data to me!"
	DialogueManager.dialogue_ui = self

# We will call this function from the Manager
func show_dialogue(character_portrait: Texture2D, text: String) -> void:
	portrait.texture = character_portrait
	dialogue_text.text = text
	if hint_label:
		hint_label.text = "[%s] Avançar  |  [%s] Pular" % [
			_get_action_key_name("up"),
			_get_action_key_name("pause")
		]
	show()

const KEY_NAMES : Dictionary = {
	"Escape": "ESC", "Space": "ESPAÇO", "Left": "←", "Right": "→", "Up": "↑", "Down": "↓",
}

func _get_action_key_name(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key_name: String = event.as_text_physical_keycode()
			return KEY_NAMES.get(key_name, key_name)
	return String(action)
