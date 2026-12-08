class_name PlayerStateFall extends PlayerState

@export var fall_gravity_multiplier : float = 1.3
@export var hard_fall_velocity : float = 500.0
@export var jump_buffer_time : float = 0.1
var highest_fall_speed : float = 0.0
var jump_buffer_timer : float = 0.0

func init() -> void:
	pass
	
func enter() -> void:
	jump_buffer_timer = 0.0
	player.animation_player.play( "jump" )
	player.animation_player.pause()
	set_jump_frame()
	player.gravity_multiplier = fall_gravity_multiplier
	
func exit() -> void:
	player.gravity_multiplier = 1.0
	pass
	
func handle_input( _event : InputEvent ) -> PlayerState:
	if _event.is_action_pressed( "jump" ):
		if jump.can_jump():
			return jump
		jump_buffer_timer = jump_buffer_time
		return next_state

	if _event.is_action_pressed( "attack" ) and attack.can_attack():
		return attack
	elif _event.is_action_pressed( "dash" ) and dash.can_dash():
		return dash
		
	return next_state
	
func process( _delta : float ) -> PlayerState:
	set_jump_frame()
	return next_state
	
func physics_process( _delta : float ) -> PlayerState:
	jump_buffer_timer = maxf( jump_buffer_timer - _delta, 0.0 )
	if player.is_on_floor():
		print("Landed! Highest fall speed was: ", highest_fall_speed)
		
		if highest_fall_speed >= hard_fall_velocity:
			print("Triggering smoke effect!") 
			player.trigger_land_smoke()
			
		highest_fall_speed = 0.0
		
		if jump_buffer_timer > 0.0:
			jump_buffer_timer = 0.0
			return jump
		
		if player.direction.x != 0:
			return run 
		else:
			return idle
	
	player.velocity.x = player.direction.x * player.move_speed
	highest_fall_speed = player.velocity.y
	return next_state

func set_jump_frame() -> void:
	var frame : float = remap( player.velocity.y, 0.0, player.max_fall_velocity, 0.5, 1.0 )
	player.animation_player.seek( frame, true )
	pass
