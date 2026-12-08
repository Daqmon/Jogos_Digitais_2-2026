extends CharacterBody2D

enum State { PATROL, TELEGRAPH, CHARGE }

@export var speed := 60.0
@export var charge_speed := 125.0
@export var detection_range := 170.0
@export var vertical_tolerance := 48.0
@export var telegraph_time := 0.4
@export var charge_duration := 0.9
@export var charge_cooldown := 1.2
@export var gravity := 980.0
@export var max_health := 2

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var ledge_ray: RayCast2D = $LedgeRayCast
@onready var attack_area: AttackArea = $AttackArea
@onready var damage_area: DamageArea = $DamageArea

var player: Node2D
var health: int
var is_dead := false
var direction := -1.0 # -1 means moving Left, 1 means moving Right
var state := State.PATROL
var state_timer := 0.0
var charge_cooldown_timer := 0.0
var _ledge_ray_base_x := 0.0

func _ready() -> void:
	health = max_health
	player = get_tree().get_first_node_in_group("player")
	_ledge_ray_base_x = absf(ledge_ray.position.x)
	
	if damage_area:
		damage_area.damage_taken.connect(_on_damage_taken)
		
	if attack_area:
		attack_area.damage = 1
		if attack_area.has_method("set_active"):
			attack_area.set_active(true)
			
	if anim.sprite_frames.has_animation("walk"):
		anim.play("walk")
		
	_set_direction(direction)

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	charge_cooldown_timer = maxf(charge_cooldown_timer - delta, 0.0)
	state_timer = maxf(state_timer - delta, 0.0)

	# 1. Apply Gravity
	if not is_on_floor():
		velocity.y += gravity * delta

	ledge_ray.force_raycast_update()

	match state:
		State.PATROL:
			if is_on_wall() or not ledge_ray.is_colliding():
				flip_direction()
			velocity.x = direction * speed
			_try_detect_player()

		State.TELEGRAPH:
			velocity.x = 0.0
			if state_timer <= 0.0:
				state = State.CHARGE
				state_timer = charge_duration
				anim.speed_scale = 2.2
				anim.modulate = Color(1.25, 0.85, 0.85)

		State.CHARGE:
			if is_on_wall() or not ledge_ray.is_colliding():
				flip_direction()
				_end_charge()
			elif state_timer <= 0.0:
				_end_charge()
			else:
				velocity.x = direction * charge_speed

	move_and_slide()

func _try_detect_player() -> void:
	if player == null or charge_cooldown_timer > 0.0 or not is_on_floor():
		return
	var dx := player.global_position.x - global_position.x
	var dy := absf(player.global_position.y - global_position.y)
	if absf(dx) <= detection_range and absf(dx) > 12.0 and dy <= vertical_tolerance:
		var target_dir := signf(dx)
		var old_dir := direction
		_set_direction(target_dir)
		if not ledge_ray.is_colliding():
			# Don't telegraph a charge straight into a pit
			_set_direction(old_dir)
			return
		state = State.TELEGRAPH
		state_timer = telegraph_time
		velocity.x = 0.0
		anim.modulate = Color(1.8, 0.7, 0.5)

func _end_charge() -> void:
	state = State.PATROL
	anim.speed_scale = 1.0
	anim.modulate = Color.WHITE
	charge_cooldown_timer = charge_cooldown
	velocity.x = direction * speed

func _set_direction(new_dir: float) -> void:
	direction = new_dir
	anim.flip_h = direction < 0
	ledge_ray.position.x = _ledge_ray_base_x * direction
	ledge_ray.force_raycast_update()

func flip_direction() -> void:
	_set_direction(direction * -1.0)

# --- DAMAGE AND DEATH ---
func _on_damage_taken(incoming_attack_area) -> void:
	take_damage(incoming_attack_area.damage)

func take_damage(amount: int = 1) -> void:
	if is_dead:
		return
		
	health -= amount
	
	# Quick white flash feedback
	var tween := create_tween()
	anim.modulate = Color(10.0, 10.0, 10.0)
	var return_color := Color(1.25, 0.85, 0.85) if state == State.CHARGE else Color.WHITE
	tween.tween_property(anim, "modulate", return_color, 0.15)
	
	if health <= 0:
		die()

func die() -> void:
	is_dead = true
	velocity = Vector2.ZERO
	anim.speed_scale = 1.0
	anim.modulate = Color.WHITE
	
	if attack_area:
		attack_area.set_deferred("monitoring", false)
		attack_area.set_deferred("monitorable", false)
	if damage_area:
		damage_area.set_deferred("monitoring", false)
		damage_area.set_deferred("monitorable", false)
		
	if anim.sprite_frames.has_animation("death"):
		anim.play("death")
		await anim.animation_finished
		
	queue_free()
