extends CharacterBody2D
## Ground enemy: walks toward the player, does a slow floaty leap once in range,
## and swings a melee attack when the player gets close.
## Touching the enemy's body also hurts the player (ContactArea).
##
## AnimatedSprite2D animations expected:
##   idle (loop), walk (loop), jump (no loop), attack (no loop), death (no loop)
##   (if "death" is missing, the enemy just disappears when it dies)
##
## Required child nodes (names must match):
##   AnimatedSprite2D
##   AttackHitbox  (AttackArea, Layer: none, Mask: 5)  - the melee swing, active on hit_frames
##   ContactArea   (AttackArea, same Layer/Mask)       - body-touch damage, always on while alive
##   Hurtbox       (DamageArea)                        - where the player's attacks land

enum State { WALK, WINDUP, LEAP, ATTACK, DEAD }

@export_group("Health")
@export var max_health := 13

@export_group("Movement")
@export var walk_speed := 70.0
@export var acceleration := 340.0
## The enemy ignores the player beyond this distance.
@export var detection_range := 500.0

@export_group("Leap")
## Starts a leap once the player is closer than this (and farther than leap_min_range).
@export var leap_range := 200.0
## Won't leap when the player is closer than this. It just walks up and attacks instead.
@export var leap_min_range := 110.0
## Upward launch speed. Higher = higher jump.
@export var leap_velocity := 200.0
## Gravity multiplier while leaping. Lower = floatier (1.0 = normal gravity).
@export_range(0.1, 1.0) var leap_gravity_scale := 0.25
## Cap on horizontal speed during the leap.
@export var leap_max_speed := 145.0
## Pause before launching, so the player can read it.
@export var windup_time := 0.35
@export var leap_cooldown := 2.6
@export var shockwave_speed := 195.0
@export var shockwave_lifetime := 0.65

@export_group("Anti-Pogo Jump")
## Horizontal distance within which the player counts as "above" Horse Skull.
@export var anti_pogo_x_range := 65.0
## Minimum height above Horse Skull's center to count as pogoing/hovering on top.
@export var anti_pogo_min_height := 20.0
## How long the player can stay above before Horse Skull jumps straight up.
@export var anti_pogo_trigger_time := 0.8
## Extra charge added each time the player hits Horse Skull from above.
@export var anti_pogo_hit_boost := 0.35
@export var anti_pogo_windup := 0.25
@export var anti_pogo_jump_velocity := 330.0
@export_range(0.1, 1.0) var anti_pogo_gravity_scale := 0.42
@export var anti_pogo_cooldown := 2.2

@export_group("Melee")
@export var melee_range := 85.0
@export var melee_damage := 1
@export var melee_cooldown := 1.4
@export var melee_lunge_speed := 130.0
## Frame of the attack animation when the jaw snaps shut and deals damage.
@export var hit_frame := 9
## How long (seconds) the bite hitbox stays active after the snap.
@export var melee_active_duration := 0.1

@export_group("Contact")
## Damage the player takes from touching the enemy's body.
@export var contact_damage := 1

@export_group("Art")
## Untick if the sprite faces left in the source art.
@export var art_faces_right := true

const SHOCKWAVE_SCRIPT := preload("res://enemies/horse skull/shockwave.gd")

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_hitbox: AttackArea = $AttackHitbox
@onready var contact_area: AttackArea = $ContactArea
@onready var hurtbox: DamageArea = $Hurtbox

var player: Node2D
var health := 0
var is_dead := false
var state := State.WALK
var facing := 1
var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var state_time := 0.0
var leap_timer := 0.0
var melee_timer := 0.0
var above_timer := 0.0
var anti_pogo_timer := 0.0
var _pending_vertical_leap := false
var _active_leap_gravity_scale := 0.25

var mirror_nodes: Array[Node2D] = []
var mirror_base_x: Array[float] = []


func _ready() -> void:
	for area in [attack_hitbox, contact_area, hurtbox]:
		mirror_nodes.append(area)
		for child in area.get_children():
			if child is CollisionShape2D:
				mirror_nodes.append(child)
	for n in mirror_nodes:
		mirror_base_x.append(n.position.x)
	health = max_health
	player = get_tree().get_first_node_in_group("player")
	attack_hitbox.damage = melee_damage
	contact_area.damage = contact_damage
	_set_area_active(attack_hitbox, false)
	_set_area_active(contact_area, true)
	hurtbox.damage_taken.connect(_on_damage_taken)
	anim.animation_finished.connect(_on_animation_finished)
	anim.frame_changed.connect(_on_frame_changed)
	_play("idle")


