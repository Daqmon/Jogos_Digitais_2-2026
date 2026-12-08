class_name PlayerStateDash extends PlayerState

@export var min_dash_duration : float = 0.11 # The shortest possible tap dash
@export var max_dash_duration : float = 0.20 # The longest possible held dash
@export var dash_speed : float = 480.0
@export var dash_cooldown : float = 0.25
@export var ghost_interval : float = 0.04
var ghost_timer : float = 0.0

var attack_buffered : bool = false

var timer : float = 0.0
var cooldown_timer : float = 0.0
var air_dash_used : bool = false
var previous_gravity_multiplier : float = 1.0

func init() -> void:
	pass

func enter() -> void:
	attack_buffered = false
	timer = max_dash_duration
	player.animation_player.play( "dash" )
	previous_gravity_multiplier = player.gravity_multiplier
	
	var smoke = player.get_node("DashSmoke")
	
	if player.is_on_floor():
		smoke.flip_h = player.sprite_2d.flip_h
		var x_offset = -15 * player.facing_direction 
		var y_offset = -15 
		player.dash_sound.play()
		smoke.global_position = player.global_position + Vector2(x_offset, y_offset)
		smoke.play("dash_puff")
	else:
		smoke.flip_h = not player.sprite_2d.flip_h
		var x_offset = -15 * player.facing_direction
		var y_offset = -12
		player.dash_sound.play()
		smoke.global_position = player.global_position + Vector2(x_offset, y_offset)
		smoke.play("air_puff")
	
	smoke.visible = true
	
	if not player.is_on_floor():
		# flat air dash: no gravity, no vertical movement
		air_dash_used = true
		player.gravity_multiplier = 0.0
		player.velocity.y = 0.0

func exit() -> void:
	cooldown_timer = dash_cooldown
	player.gravity_multiplier = previous_gravity_multiplier
	player.velocity.x = player.direction.x * player.move_speed
	next_state = null

func handle_input( _event : InputEvent ) -> PlayerState:
	if _event.is_action_pressed("attack"): 
		attack_buffered = true
	return null

func process( _delta : float ) -> PlayerState:
	return next_state

func physics_process( delta : float ) -> PlayerState:
	timer -= delta
	player.velocity.x = player.facing_direction * dash_speed
	
	ghost_timer -= delta
	if ghost_timer <= 0.0:
		spawn_ghost()
		ghost_timer = ghost_interval
		
	var time_elapsed = max_dash_duration - timer
	# If we passed the minimum time and the player let go of the button, cut it short
	if time_elapsed >= min_dash_duration and not Input.is_action_pressed("dash"):
		timer = 0.0
	
	if timer <= 0.0:
		if attack_buffered or attack.release_charged_pending:
			return attack
		return idle if player.is_on_floor() else fall
		
	return null

# Other states call this before switching to dash
func can_dash() -> bool:
	if cooldown_timer > 0.0:
		return false
	return player.is_on_floor() or not air_dash_used

# Built-in Godot callback (not the state machine's physics_process).
# It runs on every state node, so the cooldown and air-dash reset keep
# working while another state is active.
func _physics_process( delta : float ) -> void:
	cooldown_timer = maxf( cooldown_timer - delta, 0.0 )
	if player.is_on_floor():
		air_dash_used = false
		
func spawn_ghost() -> void:
	var ghost = Sprite2D.new()
	
	# Copy the spritesheet and exact frame from your standard Sprite2D
	ghost.texture = player.sprite_2d.texture
	ghost.hframes = player.sprite_2d.hframes
	ghost.vframes = player.sprite_2d.vframes
	ghost.frame = player.sprite_2d.frame
	
	# Match the player's position and direction
	ghost.global_position = player.sprite_2d.global_position
	ghost.flip_h = player.sprite_2d.flip_h
	
	# Optional: Tint the ghost blue and start it at 40% opacity
	ghost.modulate = Color(0.5, 0.5, 1.0, 0.4) 

	# Add it to the main scene tree so it stays behind as the player moves
	player.get_tree().current_scene.add_child(ghost)

	# Use a Tween to fade the alpha (opacity) to 0 over 0.3 seconds, then delete it
	var tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.15)
	tween.parallel().tween_property(ghost, "scale", Vector2(0.8, 0.8), 0.15)
	tween.tween_callback(ghost.queue_free)
