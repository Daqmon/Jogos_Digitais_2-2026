class_name PlayerStateAttack extends PlayerState

@export var combo_time_window : float = 0.33
@export var speed : float = 75.0
@export var combo_cooldown : float = 0.12
var combo_cooldown_timer : float = 0.0
var timer : float = 0
var combo : int = 0
var attack_anims : Array[String] = [ "attack", "attack_2", "attack_3" ]
var dash_buffered : bool = false
var jump_buffered : bool = false

@onready var attack_sprite_2d : Sprite2D = %AttackSprite2D

func init() -> void:
	attack_sprite_2d.visible = false
	pass
	
func enter() -> void:
	dash_buffered = false
	jump_buffered = false
	player.animation_player.animation_finished.connect( _on_animation_finished )
	do_attack()
	
func exit() -> void:
	timer = 0
	combo = 0
	player.animation_player.animation_finished.disconnect( _on_animation_finished )
	next_state = null
	attack_sprite_2d.visible = false
	player.attack_area.set_active(false)
	pass 
	
func handle_input( _event : InputEvent ) -> PlayerState:
	if _event.is_action_pressed( "attack" ):
		timer = combo_time_window
	elif _event.is_action_pressed( "dash" ):
		dash_buffered = true
	elif _event.is_action_pressed( "up" ) or _event.is_action_pressed( "jump" ):
		jump_buffered = true
		
	return next_state
	
func process( delta : float ) -> PlayerState:
	timer -= delta
	return next_state
	
func physics_process( _delta : float ) -> PlayerState:
	if player.is_on_floor():
		player.velocity.x = 0
	else:
		player.velocity.x = player.direction.x * speed
	return null
	
func do_attack() -> void:
	player.attack_sound.play()
	player.animation_player.play( attack_anims[ combo ] )
	player.attack_area.activate()

func _end_attack() -> void:
	# 1. Check evasive buffers first to break out of the combo smoothly
	if dash_buffered:
		var input_dir = Input.get_axis("left", "right")
		if input_dir != 0:
			player.direction.x = input_dir
			player.facing_direction = input_dir
			# Update the sprite flip (adjust if your sprite defaults to facing left)
			player.get_node("Sprite2D").flip_h = (input_dir < 0) 
		
		next_state = dash 
		return
		
	if jump_buffered and player.is_on_floor():
		combo_cooldown_timer = combo_cooldown 
		next_state = jump 
		return

	# 2. If we just finished the final swing of the combo:
	if combo == attack_anims.size() - 1:
		combo_cooldown_timer = combo_cooldown 
		next_state = idle if player.is_on_floor() else fall
		return
		
	# 3. Otherwise, if there is still input buffered, continue combo:
	if timer > 0:
		combo += 1 
		do_attack()
	# 4. Otherwise, the player stopped pressing the button:
	else :
		next_state = idle if player.is_on_floor() else fall
		
func _on_animation_finished( anim_name : String ) -> void:
	if anim_name == attack_anims[ combo ]:
		_end_attack()
		
func _physics_process( delta : float ) -> void:
	combo_cooldown_timer = maxf( combo_cooldown_timer - delta, 0.0 )

func can_attack() -> bool:
	return combo_cooldown_timer <= 0.0
