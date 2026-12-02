extends CharacterBody2D

@export var speed := 60.0
@export var gravity := 980.0
@export var max_health := 2

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var ledge_ray: RayCast2D = $LedgeRayCast
@onready var attack_area: AttackArea = $AttackArea
@onready var damage_area: DamageArea = $DamageArea

var health: int
var is_dead := false
var direction := -1.0 # -1 means moving Left, 1 means moving Right

func _ready() -> void:
	health = max_health
	
	if damage_area:
		damage_area.damage_taken.connect(_on_damage_taken)
		
	if attack_area:
		attack_area.damage = 1
		if attack_area.has_method("set_active"):
			attack_area.set_active(true)
			
	if anim.sprite_frames.has_animation("walk"):
		anim.play("walk")
		
	# --- NEW: Sync everything on spawn! ---
	anim.flip_h = direction < 0 
	
	# Force the RayCast to start on the correct side
	# (Use abs() so it doesn't matter where you left it in the editor)
	ledge_ray.position.x = abs(ledge_ray.position.x) * direction
	# --------------------------------------

func _physics_process(delta: float) -> void:
	if is_dead:
		return
		
	# 1. Apply Gravity
	if not is_on_floor():
		velocity.y += gravity * delta
		
	# --- FIX: Force the RayCast to instantly update its physics! ---
	ledge_ray.force_raycast_update() 
	# ---------------------------------------------------------------
		
	# 2. Check for Turnaround Triggers
	if is_on_wall() or not ledge_ray.is_colliding():
		flip_direction()
		
	# 3. Walk
	velocity.x = direction * speed
	move_and_slide()

func flip_direction() -> void:
	direction *= -1.0

	anim.flip_h = direction < 0 
	
	# Flip the RayCast to the other side so it looks ahead of the new direction
	ledge_ray.position.x *= -1.0 
	
	# (Optional) If your enemy has asymmetrical hitboxes, you can paste 
	# your mirror_nodes logic from the Evil Eye right here!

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
	tween.tween_property(anim, "modulate", Color.WHITE, 0.15)
	
	if health <= 0:
		die()

func die() -> void:
	is_dead = true
	velocity = Vector2.ZERO 
	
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
