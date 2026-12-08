class_name PlayerStateAttack extends PlayerState

enum AttackDir { FORWARD, UP, DOWN, CHARGED }

@export var recoil_force : float = 120.0
@export var charged_recoil_force : float = 165.0
@export var pogo_velocity : float = 380.0
@export var attack_cooldown : float = 0.08
@export var charge_start_delay : float = 0.22
@export var charge_time : float = 0.65

var attack_cooldown_timer : float = 0.0
var recoil_timer : float = 0.0
var dash_buffered : bool = false
var jump_buffered : bool = false
var current_dir : AttackDir = AttackDir.FORWARD
var hit_landed : bool = false

# Charge attack state (Hollow Knight Great Slash style)
var charge_hold_timer : float = 0.0
var is_charged : bool = false
var release_charged_pending : bool = false
var _was_holding_attack : bool = false
var _particle_timer : float = 0.0
var _pulse_time : float = 0.0

@onready var attack_sprite_2d : Sprite2D = %AttackSprite2D

func init() -> void:
	attack_sprite_2d.visible = false

func enter() -> void:
	dash_buffered = false
	jump_buffered = false
	hit_landed = false
	recoil_timer = 0.0
	if not player.animation_player.animation_finished.is_connected( _on_animation_finished ):
		player.animation_player.animation_finished.connect( _on_animation_finished )
	do_attack()

func exit() -> void:
	if player.animation_player.animation_finished.is_connected( _on_animation_finished ):
		player.animation_player.animation_finished.disconnect( _on_animation_finished )
	next_state = null
	attack_sprite_2d.visible = false
	attack_sprite_2d.rotation = 0.0
	attack_sprite_2d.scale = Vector2.ONE
	attack_sprite_2d.modulate = Color.WHITE
	player.sprite_2d.position = Vector2( 0.0, -39.0 )
	player.attack_sound.pitch_scale = 0.54
	player.attack_area.set_active( false )

func handle_input( _event : InputEvent ) -> PlayerState:
	if _event.is_action_pressed( "dash" ):
		dash_buffered = true
	elif _event.is_action_pressed( "jump" ):
		jump_buffered = true
	elif _event.is_action_released( "jump" ):
		# Keep variable jump height responsive even when attacking mid-jump
		if current_dir != AttackDir.DOWN and player.velocity.y < 0.0:
			player.velocity.y *= 0.5
	return next_state

func process( delta : float ) -> PlayerState:
	recoil_timer = maxf( recoil_timer - delta, 0.0 )
	return next_state

func physics_process( _delta : float ) -> PlayerState:
	# Do NOT override recoil velocity until the brief knockback finishes.
	if recoil_timer <= 0.0:
		player.velocity.x = player.direction.x * player.move_speed
	return null

func do_attack() -> void:
	hit_landed = false
	attack_sprite_2d.visible = false
	attack_sprite_2d.modulate = Color.WHITE

	if release_charged_pending:
		release_charged_pending = false
		current_dir = AttackDir.CHARGED
		player.sprite_2d.position = Vector2( 0.0, -39.0 )
		# Brief air hang on charged slash (like Hollow Knight Great Slash)
		if not player.is_on_floor() and player.velocity.y > 40.0:
			player.velocity.y = 40.0
		attack_sprite_2d.position = Vector2( 44.0 * player.facing_direction, 26.0 )
		attack_sprite_2d.rotation = 0.0
		attack_sprite_2d.scale = Vector2( 1.45, 1.3 )
		attack_sprite_2d.flip_h = ( player.facing_direction < 0 )
		attack_sprite_2d.modulate = Color( 1.4, 1.2, 0.55, 1.0 )
		player.attack_sound.pitch_scale = 0.38
		player.attack_sound.play()
		player.animation_player.play( "attack_charged" )
		player.animation_player.advance( 0 )
		player.attack_area.activate( 0.15 )
		return

	if Input.is_action_pressed( "up" ):
		current_dir = AttackDir.UP
	elif Input.is_action_pressed( "down" ) and not player.is_on_floor():
		current_dir = AttackDir.DOWN
	else:
		current_dir = AttackDir.FORWARD

	player.attack_sound.pitch_scale = 0.54
	player.attack_sound.play()

	match current_dir:
		AttackDir.UP:
			# Align ataquescimabaixo-Sheet row 0 (feet at y=70, body x=49) with idle/run (feet at y=87, body x=44)
			player.sprite_2d.position = Vector2( -5.0 * player.facing_direction, -22.0 )
			player.animation_player.play( "attack_up" )
		AttackDir.DOWN:
			# Align ataquescimabaixo-Sheet row 1 (body y_top=37, x=47) with idle/run (body y_top=52, x=44)
			player.sprite_2d.position = Vector2( -3.0 * player.facing_direction, -24.0 )
			player.animation_player.play( "attack_down" )
		AttackDir.FORWARD:
			player.sprite_2d.position = Vector2( 0.0, -39.0 )
			player.animation_player.play( "attack" )

	player.animation_player.advance( 0 )
	player.attack_area.activate()

