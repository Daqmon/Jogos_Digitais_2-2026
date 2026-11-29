class_name PlayerStateRun extends PlayerState

@export var accel_time : float = 0.2

func init() -> void:
	pass
	
func enter() -> void:
	player.animation_player.play( "run" )
	pass
	
func exit() -> void:
	pass
	
func handle_input( _event : InputEvent ) -> PlayerState:
	if _event.is_action_pressed( "attack" ) and attack.can_attack():
		return attack
	elif _event.is_action_pressed( "jump" ):
		return jump
	if _event.is_action_pressed( "dash" ) and dash.can_dash():
		return dash
	return next_state
	
func process( _delta : float ) -> PlayerState:
	if player.direction.x == 0:
		return idle
	# Using 0.5 instead of 0 may avoid some joystick related problems on controllers
	elif player.direction.y > 0.5:
		return crouch
	return next_state
	
func physics_process( _delta : float ) -> PlayerState:
	player.velocity.x = player.direction.x * player.move_speed
	if player.is_on_floor() == false:
		return fall
	return next_state
