extends CharacterBody2D

@export var speed := 300.0
@export var max_bounces := 1
@export var lifetime := 5.0
@export var spawned_enemy_scene: PackedScene # NEW: Drag your mini-enemy scene here!

var direction := Vector2.RIGHT
var bounces := 0

@onready var attack_area: AttackArea = $AttackArea

func _ready() -> void:
	$AnimatedSprite2D.play("bulletAnimation")
	
	# Changed to call our new spawn function instead of queue_free
	get_tree().create_timer(lifetime, false).timeout.connect(spawn_enemy_and_destroy)
	
	attack_area.monitoring = true
	attack_area.visible = true
	attack_area.area_entered.connect(_on_attack_area_entered)

func _physics_process(delta: float) -> void:
	var collision := move_and_collide(direction * speed * delta)
	if collision == null:
		return

	if bounces < max_bounces:
		direction = direction.bounce(collision.get_normal())
		bounces += 1
	else:
		spawn_enemy_and_destroy() # Spawn when it hits a wall after max bounces

func _on_attack_area_entered(area: Area2D) -> void:
	if area is DamageArea:
		spawn_enemy_and_destroy() # Spawn if it hits the player

# --- NEW FUNCTION ---
func spawn_enemy_and_destroy() -> void:
	if spawned_enemy_scene:
		var enemy = spawned_enemy_scene.instantiate()
		
		# Place it exactly where the bullet was when it died
		enemy.global_position = global_position
		
		# FIX: Use call_deferred to safely trigger the add_child function!
		get_parent().call_deferred("add_child", enemy)
	else:
		# Safety check just in case the slot is empty
		print_debug("WARNING: No evil_eye.tscn assigned to the bullet!")
		
	# Now safely delete the bullet
	queue_free()
