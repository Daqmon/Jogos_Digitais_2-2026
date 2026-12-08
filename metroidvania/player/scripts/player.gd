class_name Player extends CharacterBody2D

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var attack_sprite_2d: Sprite2D = %AttackSprite2D

@onready var collision_shape_2d_stand: CollisionShape2D = $CollisionShape2DStand
@onready var collision_shape_2d_crouch: CollisionShape2D = $CollisionShape2DCrouch
@onready var one_way_platform_shape_cast: ShapeCast2D = $OneWayPlatformShapeCast
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var attack_area: AttackArea = %AttackArea
@onready var health: Health = %Health
@onready var damage_area: DamageArea = %DamageArea
@onready var stun_state : PlayerStateStun = %Stun
@onready var hud: HUD = %HUD
@onready var pause_menu: PauseMenu = %PauseMenu
@onready var interaction_box: Area2D = $InteractionBox
@onready var attack_sound: AudioStreamPlayer = $AttackSound
@onready var damage_sound: AudioStreamPlayer = $DamageSound
@onready var jump_sound: AudioStreamPlayer = $JumpSound
@onready var run_sound: AudioStreamPlayer = $RunSound
@onready var dash_sound: AudioStreamPlayer = $DashSound
@onready var camera_2d: Camera2D = $Camera2D

@export var move_speed : float = 180
@export var max_fall_velocity : float = 600.0
@export var invulnerability_time : float = 1.0
@export var hitstop_duration : float = 0.04
@export var charged_hitstop_duration : float = 0.07
@export var hitstop_time_scale : float = 0.05
@export var hit_shake_strength : float = 2.5
@export var charged_shake_strength : float = 4.5
@export var hit_shake_duration : float = 0.08

var states : Array[ PlayerState ]
var current_state : PlayerState :
	get : return states[ 0 ]
var previous_state : PlayerState :
	get : return states[ 1 ]
	
var facing_direction : float = 1.0
var direction : Vector2 = Vector2.ZERO
var gravity : float = 980.0
var gravity_multiplier : float = 1.0
var blink_tween : Tween
var _hitstop_id : int = 0
var _shake_timer : float = 0.0
var _shake_duration : float = 0.0
var _shake_strength : float = 0.0
var _hit_sfx : AudioStreamPlayer
var _charge_sfx : AudioStreamPlayer

var current_interactable : Node2D = null
var interact_hold_time : float = 0.0
const INTERACT_TIME_REQUIRED : float = 0.4 # How long to hold interact button (in seconds)

func _ready() -> void:
	%AttackArea.hit_connected.connect( _on_attack_hit )
	_hit_sfx = AudioStreamPlayer.new()
	_hit_sfx.stream = damage_sound.stream
	_hit_sfx.volume_db = -8.0
	add_child( _hit_sfx )
	_charge_sfx = AudioStreamPlayer.new()
	_charge_sfx.stream = dash_sound.stream
	_charge_sfx.volume_db = -8.0
	_charge_sfx.pitch_scale = 1.85
	add_child( _charge_sfx )
	initilize_states()
	damage_area.damage_taken.connect( _on_damage_taken )
	health.died.connect( _on_died )
	
	# --- UPDATED PLAYER MANAGER LOGIC ---
	# 1. Sync the max health with the Autoload FIRST
	health.max_health = PlayerManager.max_health
	
	# 2. If starting a new game (-1), fill health to the new max
	if PlayerManager.current_health == -1:
		PlayerManager.current_health = PlayerManager.max_health
		
	# 3. Safely load the carried-over current health
	health.load_health(PlayerManager.current_health)
	
	# 4. Save this exact health as the respawn checkpoint
	PlayerManager.checkpoint_health = health.current_health
	# ------------------------------------

	# Bind the HUD AFTER updating max_health so it draws the correct number of hearts!
	hud.bind_health( health )

	interaction_box.area_entered.connect(_on_interaction_box_area_entered)
	interaction_box.area_exited.connect(_on_interaction_box_area_exited)

# Runs everytime a button is pressed (and the input is not consumed by UI)
func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build():
		_debug_input( event )
	if event.is_action_pressed("jump") and Input.is_action_pressed("down"):
		one_way_platform_shape_cast.force_shapecast_update()
		print("Is standing on one-way platform? ", one_way_platform_shape_cast.is_colliding())
		if one_way_platform_shape_cast.is_colliding():
			position.y += 6
			return
	change_state( current_state.handle_input( event ) )

func _process( _delta: float ) -> void:
	update_direction()
	_handle_interaction( _delta )
	_update_screen_shake( _delta )
	change_state( current_state.process( _delta ) )

func _physics_process( _delta: float ) -> void:
	velocity.y += gravity * _delta * gravity_multiplier
	velocity.y = clampf( velocity.y, -1000.0, max_fall_velocity )
	move_and_slide()
	change_state( current_state.physics_process( _delta ) )
	
