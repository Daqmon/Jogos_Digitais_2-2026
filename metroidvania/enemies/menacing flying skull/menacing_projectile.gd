extends CharacterBody2D

@export var speed := 300.0
@export var max_bounces := 1
@export var lifetime := 5.0
@export var spawned_enemy_scene: PackedScene # NEW: Drag your mini-enemy scene here!

var direction := Vector2.RIGHT
var bounces := 0

@onready var attack_area: AttackArea = $AttackArea
@onready var damage_area: DamageArea = $DamageArea

var _destroyed := false

func _ready() -> void:
	$AnimatedSprite2D.play("bulletAnimation")
	
	# Changed to call our new spawn function instead of queue_free
	get_tree().create_timer(lifetime, false).timeout.connect(spawn_enemy_and_destroy)
	
	attack_area.monitoring = true
	attack_area.visible = true
	attack_area.area_entered.connect(_on_attack_area_entered)
	if damage_area:
		damage_area.damage_taken.connect(_on_slashed)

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
	if _destroyed:
		return
	if area is DamageArea:
		spawn_enemy_and_destroy() # Spawn if it hits the player

func _on_slashed(_incoming: AttackArea) -> void:
	if _destroyed:
		return
	_destroyed = true
	attack_area.set_deferred("monitoring", false)
	_spawn_slash_sparks()
	# Destroyed cleanly by the player's blade — does NOT spawn an Evil Eye!
	queue_free()

func _spawn_slash_sparks() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	for i in 7:
		var spark := ColorRect.new()
		var sz := 3.0 if i % 2 == 0 else 2.0
		spark.size = Vector2(sz, sz)
		spark.color = [Color(1.0, 0.3, 0.45), Color(0.95, 0.75, 1.0), Color.WHITE].pick_random()
		spark.global_position = global_position - spark.size / 2.0
		spark.z_index = 10
		scene.add_child(spark)
		var target := spark.global_position + Vector2.from_angle(randf() * TAU) * randf_range(14.0, 28.0)
		var tween := scene.create_tween().set_parallel()
		tween.tween_property(spark, "global_position", target, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark, "modulate:a", 0.0, 0.2)
		tween.chain().tween_callback(spark.queue_free)

# --- NEW FUNCTION ---
func spawn_enemy_and_destroy() -> void:
	if _destroyed:
		return
	_destroyed = true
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
