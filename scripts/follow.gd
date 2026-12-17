extends Node2D

var bob := 0.0

func _ready() -> void:
	$SheetLens.make_current()

func _process(delta: float) -> void:
	bob += delta
	$MovingStep.position.y = 160.0 + sin(bob) * 24.0
	# The frog rides the step; the backdrop drifts like in the opener.
	$Rider.position.y = $MovingStep.position.y - 4.0
	$Backdrop.region_rect.position.y -= delta * 12.0
