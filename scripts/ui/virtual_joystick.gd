extends Control
class_name VirtualJoystick

signal moved(vec: Vector2)

var max_radius: float = 84.0
var _touch_id: int = -1
var _knob_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	custom_minimum_size = Vector2(264, 264)
	size = Vector2(264, 264)

func _draw() -> void:
	var c: Vector2 = size * 0.5
	var outer_r: float = max_radius + 34.0
	# Fondo translúcido estilo cristal oscuro + aro exterior biselado (+20% v2.7)
	draw_circle(c, outer_r, Color(0.05, 0.08, 0.14, 0.42))
	draw_arc(c, outer_r, 0.0, TAU, 48, Color(0.96, 0.90, 0.78, 0.48), 4.0)
	draw_arc(c, outer_r - 6.0, 0.0, TAU, 40, Color(0.18, 0.77, 0.71, 0.22), 2.2)

	# Marcas direccionales sutiles (N/S/E/O)
	var mark_r: float = outer_r - 19.0
	var mark_col := Color(0.96, 0.92, 0.84, 0.32)
	draw_circle(c + Vector2(0.0, -mark_r), 4.8, mark_col)
	draw_circle(c + Vector2(0.0, mark_r), 4.8, mark_col)
	draw_circle(c + Vector2(-mark_r, 0.0), 4.8, mark_col)
	draw_circle(c + Vector2(mark_r, 0.0), 4.8, mark_col)

	# Perilla interior grande (~100 px diámetro) fácil de agarrar con el pulgar
	var knob_pos: Vector2 = c + _knob_offset
	var knob_r: float = 50.0
	draw_circle(knob_pos + Vector2(0.0, 3.5), knob_r, Color(0.02, 0.03, 0.06, 0.35))
	draw_circle(knob_pos, knob_r, Color(0.96, 0.92, 0.86, 0.78))
	draw_circle(knob_pos, knob_r - 9.5, Color(0.86, 0.94, 0.93, 0.55))
	draw_arc(knob_pos, knob_r, 0.0, TAU, 36, Color(0.18, 0.77, 0.71, 0.90), 3.4)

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