func _physics_process(delta: float) -> void:
	leap_timer = maxf(leap_timer - delta, 0.0)
	melee_timer = maxf(melee_timer - delta, 0.0)
	anti_pogo_timer = maxf(anti_pogo_timer - delta, 0.0)
	state_time += delta

	match state:
		State.WALK:
			_walk(delta)
		State.WINDUP:
			_windup(delta)
		State.LEAP:
			_apply_gravity(delta, _active_leap_gravity_scale)
		State.ATTACK:
			_attack(delta)
		State.DEAD:
			_dead(delta)

	move_and_slide()

	# Landing check runs after move_and_slide so is_on_floor() is up to date.
	if state == State.LEAP and state_time > 0.1 and velocity.y >= 0.0 and is_on_floor():
		leap_timer = leap_cooldown
		_spawn_landing_shockwaves()
		_change_state(State.WALK)


# --- Damage -----------------------------------------------------------------

func take_damage(amount: int) -> void:
	if state == State.DEAD:
		return
	health -= amount
	if _is_player_above():
		above_timer += anti_pogo_hit_boost
	anim.modulate = Color.RED
	create_tween().tween_property(anim, "modulate", Color.WHITE, 0.15)
	if health <= 0:
		_change_state(State.DEAD)


func _on_damage_taken(attack_area: AttackArea) -> void:
	take_damage(attack_area.damage)
	if state != State.DEAD:
		hurtbox.make_invunerable(0.3)


# --- States -----------------------------------------------------------------

func _walk(delta: float) -> void:
	_apply_gravity(delta)
	var target_x := 0.0

	if player != null:
		if _is_player_above():
			above_timer += delta
		else:
			above_timer = maxf(above_timer - delta * 1.5, 0.0)

		if above_timer >= anti_pogo_trigger_time and anti_pogo_timer <= 0.0 and is_on_floor():
			above_timer = 0.0
			_pending_vertical_leap = true
			_change_state(State.WINDUP)
			return

		var to_player := player.global_position - global_position
		var dist := to_player.length()
		if dist <= detection_range:
			_face(signf(to_player.x))
			if dist <= melee_range:
				if melee_timer <= 0.0:
					_change_state(State.ATTACK)
					return
				# Otherwise stand still until the cooldown ends.
			elif dist <= leap_range and dist > leap_min_range and leap_timer <= 0.0 and is_on_floor():
				_pending_vertical_leap = false
				_change_state(State.WINDUP)
				return
			else:
				target_x = facing * walk_speed

	velocity.x = move_toward(velocity.x, target_x, acceleration * delta)
	_play("walk" if absf(velocity.x) > 5.0 else "idle")


func _windup(delta: float) -> void:
	_apply_gravity(delta)
	velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
	var required_windup := anti_pogo_windup if _pending_vertical_leap else windup_time
	if state_time >= required_windup:
		if _pending_vertical_leap:
			_start_vertical_leap()
		else:
			_start_leap()


func _attack(delta: float) -> void:
	_apply_gravity(delta)
	velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)


func _dead(delta: float) -> void:
	# Keeps falling if it died in mid-air, and slides to a stop.
	_apply_gravity(delta)
	velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)


# --- Leap -------------------------------------------------------------------

func _start_leap() -> void:
	_pending_vertical_leap = false
	_active_leap_gravity_scale = leap_gravity_scale
	var dx := facing * 100.0
	if player != null:
		dx = player.global_position.x - global_position.x
		_face(signf(dx))

	# Total time in the air with reduced gravity, used to aim the horizontal speed.
	var air_time := 2.0 * leap_velocity / (gravity * leap_gravity_scale)
	velocity.y = -leap_velocity
	velocity.x = clampf(dx / air_time, -leap_max_speed, leap_max_speed)
	_change_state(State.LEAP)


func _start_vertical_leap() -> void:
	_pending_vertical_leap = false
	anti_pogo_timer = anti_pogo_cooldown
	_active_leap_gravity_scale = anti_pogo_gravity_scale
	var dx := 0.0
	if player != null:
		dx = player.global_position.x - global_position.x
		_face(signf(dx))
	velocity.y = -anti_pogo_jump_velocity
	velocity.x = clampf(dx * 1.5, -55.0, 55.0)
	_change_state(State.LEAP)


func _is_player_above() -> bool:
	if player == null:
		return false
	var dx := absf(player.global_position.x - global_position.x)
	return dx <= anti_pogo_x_range and player.global_position.y < global_position.y - anti_pogo_min_height


func _spawn_landing_shockwaves() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	for dir in [-1.0, 1.0]:
		var wave : AttackArea = SHOCKWAVE_SCRIPT.new()
		wave.direction = dir
		wave.speed = shockwave_speed
		wave.lifetime = shockwave_lifetime
		scene.add_child(wave)
		wave.global_position = global_position + Vector2(dir * 16.0, 36.5)


