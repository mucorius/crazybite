extends ScrollContainer

# Godot sends the primary finger as a left mouse button too. Use one event
# stream for both devices, so a touch never moves the list twice.
const SLOP := 12.
const FRICTION := 4.8
const MAX_SPEED := 4800.
var _origin := Vector2.ZERO
var _last_y := 0.
var _offset := 0.
var _velocity := 0.
var _time := 0
var _tracking := false
var _scrolling := false
var _sliding := false
var _braking := false
var _slider: HSlider


func _ready() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	# Keep native wheel, trackpad and scrollbar handling. Direct dragging has
	# its own velocity estimate, including flicks shorter than a physics tick.
	scroll_deadzone = 100000
	gui_input.connect(_press)
	child_entered_tree.connect(_bind_control)
	visibility_changed.connect(_reset)
	set_process(false)


func _bind_control(control: Node) -> void:
	# Cards get rebuilt when changing categories. Subscribe as they enter,
	# so scrolling itself never traverses or rebinds the whole list.
	if not control is Control or control is ScrollBar: return
	if not control.child_entered_tree.is_connected(_bind_control):
		control.child_entered_tree.connect(_bind_control)
	if control is HSlider:
		# Wait for the gesture axis before writing a setting.
		control.mouse_filter = MOUSE_FILTER_IGNORE
	elif control.mouse_filter == MOUSE_FILTER_STOP and not control.gui_input.is_connected(_press):
		control.gui_input.connect(_press)


func _press(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed: return
	if event.button_index != MOUSE_BUTTON_LEFT:
		set_process(false)
		return
	if _tracking: return
	var braking := is_processing() and absf(_velocity) > 100.
	_reset()
	_tracking = true
	_origin = event.global_position
	_last_y = _origin.y
	_time = Time.get_ticks_usec()
	_offset = scroll_vertical
	_scrolling = braking
	if braking:
		# Button presses are registered after gui_input. Cancel on release
		# if the finger only stopped a moving list.
		_braking = true
	for slider: HSlider in find_children("*", "HSlider", true, false):
		if slider.is_visible_in_tree() and slider.editable and slider.get_global_rect().has_point(_origin):
			_slider = slider
			break


func _input(event: InputEvent) -> void:
	if not _tracking:
		var wheel: bool = event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT
		if is_processing() and (wheel or event is InputEventPanGesture):
			set_process(false)
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_reset()
			return
		var distance := motion.position - _origin
		if not _scrolling and not _sliding:
			if distance.length() < SLOP: return
			_sliding = is_instance_valid(_slider) and absf(distance.x) > absf(distance.y)
			_scrolling = not _sliding
			if _scrolling: propagate_notification(NOTIFICATION_SCROLL_BEGIN)
		if _sliding:
			_set_slider(motion.position.x)
		else:
			var now := Time.get_ticks_usec()
			var dt := clampf((now - _time) * .000001, .008, .12)
			var dy := _last_y - motion.position.y
			var speed := clampf(dy / dt, -MAX_SPEED, MAX_SPEED)
			_velocity = lerpf(_velocity, speed, 1. - exp(-dt * 32.))
			_last_y = motion.position.y
			_time = now
			_move(dy)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_tracking = false
		if _scrolling:
			# Cancels pressed buttons even if a flick ends on the same row.
			if _braking: propagate_notification(NOTIFICATION_SCROLL_BEGIN)
			propagate_notification(NOTIFICATION_SCROLL_END)
			if absf(_velocity) > 55. and Time.get_ticks_usec() - _time < 95000:
				set_process(true)
		else:
			_set_slider(event.position.x)
		_slider = null


func _set_slider(x: float) -> void:
	if not is_instance_valid(_slider): return
	var knob := _slider.get_theme_icon("grabber").get_width()
	var track := _slider.get_global_rect()
	_slider.ratio = clampf((x - track.position.x - knob * .5) / maxf(1., track.size.x - knob), 0., 1.)


func _move(dy: float) -> void:
	var bar := get_v_scroll_bar()
	_offset = clampf(_offset + dy, 0., maxf(0., bar.max_value - bar.page))
	scroll_vertical = roundi(_offset)
	if _offset <= 0. or _offset >= bar.max_value - bar.page:
		_velocity = 0.


func _process(delta: float) -> void:
	var decay := exp(-FRICTION * delta)
	_move(_velocity * (1. - decay) / FRICTION)
	_velocity *= decay
	if absf(_velocity) < 22.: set_process(false)


func _reset() -> void:
	set_process(false)
	_tracking = false
	_scrolling = false
	_sliding = false
	_braking = false
	_slider = null
	_velocity = 0.
