class_name ControlsPanel extends PanelContainer

signal closed

# [ label, [ input actions ], is_combo (optional) ]
const ROWS : Array = [
	[ "MOVER", [ "left", "right" ] ],
	[ "MIRAR ATAQUE", [ "up", "down" ] ],
	[ "PULAR", [ "jump" ] ],
	[ "DESCER", [ "down", "jump" ], true ],
	[ "ATACAR", [ "attack" ] ],
	[ "DESVIAR", [ "dash" ] ],
	[ "INTERAGIR", [ "up" ] ],
	[ "PAUSAR", [ "pause" ] ],
]
const KEY_NAMES : Dictionary = {
	"Escape": "ESC", "Space": "ESPAÇO", "Left": "←", "Right": "→", "Up": "↑", "Down": "↓",
	"Shift": "SHIFT", "Ctrl": "CTRL", "Enter": "ENTER",
}

@onready var rows_container : VBoxContainer = %RowsContainer
@onready var charge_hint : Label = %ChargeHint
@onready var back_button : Button = %BackButton

func _ready() -> void:
	for row in ROWS:
		var is_combo : bool = row.size() > 2 and row[ 2 ]
		rows_container.add_child( _build_row( row[ 0 ], row[ 1 ], is_combo ) )
	if charge_hint:
		var atk_keys := _get_key_names( "attack" )
		charge_hint.text = "SEGURE %s: ATAQUE CARREGADO" % "/".join( atk_keys )
	back_button.pressed.connect( close )

func open() -> void:
	show()
	back_button.grab_focus()

func close() -> void:
	hide()
	closed.emit()

func _unhandled_input( event: InputEvent ) -> void:
	if visible and event.is_action_pressed( "ui_cancel" ):
		get_viewport().set_input_as_handled()
		close()

func _build_row( label_text : String, actions : Array, is_combo : bool = false ) -> HBoxContainer:
	var row : HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override( "separation", 4 )
	var label : Label = Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child( label )

	var primary_keys : Array[String] = []
	var secondary_keys : Array[String] = []
	for action in actions:
		var keys : Array[String] = _get_key_names( action )
		primary_keys.append( keys[ 0 ] if keys.size() > 0 else "?" )
		if keys.size() > 1:
			secondary_keys.append( keys[ 1 ] )

	for i in primary_keys.size():
		if is_combo and i > 0:
			row.add_child( _build_symbol( "+" ) )
		row.add_child( _build_keycap( primary_keys[ i ], false ) )

	if secondary_keys.size() == actions.size():
		row.add_child( _build_symbol( "/" ) )
		for i in secondary_keys.size():
			if is_combo and i > 0:
				row.add_child( _build_symbol( "+" ) )
			row.add_child( _build_keycap( secondary_keys[ i ], true ) )

	return row

func _build_symbol( text : String ) -> Label:
	var lbl : Label = Label.new()
	lbl.text = text
	lbl.add_theme_color_override( "font_color", Color( 0.6, 0.56, 0.66 ) )
	return lbl

func _build_keycap( key_text : String, is_secondary : bool = false ) -> PanelContainer:
	var cap : PanelContainer = PanelContainer.new()
	var style : StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color( 0.65, 0.62, 0.7 ) if is_secondary else Color( 0.91, 0.88, 0.8 )
	style.border_color = Color( 0.36, 0.32, 0.42 ) if is_secondary else Color( 0.45, 0.4, 0.36 )
	style.border_width_bottom = 2
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 2
	style.content_margin_bottom = 1
	style.anti_aliasing = false
	cap.add_theme_stylebox_override( "panel", style )
	cap.custom_minimum_size = Vector2( 20, 0 )
	var label : Label = Label.new()
	label.text = key_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override( "font_color", Color( 0.063, 0.04, 0.094 ) )
	cap.add_child( label )
	return cap

func _get_key_names( action : StringName ) -> Array[String]:
	var result : Array[String] = []
	for event in InputMap.action_get_events( action ):
		if event is InputEventKey:
			var code : int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			var key_name : String = OS.get_keycode_string( code )
			result.append( KEY_NAMES.get( key_name, key_name.to_upper() ) )
	return result
