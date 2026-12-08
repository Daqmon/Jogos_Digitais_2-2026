extends CharacterBody2D

@export var speed := 260.0
@export var max_bounces := 2
@export var lifetime := 5.0

var direction := Vector2.RIGHT
var bounces := 0

@onready var attack_area: AttackArea = $AttackArea
@onready var damage_area: DamageArea = $DamageArea

var _destroyed := false

func _ready() -> void:
	$AnimatedSprite2D.play("bulletAnimation")
	get_tree().create_timer(lifetime, false).timeout.connect(queue_free)
	
	# Enable the AttackArea hitbox and destroy bullet when it hits the player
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
		queue_free()

func _on_attack_area_entered(area: Area2D) -> void:
	if _destroyed:
		return
	if area is DamageArea:
		# AttackArea's own _on_body_entered signal already calls area.take_damage(self),
		queue_free()

func _on_slashed(_incoming: AttackArea) -> void:
	if _destroyed:
		return
	_destroyed = true
	attack_area.set_deferred("monitoring", false)
	_spawn_slash_sparks()
	queue_free()

func _spawn_slash_sparks() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	for i in 6:
		var spark := ColorRect.new()
		var sz := 3.0 if i % 2 == 0 else 2.0
		spark.size = Vector2(sz, sz)
		spark.color = [Color(1.0, 0.95, 0.7), Color(1.0, 0.45, 0.25), Color.WHITE].pick_random()
		spark.global_position = global_position - spark.size / 2.0
		spark.z_index = 10
		scene.add_child(spark)
		var target := spark.global_position + Vector2.from_angle(randf() * TAU) * randf_range(12.0, 26.0)
		var tween := scene.create_tween().set_parallel()
		tween.tween_property(spark, "global_position", target, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark, "modulate:a", 0.0, 0.18)
		tween.chain().tween_callback(spark.queue_free)