# --- Helpers ----------------------------------------------------------------

func _change_state(new_state: State) -> void:
	state = new_state
	state_time = 0.0
	match state:
		State.WALK:
			_set_area_active(attack_hitbox, false)
		State.WINDUP:
			_play("idle")
			if _pending_vertical_leap:
				anim.modulate = Color(1.8, 0.75, 0.5)
				create_tween().tween_property(anim, "modulate", Color.WHITE, anti_pogo_windup)
		State.LEAP:
			_play("jump")
		State.ATTACK:
			melee_timer = melee_cooldown
			_play("attack")
		State.DEAD:
			is_dead = true
			# Turn off everything that can hurt or be hurt. Deferred, because this can run
			# inside a physics callback (the player's hit), where direct changes are blocked.
			_set_area_active(attack_hitbox, false)
			_set_area_active(contact_area, false)
			hurtbox.set_deferred("monitorable", false)
			if anim.sprite_frames.has_animation("death"):
				_play("death")
			else:
				queue_free()


## Switches an AttackArea on or off. Deferred so it is safe to call from physics callbacks.
func _set_area_active(area: AttackArea, active: bool) -> void:
	area.set_deferred("monitoring", active)
	area.visible = active


func _apply_gravity(delta: float, gravity_scale: float = 1.0) -> void:
	if not is_on_floor():
		velocity.y += gravity * gravity_scale * delta


func _face(dir: float) -> void:
	if dir == 0.0:
		return
	facing = int(dir)
	anim.flip_h = (facing < 0) if art_faces_right else (facing > 0)
	var side := -1.0 if anim.flip_h else 1.0
	for i in mirror_nodes.size():
		mirror_nodes[i].position.x = mirror_base_x[i] * side


func _play(anim_name: String) -> void:
	if anim.animation != anim_name or not anim.is_playing():
		anim.play(anim_name)


# --- Signals ----------------------------------------------------------------

func _on_frame_changed() -> void:
	if state != State.ATTACK or anim.animation != "attack":
		return
	if anim.frame == hit_frame:
		velocity.x = facing * melee_lunge_speed
		attack_hitbox.activate(melee_active_duration)
		_spawn_melee_sparks()
	elif anim.frame > hit_frame:
		_set_area_active(attack_hitbox, false)


func _spawn_melee_sparks() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var dir := float(facing)
	var jaw_origin := global_position + Vector2(dir * 34.0, 14.0)

	# Brief forward snap-arc showing the extended reach of the bite
	var arc := Polygon2D.new()
	arc.color = Color(1.0, 0.85, 0.55, 0.85)
	arc.polygon = PackedVector2Array([
		Vector2(0, -16),
		Vector2(26, -12),
		Vector2(44, 0),
		Vector2(26, 12),
		Vector2(0, 16),
		Vector2(18, 8),
		Vector2(26, 0),
		Vector2(18, -8),
	])
	arc.scale = Vector2(dir * 0.7, 0.7)
	arc.global_position = jaw_origin
	arc.z_index = 5
	scene.add_child(arc)
	var arc_tween := scene.create_tween().set_parallel()
	arc_tween.tween_property(arc, "scale", Vector2(dir * 1.1, 1.0), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	arc_tween.tween_property(arc, "modulate:a", 0.0, 0.14)
	arc_tween.chain().tween_callback(arc.queue_free)

	# Forward spark burst out to the edge of the melee hitbox (~78px in front)
	var colors : Array[Color] = [
		Color(1.0, 0.92, 0.55),
		Color(1.0, 0.38, 0.28),
		Color.WHITE,
	]
	for i in 10:
		var spark := ColorRect.new()
		var sz := 3.0 if i % 3 == 0 else 2.0
		spark.size = Vector2(sz, sz)
		spark.color = colors[i % colors.size()]
		spark.z_index = 6
		spark.global_position = jaw_origin + Vector2(dir * randf_range(0.0, 10.0), randf_range(-10.0, 10.0))
		scene.add_child(spark)
		var travel := Vector2(dir * randf_range(28.0, 48.0), randf_range(-16.0, 16.0))
		var dur := randf_range(0.12, 0.2)
		var tween := scene.create_tween().set_parallel()
		tween.tween_property(spark, "global_position", spark.global_position + travel, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark, "modulate:a", 0.0, dur)
		tween.chain().tween_callback(spark.queue_free)


func _on_animation_finished() -> void:
	if state == State.ATTACK and anim.animation == "attack":
		_change_state(State.WALK)
	elif state == State.DEAD and anim.animation == "death":
		queue_free()
