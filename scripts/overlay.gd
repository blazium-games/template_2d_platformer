extends CanvasLayer

# Text on top of the level: title, controls, one rule notice at a time, and the pause veil.

@onready var notice: Label = $Frame/Notice
@onready var veil: Control = $Frame/PauseVeil

var notice_fade: Tween

func _process(_delta: float) -> void:
	# BootGuard owns pausing; the veil only mirrors it.
	veil.visible = get_tree().paused

# Shows one notice. A hold of 0 keeps it up until the next notice.
func tell(text: String, tint: Color = Color.WHITE, hold: float = 1.6) -> void:
	notice.text = text
	notice.modulate = tint
	notice.pivot_offset = notice.size * 0.5
	notice.scale = Vector2(1.2, 1.2)
	if notice_fade != null:
		notice_fade.kill()
	notice_fade = create_tween()
	notice_fade.tween_property(notice, "scale", Vector2.ONE, 0.15)
	if hold > 0.0:
		notice_fade.tween_interval(hold)
		notice_fade.tween_property(notice, "modulate:a", 0.0, 0.4)