func initilize_states() -> void:
	states = []
	
	for c in $States.get_children():
		if c is PlayerState:
			c.player = self
			states.append( c )
	
	if states.size() == 0:
		return
	
	for state in states:
		state.init()

	current_state.enter()
	$Label.text = current_state.name
		
func change_state( new_state : PlayerState ) -> void:
	if new_state == null:
		return
	elif new_state == current_state:
		return
		
	if current_state:
		current_state.exit()
		
	states.push_front( new_state )
	current_state.enter()
	if animation_player.is_playing():
		animation_player.advance( 0 )
	states.resize( 3 )
	$Label.text = current_state.name
	
func _on_damage_taken( attack_area : AttackArea ) -> void:
	damage_sound.play()
	if health.is_dead():
		return
	var attack_state : PlayerStateAttack = get_node_or_null("%Attack")
	if attack_state:
		attack_state.cancel_charge()
		
	health.take_damage( attack_area.damage )
	
	# --- FIXED PLAYER MANAGER LOGIC ---
	# Only overwrite the manager if we survived. 
	# If we died, _on_died() is handling the checkpoint!
	if not health.is_dead():
		PlayerManager.current_health = health.current_health
	# ----------------------------------
	
	if health.is_dead():
		return
		
	# A vulnerabilidade termina junto com a piscada (ver _blink / _on_blink_finished),
	# para que as duas nunca fiquem dessincronizadas.
	damage_area.set_deferred( "monitorable", false )
	
	var dir := signf( global_position.x - attack_area.global_position.x )
	if dir == 0.0:
		dir = 1.0
	stun_state.knockback_dir = dir
	change_state( stun_state )
	_blink( invulnerability_time )

func _on_died() -> void:
	# Refill health for retrying the current level
	PlayerManager.current_health = health.max_health
	var attack_state : PlayerStateAttack = get_node_or_null("%Attack")
	if attack_state:
		attack_state.cancel_charge()

	# Proceed with the normal death animation
	pause_menu.enabled = false
	damage_area.set_deferred("monitorable", false)
	if blink_tween:
		blink_tween.kill()
	sprite_2d.modulate.a = 1.0
	change_state(current_state.dead)

# Flickers the sprite while the player is invulnerable.
# The tween is the single source of truth: it lasts exactly `duration` and, when it
# finishes, it is what makes the player vulnerable again.
func _blink( duration : float ) -> void:
	if blink_tween:
		blink_tween.kill()
	const BLINK_STEP : float = 0.08
	var cycles : int = maxi( 1, roundi( duration / ( BLINK_STEP * 2.0 ) ) )
	var step : float = duration / ( cycles * 2.0 )
	blink_tween = create_tween()
	for i in cycles:
		blink_tween.tween_property( sprite_2d, "modulate:a", 0.25, step )
		blink_tween.tween_property( sprite_2d, "modulate:a", 1.0, step )
	blink_tween.finished.connect( _on_blink_finished )

func _on_blink_finished() -> void:
	sprite_2d.modulate.a = 1.0
	if not health.is_dead():
		damage_area.set_deferred( "monitorable", true )

# Debug only (stripped from exported release builds): 1 = take damage, 2 = heal, 3 = +1 max health
func _debug_input( event : InputEvent ) -> void:
	if not ( event is InputEventKey and event.pressed and not event.echo ):
		return
	match event.physical_keycode:
		KEY_1: _on_damage_taken( _debug_attack() )
		KEY_2: health.heal( 1 )
		KEY_3: health.max_health += 1

func _debug_attack() -> AttackArea:
	var a : AttackArea = AttackArea.new()
	a.damage = 1
	return a

func update_direction() -> void:
	if health.is_dead():
		direction = Vector2.ZERO
		return
	
	var x_axis = Input.get_axis( "left", "right" )
	var y_axis = Input.get_axis( "up", "down" )
	direction = Vector2(x_axis, y_axis)
	
	# Lock facing direction during the entire combo
	if current_state is PlayerStateAttack or current_state is PlayerStateJumpAttack or current_state is PlayerStateDash:
		return
	
	if direction.x < 0 and facing_direction != -1.0:
		facing_direction = -1.0
		attack_area.flip( -1.0 )
		sprite_2d.flip_h = true
		attack_sprite_2d.flip_h = true
		attack_sprite_2d.position.x = -24
	elif direction.x > 0 and facing_direction != 1.0:
		facing_direction = 1.0
		attack_area.flip( 1.0 )
		sprite_2d.flip_h = false
		attack_sprite_2d.flip_h = false
		attack_sprite_2d.position.x = 24
		