func _end_attack() -> void:
	# If player released a full charge right before the swing ended, fire it next
	if release_charged_pending:
		do_attack()
		return

	# 1. Check evasive buffers first to break out of the attack smoothly
	if dash_buffered and dash.can_dash():
		var input_dir = Input.get_axis( "left", "right" )
		if input_dir != 0:
			player.direction.x = input_dir
			player.facing_direction = input_dir
			player.attack_area.flip( input_dir )
			player.sprite_2d.flip_h = ( input_dir < 0 )
			attack_sprite_2d.flip_h = ( input_dir < 0 )
		attack_cooldown_timer = attack_cooldown
		next_state = dash
		return

	if jump_buffered and jump.can_jump():
		attack_cooldown_timer = attack_cooldown
		next_state = jump
		return

	# 2. Return straight to normal movement once the single swing ends
	attack_cooldown_timer = attack_cooldown
	if player.is_on_floor():
		next_state = run if player.direction.x != 0 else idle
	else:
		next_state = fall

func _on_animation_finished( anim_name : String ) -> void:
	if anim_name in [ "attack", "attack_up", "attack_down", "attack_charged" ]:
		_end_attack()

func _physics_process( delta : float ) -> void:
	attack_cooldown_timer = maxf( attack_cooldown_timer - delta, 0.0 )
	_update_charge( delta )

func _update_charge( delta : float ) -> void:
	if player == null:
		return
	if player.health.is_dead() or player.current_state == stun or DialogueManager.is_active:
		cancel_charge()
		return

	if Input.is_action_pressed( "attack" ):
		_was_holding_attack = true
		charge_hold_timer += delta
		if charge_hold_timer >= charge_start_delay:
			var elapsed : float = charge_hold_timer - charge_start_delay
			var progress : float = clampf( elapsed / maxf( charge_time, 0.01 ), 0.0, 1.0 )
			_particle_timer -= delta

			if progress >= 1.0:
				if not is_charged:
					is_charged = true
					player.on_charge_ready()
				_pulse_time += delta * 12.0
				var glow : float = 0.5 + 0.5 * sin( _pulse_time )
				player.sprite_2d.self_modulate = Color(
					lerpf( 1.05, 1.35, glow ),
					lerpf( 1.0, 1.22, glow ),
					lerpf( 0.85, 0.7, glow ),
					1.0
				)
				if _particle_timer <= 0.0:
					player.spawn_charge_particle( true )
					_particle_timer = 0.1
			else:
				player.sprite_2d.self_modulate = Color(
					1.0 + progress * 0.18,
					1.0 + progress * 0.14,
					1.0 + progress * 0.05,
					1.0
				)
				if _particle_timer <= 0.0:
					player.spawn_charge_particle( false )
					_particle_timer = 0.09
	elif _was_holding_attack:
		_was_holding_attack = false
		if is_charged:
			is_charged = false
			charge_hold_timer = 0.0
			_pulse_time = 0.0
			player.sprite_2d.self_modulate = Color.WHITE
			release_charged_pending = true
			if player.current_state in [ idle, run, crouch, jump, fall ]:
				player.change_state( self )
		else:
			cancel_charge()

func cancel_charge() -> void:
	charge_hold_timer = 0.0
	is_charged = false
	release_charged_pending = false
	_was_holding_attack = false
	_particle_timer = 0.0
	_pulse_time = 0.0
	if player and player.sprite_2d:
		player.sprite_2d.self_modulate = Color.WHITE

func can_attack() -> bool:
	return attack_cooldown_timer <= 0.0
