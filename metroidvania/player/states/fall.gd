class_name PlayerStateFall extends PlayerState

@export var fall_gravity_multiplier : float = 1.3
@export var hard_fall_velocity : float = 500.0
var highest_fall_speed : float = 0.0

func init() -> void:
	pass
	
func enter() -> void:
	player.animation_player.play( "jump" )
	player.animation_player.pause()
	player.gravity_multiplier = fall_gravity_multiplier
	
func exit() -> void:
	player.gravity_multiplier = 1.0
	pass
	
func handle_input( _event : InputEvent ) -> PlayerState:
	if _event.is_action_pressed( "attack" ):
		return attack
	if _event.is_action_pressed( "dash" ) and dash.can_dash():
		return dash
	return next_state
	
func process( _delta : float ) -> PlayerState:
	set_jump_frame()
	return next_state
	
func physics_process( _delta : float ) -> PlayerState:
	if player.is_on_floor():
		# 1. Print the speed to the Output console at the bottom of the screen
		print("Landed! Highest fall speed was: ", highest_fall_speed)
		
		if highest_fall_speed >= hard_fall_velocity:
			print("Triggering smoke effect!") # 2. Check if the threshold passed
			player.trigger_land_smoke()
			
		highest_fall_speed = 0.0
		
		# Route to the correct grounded state based on input
		if player.direction.x != 0:
			return run 
		else:
			return idle
	
	player.velocity.x = player.direction.x * player.move_speed
	highest_fall_speed = player.velocity.y
	return next_state

	
func set_jump_frame() -> void:
	# separates the jumping and falling animation frames
	var frame : float = remap( player.velocity.y, 0.0, player.max_fall_velocity, 0.5, 1.0 )
	player.animation_player.seek( frame, true )
	pass