# Checks if the player is holding the interact button near an NPC
func _handle_interaction( delta : float ) -> void:
	if current_interactable and Input.is_action_pressed( "up" ):
		interact_hold_time += delta
		if interact_hold_time >= INTERACT_TIME_REQUIRED:
			current_interactable.interact()
			# Clear the target to prevent rapid-fire triggering 
			# (Requires the player to let go and re-enter the area to trigger again)
			current_interactable = null 
			hud.hide_interact_prompt()
	else:
		# Reset the timer if the player lets go of W early
		interact_hold_time = 0.0

# Triggered automatically when the InteractionBox hits another Area2D
func _on_interaction_box_area_entered( area : Area2D ) -> void:
	print("Something entered the interaction box!")
	# Check if the node that owns this area has an "interact" function
	var entity = area.owner if area.owner else area.get_parent()
	if entity and entity.has_method( "interact" ):
		print("Found an NPC with an interact method!")
		current_interactable = entity
		hud.show_interact_prompt()

# Triggered when the player walks away
func _on_interaction_box_area_exited( area : Area2D ) -> void:
	var entity = area.owner if area.owner else area.get_parent()
	if entity == current_interactable:
		current_interactable = null
		interact_hold_time = 0.0
		hud.hide_interact_prompt()
		
func _on_attack_hit() -> void:
	var attack_state : PlayerStateAttack = get_node("%Attack")
	if current_state != attack_state or attack_state.hit_landed:
		return
	attack_state.hit_landed = true

	var is_charged_hit := attack_state.current_dir == PlayerStateAttack.AttackDir.CHARGED

	match attack_state.current_dir:
		PlayerStateAttack.AttackDir.DOWN:
			# Pogo bounce & air dash refresh (Hollow Knight style)
			velocity.y = -attack_state.pogo_velocity
			var dash_state : PlayerStateDash = get_node("%Dash")
			if dash_state:
				dash_state.air_dash_used = false
		PlayerStateAttack.AttackDir.FORWARD:
			var push_direction := -1.0 if facing_direction > 0 else 1.0
			velocity.x = push_direction * attack_state.recoil_force
			attack_state.recoil_timer = 0.05
		PlayerStateAttack.AttackDir.CHARGED:
			var push_direction := -1.0 if facing_direction > 0 else 1.0
			velocity.x = push_direction * attack_state.charged_recoil_force
			attack_state.recoil_timer = 0.06
		PlayerStateAttack.AttackDir.UP:
			pass

	if _hit_sfx and _hit_sfx.stream:
		_hit_sfx.pitch_scale = randf_range( 0.85, 1.0 ) if is_charged_hit else randf_range( 1.35, 1.55 )
		_hit_sfx.play()

	var shake_power := charged_shake_strength if is_charged_hit else hit_shake_strength
	var stop_time := charged_hitstop_duration if is_charged_hit else hitstop_duration
	_trigger_screen_shake( shake_power, hit_shake_duration )
	_trigger_hitstop( stop_time )

func on_charge_ready() -> void:
	if _charge_sfx and _charge_sfx.stream:
		_charge_sfx.play()
	# Quick golden burst around the player to signal charge completion
	var scene := get_tree().current_scene
	if scene == null:
		return
	var origin := global_position + Vector2( 0, -24 )
	for i in 8:
		var spark := ColorRect.new()
		spark.size = Vector2( 3, 3 )
		spark.color = Color( 1.0, 0.92, 0.45, 1.0 ) if i % 2 == 0 else Color.WHITE
		spark.global_position = origin - spark.size / 2.0
		spark.z_index = 10
		scene.add_child( spark )
		var angle := ( TAU / 8.0 ) * i
		var target := spark.global_position + Vector2.from_angle( angle ) * 22.0
		var tween := scene.create_tween().set_parallel()
		tween.tween_property( spark, "global_position", target, 0.22 ).set_trans( Tween.TRANS_QUAD ).set_ease( Tween.EASE_OUT )
		tween.tween_property( spark, "modulate:a", 0.0, 0.22 )
		tween.chain().tween_callback( spark.queue_free )

