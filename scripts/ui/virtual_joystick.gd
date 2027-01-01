extends Control
class_name VirtualJoystick

signal moved(vec: Vector2)

var max_radius: float = 38.0
var _touch_id: int = -1
var _knob_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	custom_minimum_size = Vector2(110, 110)
	size = Vector2(110, 110)

func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, max_radius + 14.0, Color(0.06, 0.08, 0.15, 0.30))
	draw_arc(c, max_radius + 14.0, 0.0, TAU, 32, Color(0.95, 0.91, 0.86, 0.28), 2.0)
	draw_circle(c + _knob_offset, 20.0, Color(0.95, 0.91, 0.86, 0.55))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_id == -1:
			_touch_id = event.index
			_update_pos(event.position)
			accept_event()
		elif not event.pressed and event.index == _touch_id:
			_touch_id = -1
			_knob_offset = Vector2.ZERO
			queue_redraw()
			emit_signal("moved", Vector2.ZERO)
			accept_event()
	elif event is InputEventScreenDrag and event.index == _touch_id:
		_update_pos(event.position)
		accept_event()

func _update_pos(pos: Vector2) -> void:
	_knob_offset = (pos - size * 0.5).limit_length(max_radius)
	queue_redraw()
	emit_signal("moved", _knob_offset / max_radius)
