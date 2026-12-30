class_name VirtualJoystick
extends Control
## Crisp multi-touch virtual joystick for mobile movement.
## Supports simultaneous touch with camera drag and action buttons.

@export var max_radius: float = 72.0
@export var knob_radius: float = 30.0

var output: Vector2 = Vector2.ZERO

var _touch_index: int = -1
var _knob_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(max_radius * 2.4, max_radius * 2.4)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	var rect := get_global_rect()
	var center := rect.get_center()

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _touch_index == -1 and rect.has_point(st.position):
			_touch_index = st.index
			_update_knob(st.position - center)
			get_viewport().set_input_as_handled()
		elif not st.pressed and st.index == _touch_index:
			_reset()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _touch_index:
			_update_knob(sd.position - center)
			get_viewport().set_input_as_handled()
	elif not OS.has_feature("mobile"):
		# Desktop testing fallback only (avoids conflict with emulated touch on Android)
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed and _touch_index == -1 and rect.has_point(mb.position):
					_touch_index = 999
					_update_knob(mb.position - center)
				elif not mb.pressed and _touch_index == 999:
					_reset()
		elif event is InputEventMouseMotion and _touch_index == 999:
			_update_knob(event.position - center)

func _update_knob(delta: Vector2) -> void:
	var dist := delta.length()
	if dist > max_radius:
		delta = delta.normalized() * max_radius
	_knob_offset = delta

	var normalized := delta / max_radius
	var dz := GameState.joystick_deadzone
	if normalized.length() < dz:
		output = Vector2.ZERO
	else:
		output = normalized
	queue_redraw()

func _reset() -> void:
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	output = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, max_radius, Color(0.08, 0.08, 0.08, 0.42))
	draw_arc(c, max_radius, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.55), 3.0)
	var tick_col := Color(1.0, 1.0, 1.0, 0.35)
	draw_line(c + Vector2(0, -max_radius + 10), c + Vector2(0, -max_radius + 20), tick_col, 3.0)
	draw_line(c + Vector2(0, max_radius - 10), c + Vector2(0, max_radius - 20), tick_col, 3.0)
	draw_line(c + Vector2(-max_radius + 10, 0), c + Vector2(-max_radius + 20, 0), tick_col, 3.0)
	draw_line(c + Vector2(max_radius - 10, 0), c + Vector2(max_radius - 20, 0), tick_col, 3.0)

	var kp := c + _knob_offset
	draw_circle(kp + Vector2(0, 3), knob_radius, Color(0.0, 0.0, 0.0, 0.35))
	draw_circle(kp, knob_radius, Color(0.84, 0.84, 0.84, 0.86))
	draw_arc(kp, knob_radius, 0.0, TAU, 32, Color(0.22, 0.22, 0.22, 0.85), 3.0)
