extends AttackArea
## Low ground shockwave spawned when Horse Skull lands from a leap.

var direction : float = 1.0
var speed : float = 195.0
var lifetime : float = 0.65
var _elapsed : float = 0.0
var _visual : Node2D

func _ready() -> void:
	super._ready()
	collision_layer = 0
	collision_mask = 16 # Layer 5: Player
	damage = 1
	monitoring = true
	visible = true

	var shape := RectangleShape2D.new()
	shape.size = Vector2( 22.0, 14.0 )
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2( 0.0, -7.0 )
	add_child( col )

	# Stylized crisp pixel shockwave crest (outer crimson + inner bone-white core)
	_visual = Node2D.new()
	add_child( _visual )

	var outer := Polygon2D.new()
	outer.color = Color( 0.88, 0.18, 0.25, 0.95 )
	outer.polygon = PackedVector2Array([
		Vector2( -12, 0 ),
		Vector2( -8, -10 ),
		Vector2( 2, -15 ),
		Vector2( 12, -4 ),
		Vector2( 12, 0 ),
	])
	_visual.add_child( outer )

	var inner := Polygon2D.new()
	inner.color = Color( 1.0, 0.92, 0.82, 0.95 )
	inner.polygon = PackedVector2Array([
		Vector2( -7, 0 ),
		Vector2( -3, -7 ),
		Vector2( 3, -10 ),
		Vector2( 8, -2 ),
		Vector2( 8, 0 ),
	])
	_visual.add_child( inner )
	_visual.scale.x = direction

	hit_connected.connect( _on_hit_connected )

func _physics_process( delta : float ) -> void:
	_elapsed += delta
	var from_pos : Vector2 = global_position
	position.x += direction * speed * delta

	# Dies against walls instead of travelling through them (layer 1 = level tiles).
	var query := PhysicsRayQueryParameters2D.create(
		from_pos + Vector2( 0.0, -7.0 ),
		global_position + Vector2( direction * 11.0, -7.0 ),
		1
	)
	if not get_world_2d().direct_space_state.intersect_ray( query ).is_empty():
		queue_free()
		return

	var ratio : float = clampf( _elapsed / lifetime, 0.0, 1.0 )
	if ratio > 0.65:
		var fade : float = 1.0 - ( ( ratio - 0.65 ) / 0.35 )
		modulate.a = fade
		_visual.scale.y = maxf( fade, 0.2 )

	if _elapsed >= lifetime:
		queue_free()

func _on_hit_connected() -> void:
	set_deferred( "monitoring", false )
	queue_free()