func spawn_charge_particle( is_ready : bool ) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var center := global_position + Vector2( 0, -24 )
	var p := ColorRect.new()
	var sz := 3.0 if is_ready else 2.0
	p.size = Vector2( sz, sz )
	p.z_index = 10
	if is_ready:
		# Soft rising golden motes while holding full charge
		p.color = Color( 1.0, 0.9, 0.4, 0.95 )
		p.global_position = center + Vector2( randf_range( -12.0, 12.0 ), randf_range( -10.0, 12.0 ) )
		scene.add_child( p )
		var target := p.global_position + Vector2( randf_range( -4.0, 4.0 ), -18.0 )
		var tween := scene.create_tween().set_parallel()
		tween.tween_property( p, "global_position", target, 0.28 ).set_trans( Tween.TRANS_QUAD ).set_ease( Tween.EASE_OUT )
		tween.tween_property( p, "modulate:a", 0.0, 0.28 )
		tween.chain().tween_callback( p.queue_free )
	else:
		# Energy pulled inward while charging
		p.color = Color( 1.0, 0.96, 0.78, 0.85 )
		var angle := randf() * TAU
		p.global_position = center + Vector2.from_angle( angle ) * randf_range( 20.0, 30.0 )
		scene.add_child( p )
		var tween := scene.create_tween().set_parallel()
		tween.tween_property( p, "global_position", center, 0.22 ).set_trans( Tween.TRANS_QUAD ).set_ease( Tween.EASE_IN )
		tween.tween_property( p, "modulate:a", 0.0, 0.22 )
		tween.chain().tween_callback( p.queue_free )

func play_blessing_effect() -> void:
	# Mystical glow on Naito's sprite
	sprite_2d.self_modulate = Color( 1.8, 1.15, 1.95, 1.0 )
	var glow_tween := create_tween()
	glow_tween.tween_property( sprite_2d, "self_modulate", Color.WHITE, 0.6 ).set_trans( Tween.TRANS_SINE ).set_ease( Tween.EASE_OUT )

	# Subtle upgrade chime
	var chime : AudioStream = load( "res://Sounds/mixkit-retro-arcade-casino-notification-211.wav" )
	if chime:
		var sfx := AudioStreamPlayer.new()
		sfx.stream = chime
		sfx.volume_db = -7.0
		sfx.pitch_scale = 1.05
		add_child( sfx )
		sfx.finished.connect( sfx.queue_free )
		sfx.play()

	# Rising dark-arts blessing particles around the player
	var scene := get_tree().current_scene
	if scene == null:
		return
	var colors : Array[Color] = [
		Color( 0.75, 0.35, 1.0 ),
		Color( 1.0, 0.45, 0.78 ),
		Color( 1.0, 0.3, 0.42 ),
		Color( 1.0, 0.95, 0.8 ),
	]
	var origin := global_position + Vector2( 0, -22 )
	for i in 18:
		var p := ColorRect.new()
		var sz := 3.0 if i % 3 == 0 else 2.0
		p.size = Vector2( sz, sz )
		p.color = colors[ i % colors.size() ]
		p.z_index = 10
		p.global_position = origin + Vector2( randf_range( -14.0, 14.0 ), randf_range( -12.0, 18.0 ) )
		scene.add_child( p )
		var drift := Vector2( randf_range( -16.0, 16.0 ), randf_range( -42.0, -20.0 ) )
		var dur := randf_range( 0.55, 0.85 )
		var delay := randf_range( 0.0, 0.18 )
		var tween := scene.create_tween()
		tween.tween_interval( delay )
		tween.set_parallel( true )
		tween.tween_property( p, "global_position", p.global_position + drift, dur ).set_trans( Tween.TRANS_QUAD ).set_ease( Tween.EASE_OUT )
		tween.tween_property( p, "modulate:a", 0.0, dur )
		tween.chain().tween_callback( p.queue_free )

func _trigger_hitstop( duration : float ) -> void:
	if duration <= 0.0:
		return
	_hitstop_id += 1
	var my_id := _hitstop_id
	Engine.time_scale = hitstop_time_scale
	await get_tree().create_timer( duration, true, false, true ).timeout
	if _hitstop_id == my_id:
		Engine.time_scale = 1.0

func _trigger_screen_shake( strength : float, duration : float ) -> void:
	_shake_strength = maxf( _shake_strength, strength )
	_shake_duration = maxf( _shake_duration, duration )
	_shake_timer = _shake_duration

func _update_screen_shake( delta : float ) -> void:
	if not camera_2d:
		return
	if _shake_timer > 0.0:
		_shake_timer = maxf( _shake_timer - delta, 0.0 )
		var ratio := _shake_timer / _shake_duration if _shake_duration > 0.0 else 0.0
		var current := _shake_strength * ratio
		camera_2d.offset = Vector2(
			randf_range( -current, current ),
			randf_range( -current, current )
		)
		if _shake_timer <= 0.0:
			camera_2d.offset = Vector2.ZERO
			_shake_strength = 0.0
			_shake_duration = 0.0

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if camera_2d:
		camera_2d.offset = Vector2.ZERO


func _on_dash_smoke_animation_finished() -> void:
	$DashSmoke.visible = false


func trigger_land_smoke() -> void:
	$LandSmoke.global_position = global_position + Vector2(0, -30)
	$LandSmoke.visible = true
	$LandSmoke.play("land_puff")

func _on_land_smoke_animation_finished() -> void:
	$LandSmoke.visible = false
