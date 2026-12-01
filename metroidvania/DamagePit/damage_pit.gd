extends Node2D

@onready var attack_area: AttackArea = $AttackArea
@onready var respawn_point: Marker2D = $RespawnPoint

func _ready() -> void:
	# 1. Turn the damage component on permanently
	attack_area.set_active(true)
	
	# 2. Listen for when the attack component hits something
	attack_area.area_entered.connect(_on_target_hit)

func _on_target_hit(area: Area2D) -> void:
	if area is DamageArea:
		print("PIT TRIGGERED: Teleporting Player!")
		var player = area.get_parent()
		
		if player:
			# The AttackArea script automatically handles dealing the damage.
			# We only need to execute the teleport!
			player.global_position = respawn_point.global_position
			player.velocity = Vector2.ZERO
