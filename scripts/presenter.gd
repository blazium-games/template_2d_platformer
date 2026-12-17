extends Node2D

const Rules = preload("res://scripts/rules.gd")
var rules = Rules.new()

const FROG_IDLE := preload("res://assets/pixelfrog_pixel_adventure_1/frog_idle.png")
const FROG_RUN := preload("res://assets/pixelfrog_pixel_adventure_1/frog_run.png")
const FROG_RISE := preload("res://assets/pixelfrog_pixel_adventure_1/frog_rise.png")
const FROG_FALL := preload("res://assets/pixelfrog_pixel_adventure_1/frog_fall.png")
const FROG_HIT := preload("res://assets/pixelfrog_pixel_adventure_1/frog_hit.png")
const FLAG_OUT := preload("res://assets/pixelfrog_pixel_adventure_1/flag_out.png")
const WARN_TINT := Color(1.0, 0.45, 0.45)
const CLEAR_TINT := Color(0.75, 1.0, 0.75)
const ACCENT_TINT := Color(0.86, 0.6, 1.0)

@onready var runner: CharacterBody2D = $Runner
@onready var hazard: Area2D = $HazardStrip
@onready var goal: Area2D = $GoalStrip
@onready var look: Sprite2D = $Runner/RunnerLook
@onready var flag: Sprite2D = $GoalStrip/GoalLook
@onready var lens: Camera2D = $SheetLens
@onready var overlay: CanvasLayer = $Overlay
@onready var backdrop: Sprite2D = $Backdrop

# Feedback only: none of these change the rules.
var cheering := false
var hurt_left := 0.0
var shake_left := 0.0
var was_grounded := true

func _ready() -> void:
	$SheetLens.make_current()
	hazard.body_entered.connect(_hazard_in)
	hazard.body_exited.connect(_hazard_out)
	goal.body_entered.connect(_goal_in)
	overlay.tell("Reach the flag. Spikes block the goal.", ACCENT_TINT, 2.5)

func _hazard_in(hit: Node2D) -> void:
	if hit == runner:
		rules.mark_hazard()
		hurt_left = 0.35
		$Sounds/SpikeSound.play()
		look.modulate = WARN_TINT
		create_tween().tween_property(look, "modulate", Color.WHITE, 0.4)
		_shake(3.0)
		overlay.tell("Ouch! Spikes. The goal will not count while you stand here.", WARN_TINT, 0.0)

func _hazard_out(hit: Node2D) -> void:
	if hit == runner:
		rules.clear_hazard()
		overlay.tell("Clear of the spikes", CLEAR_TINT, 0.8)

func _goal_in(hit: Node2D) -> void:
	if hit == runner and not cheering:
		attempt_goal()

# Asks the rules for the goal and shows the answer. True when the follow-on scene opens.
func attempt_goal() -> bool:
	if not rules.try_goal() or not rules.may_span():
		$Sounds/RefuseSound.play()
		overlay.tell("Goal refused: step off the spikes first", WARN_TINT)
		_shake(2.0)
		return false
	cheering = true
	$Sounds/GoalSound.play()
	flag.show_strip(FLAG_OUT, 26, false)
	$GoalStrip/Cheer.emitting = true
	overlay.tell("Goal!", CLEAR_TINT, 0.0)
	# Paused time does not count, so Escape during the cheer also holds the scene change.
	get_tree().create_timer(1.4, false).timeout.connect(_go.bind("res://scenes/span.tscn"))
	return true

var air_time := 0.0

func _physics_process(delta: float) -> void:
	var axis := Input.get_action_strength("stride_east") - Input.get_action_strength("stride_west")
	runner.velocity.x = 0.0 if cheering else axis * 180.0
	if runner.is_on_floor():
		air_time = 0.0
		rules.coyote_used = false
	else:
		air_time += delta
	if Input.is_action_just_pressed("leap") and (runner.is_on_floor() or rules.coyote_hop(air_time)):
		# One leap per stay in the air, so a fast second press is not a free double leap.
		rules.coyote_used = true
		runner.velocity.y = -280.0
		$Sounds/LeapSound.play()
		_squash(Vector2(0.75, 1.3))
	runner.velocity.y += 800.0 * delta
	runner.move_and_slide()
	if runner.is_on_floor() and not was_grounded:
		_squash(Vector2(1.3, 0.75))
	was_grounded = runner.is_on_floor()

func _process(delta: float) -> void:
	hurt_left = maxf(hurt_left - delta, 0.0)
	_pick_pose()
	backdrop.region_rect.position.y -= delta * 12.0
	if shake_left > 0.0:
		lens.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_left
		shake_left = move_toward(shake_left, 0.0, delta * 12.0)
	else:
		lens.offset = Vector2.ZERO

func _pick_pose() -> void:
	if hurt_left > 0.0:
		look.show_strip(FROG_HIT, 7, false)
	elif not runner.is_on_floor():
		look.show_strip(FROG_RISE if runner.velocity.y < 0.0 else FROG_FALL, 1)
	elif absf(runner.velocity.x) > 1.0:
		look.show_strip(FROG_RUN, 12)
	else:
		look.show_strip(FROG_IDLE, 11)
	if runner.velocity.x != 0.0:
		look.flip_h = runner.velocity.x < 0.0

# Stretch on take-off, squash on landing, with a puff of dust either way.
func _squash(stretch: Vector2) -> void:
	look.scale = stretch
	create_tween().tween_property(look, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	$Runner/DustPuff.restart()

func _shake(strength: float) -> void:
	shake_left = maxf(shake_left, strength)

func _go(next_path: String) -> void:
	# Deferred so the swap never lands inside a physics or timer callback.
	get_tree().change_scene_to_file.call_deferred(next_path)
