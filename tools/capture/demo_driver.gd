extends Node

# Scripted demo of the opener loop. It is used for the README video and as a quick smoke check.
# Run it with: blazium --path . res://tools/capture/capture.tscn
# It opens the real main scene, presses the real input actions, and prints one CHECK line per rule.
# Opening capture.tscn in the editor does nothing until you run it.

const MAIN_SCENE := "res://scenes/opener.tscn"

var conducting := false
var cues: Array[Callable] = []
var cue_index := 0
var cue_clock := 0.0
var lift_floor := 0.0
var lift_peak := 0.0
var halt_x := 0.0
var passed := 0
var failed := 0
var caption: Label

func _ready() -> void:
	if conducting:
		_start()
		return
	# The capture scene only hands off: a copy of this node lives on the root so it survives scene changes.
	var conductor: Node = get_script().new()
	conductor.conducting = true
	get_tree().root.add_child.call_deferred(conductor)
	# Wait one frame so BootGuard finds this scene's camera before the swap.
	await get_tree().process_frame
	get_tree().change_scene_to_file(MAIN_SCENE)

func _start() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Run before the presenter so a pressed action counts as just pressed on the same physics frame.
	process_physics_priority = -10
	var layer := CanvasLayer.new()
	add_child(layer)
	caption = Label.new()
	caption.position = Vector2(32, 24)
	caption.add_theme_font_override("font", load("res://assets/font_m5x7/m5x7.ttf"))
	caption.add_theme_font_size_override("font_size", 48)
	caption.add_theme_color_override("font_outline_color", Color(0.137, 0.11, 0.216, 1))
	caption.add_theme_constant_override("outline_size", 10)
	# DEMO_NO_CAPTIONS=1 records clean frames, for example for the README header image.
	caption.visible = OS.get_environment("DEMO_NO_CAPTIONS") != "1"
	layer.add_child(caption)
	cues = [
		_wait.bind(1.0, "Platformer: run, leap, reach the flag"),
		_walk_to.bind(222.0, "A and D walk. Stop on the spikes."),
		_wait.bind(0.6, "Standing on the spikes"),
		_refuse_goal,
		_wait.bind(1.6, "Goal refused while on the spikes"),
		_leap_twice,
		_watch_lift,
		_wait.bind(0.8, "Space leaps once. A second press in the air is ignored."),
		_halt_on,
		_halt_hold,
		_halt_off,
		_walk_to.bind(9999.0, "Walk into the flag"),
		_wait.bind(3.0, "Goal counted. On to scenes/span.tscn"),
		_finish,
	]

func _physics_process(delta: float) -> void:
	if not conducting or cue_index >= cues.size():
		return
	cue_clock += delta
	if cues[cue_index].call():
		cue_index += 1
		cue_clock = 0.0

func _runner() -> CharacterBody2D:
	var scene := get_tree().current_scene
	if scene == null or scene.name != "Opener":
		return null
	return scene.get_node("Runner")

func _rules() -> Object:
	var scene := get_tree().current_scene
	if scene == null or not ("rules" in scene):
		return null
	return scene.rules

func _say(text: String) -> void:
	caption.text = text
	print("DEMO: ", text)

func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("CHECK %s: %s %s" % [label, "PASS" if ok else "FAIL", detail])

func _wait(seconds: float, text: String) -> bool:
	if cue_clock <= get_physics_process_delta_time() * 1.5:
		_say(text)
	return cue_clock >= seconds

func _walk_to(goal_x: float, text: String) -> bool:
	if not Input.is_action_pressed("stride_east"):
		_say(text)
		Input.action_press("stride_east")
	if get_tree().current_scene == null:
		return false
	var runner := _runner()
	if runner == null:
		# The goal changed the scene, so the walk is over.
		Input.action_release("stride_east")
		_check("goal_advances_to_span", get_tree().current_scene.scene_file_path == "res://scenes/span.tscn")
		return true
	if runner.position.x >= goal_x:
		Input.action_release("stride_east")
		_check("runner_on_hazard", _rules().on_hazard, "x=%.0f" % runner.position.x)
		return true
	if cue_clock > 6.0:
		Input.action_release("stride_east")
		_check("walk_reached_mark", false, "stuck at x=%.0f" % runner.position.x)
		return true
	return false

func _refuse_goal() -> bool:
	# The same path the goal area uses: it asks the live rules and shows the refusal on screen.
	var refused: bool = get_tree().current_scene.attempt_goal() == false
	_check("goal_refused_on_hazard", refused and not _rules().may_span())
	return true

func _leap_twice() -> bool:
	var runner := _runner()
	var frame := int(round(cue_clock / get_physics_process_delta_time()))
	if frame <= 1:
		lift_floor = runner.position.y
		lift_peak = runner.position.y
		Input.action_press("leap")
	elif frame == 2 or frame == 6:
		Input.action_release("leap")
	elif frame == 4:
		Input.action_press("leap")
	lift_peak = minf(lift_peak, runner.position.y)
	return frame >= 6

func _watch_lift() -> bool:
	var runner := _runner()
	lift_peak = minf(lift_peak, runner.position.y)
	if cue_clock > 0.3 and runner.is_on_floor():
		var rise := lift_floor - lift_peak
		_check("single_leap_only", rise > 20.0 and rise < 55.0, "rise=%.1f" % rise)
		return true
	return cue_clock > 2.0

func _halt_on() -> bool:
	_say("Esc pauses")
	_tap_halt()
	halt_x = _runner().position.x
	Input.action_press("stride_east")
	return true

func _halt_hold() -> bool:
	return cue_clock >= 1.2

func _halt_off() -> bool:
	_check("halt_freezes_runner", get_tree().paused and is_equal_approx(_runner().position.x, halt_x))
	Input.action_release("stride_east")
	_tap_halt()
	_check("halt_resumes", not get_tree().paused)
	return true

func _tap_halt() -> void:
	var press := InputEventAction.new()
	press.action = "halt"
	press.pressed = true
	Input.parse_input_event(press)
	var lift := InputEventAction.new()
	lift.action = "halt"
	Input.parse_input_event(lift)
	Input.flush_buffered_events()

func _finish() -> bool:
	print("DEMO done: pass=%d fail=%d" % [passed, failed])
	get_tree().quit(failed)
	return true
