class_name PlayerStateJump extends PlayerState

@export var jump_velocity : float = 450.0

func init() -> void:
	pass
	
func enter() -> void:
	player.jump_sound.pitch_scale = randf_range(0.8, 1.2)
	player.jump_sound.play()
	player.animation_player.play( "jump" )
	player.animation_player.pause()
	player.velocity.y = -jump_velocity
	
	if not Input.is_action_pressed("jump") and not Input.is_action_pressed("up"):
		player.velocity.y *= 0.5 # Cuts the jump height in half
	
func exit() -> void:
	pass
	
func handle_input( event : InputEvent ) -> PlayerState:
	if event.is_action_pressed( "attack" ):
		return jump_attack
	if event.is_action_pressed( "dash" ) and dash.can_dash():
		return dash
		
	if event.is_action_released("jump") or event.is_action_released("up"):
		if player.velocity.y < 0:
			player.velocity.y *= 0.5
			
	return next_state
	
func process( _delta : float ) -> PlayerState:
	set_jump_frame()
	return next_state
	
func physics_process( _delta : float ) -> PlayerState:
	if player.is_on_floor():
		return idle
	elif player.velocity.y >= 0:
		return fall
		
	player.velocity.x = player.direction.x * player.move_speed
	return next_state
	
func set_jump_frame() -> void:
	# separates the jumping and falling animation frames
	var frame : float = remap( player.velocity.y, -jump_velocity, 0.0, 0.0, 0.5 )
	player.animation_player.seek( frame, true )
	pass
