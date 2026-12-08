extends CharacterBody2D

@export var speed := 140.0       
@export var acceleration := 300.0 
@export var hover_offset := 35.0  
@export var max_health := 1
@export var bounce_force := 400.0 
@export var recover_time := 0.5   

@onready var anim = $AnimatedSprite2D 
@onready var attack_area = $AttackArea
@onready var damage_area = $DamageArea

var player: Node2D
var health: int
var is_dead := false
var is_recovering := false 
var time := 0.0 

# --- NEW: Mirroring Arrays ---
var mirror_nodes: Array[Node2D] = []
var mirror_base_x: Array[float] = []

func _ready() -> void:
	health = max_health
	player = get_tree().get_first_node_in_group("player")
	
	if damage_area:
		damage_area.damage_taken.connect(_on_damage_taken)
		
	if attack_area:
		attack_area.damage = 1
		if attack_area.has_method("set_active"):
			attack_area.set_active(true)
		attack_area.area_entered.connect(_on_attack_area_entered)
		
	# --- NEW: Setup Hitbox Mirroring ---
	for area in [damage_area, attack_area]:
		if area:
			mirror_nodes.append(area)
			for child in area.get_children():
				if child is CollisionShape2D:
					mirror_nodes.append(child)
					
	for n in mirror_nodes:
		mirror_base_x.append(n.position.x)
	# -----------------------------------
		
	if anim is AnimatedSprite2D and anim.sprite_frames.has_animation("default"):
		anim.play("default")

func _physics_process(delta: float) -> void:
	if is_dead or player == null:
		return
		
	if is_recovering:
		velocity = velocity.move_toward(Vector2.ZERO, bounce_force * 2.0 * delta)
		move_and_slide()
		return 
		
	time += delta
		
	var target_pos = player.global_position + Vector2(0, -hover_offset)
	var to_player_direction = global_position.direction_to(target_pos)
	var distance_to_player = global_position.distance_to(target_pos)
	
	var target_velocity = Vector2.ZERO
	
	if distance_to_player > 5.0:
		target_velocity = to_player_direction * speed
		target_velocity.y += sin(time * 5.0) * 40.0
		
		if to_player_direction.x != 0:
			var is_flipped = to_player_direction.x < 0
			anim.flip_h = is_flipped
			
			# --- NEW: Physically move the hitboxes when flipping! ---
			var side := -1.0 if is_flipped else 1.0
			for i in mirror_nodes.size():
				mirror_nodes[i].position.x = mirror_base_x[i] * side
			# --------------------------------------------------------
			
	velocity = velocity.move_toward(target_velocity, acceleration * delta)
	move_and_slide()

func _on_attack_area_entered(area: Area2D) -> void:
	if is_recovering or is_dead:
		return
		
	if area is DamageArea:
		is_recovering = true
		
		var bounce_dir = player.global_position.direction_to(global_position)
		if bounce_dir == Vector2.ZERO:
			bounce_dir = Vector2.UP 
			
		velocity = bounce_dir * bounce_force
		
		await get_tree().create_timer(recover_time, false).timeout
		is_recovering = false

func _on_damage_taken(incoming_attack_area) -> void:
	take_damage(incoming_attack_area.damage)

func take_damage(amount: int = 1) -> void:
	if is_dead:
		return
		
	health -= amount
	if health <= 0:
		die()

func die() -> void:
	is_dead = true
	velocity = Vector2.ZERO # Stop floating so it explodes in place
	
	# Safely turn off hitboxes so it can't hurt the player or be hit again
	if attack_area:
		attack_area.set_deferred("monitoring", false)
		attack_area.set_deferred("monitorable", false)
	if damage_area:
		damage_area.set_deferred("monitoring", false)
		damage_area.set_deferred("monitorable", false)
		
	# Play the death animation, wait for it to finish, then delete the node
	if anim.sprite_frames.has_animation("death"):
		anim.play("death")
		await anim.animation_finished
		
	queue_free()
