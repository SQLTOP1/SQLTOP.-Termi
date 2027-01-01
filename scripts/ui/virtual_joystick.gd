extends Control
class_name VirtualJoystick

signal moved(vec: Vector2)

var max_radius: float = 52.0
var _touch_id: int = -1
var _knob_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	custom_minimum_size = Vector2(154, 154)
	size = Vector2(154, 154)

func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, max_radius + 18.0, Color(0.06, 0.08, 0.15, 0.34))
	draw_arc(c, max_radius + 18.0, 0.0, TAU, 36, Color(0.95, 0.91, 0.86, 0.35), 2.5)
	draw_circle(c + _knob_offset, 27.0, Color(0.95, 0.91, 0.86, 0.62))
	draw_arc(c + _knob_offset, 27.0, 0.0, TAU, 28, Color(0.18, 0.77, 0.71, 0.65), 2.0)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var ev_t := event as InputEventScreenTouch
		if ev_t.pressed and _touch_id == -1:
			_touch_id = ev_t.index
			_update_pos(ev_t.position)
			accept_event()
		elif not ev_t.pressed and ev_t.index == _touch_id:
			_touch_id = -1
			_knob_offset = Vector2.ZERO
			queue_redraw()
			emit_signal("moved", Vector2.ZERO)
			accept_event()
	elif event is InputEventScreenDrag:
		var ev_d := event as InputEventScreenDrag
		if ev_d.index == _touch_id:
			_update_pos(ev_d.position)
			accept_event()

func _update_pos(pos: Vector2) -> void:
	_knob_offset = (pos - size * 0.5).limit_length(max_radius)
	queue_redraw()
	emit_signal("moved", _knob_offset / max_radius)
