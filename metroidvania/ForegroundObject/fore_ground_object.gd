extends Sprite2D

var fade_tween : Tween

func _fade_to(target_alpha: float) -> void:
	# Kill the previous tween if the player rapidly enters and exits
	if fade_tween:
		fade_tween.kill()
		
	fade_tween = create_tween()
	# Fades the alpha (opacity) to the target number over 0.25 seconds
	fade_tween.tween_property(self, "modulate:a", target_alpha, 0.25)


func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is Player: 
		_fade_to(0.4) # Drops to 40% opacit


func _on_area_2d_body_exited(body: Node2D) -> void:
	if body is Player:
		_fade_to(1.0)
