extends Control

var _elapsed: float = 0.0
const TOTAL_DURATION := 2.8

var _logo_canvas: Control
var _title_lbl: Label
var _sub_lbl: Label
var _bar_fill: ColorRect
var _bar_bg: ColorRect

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Fondo carmesí oscuro elegante estilo estudio profesional
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#1F0B16")
	add_child(bg)

	# Contenedor central
	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vbox.custom_minimum_size = Vector2(420, 290)
	vbox.offset_left = -210; vbox.offset_right = 210
	vbox.offset_top = -145; vbox.offset_bottom = 145
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	add_child(vbox)

	# Logo geométrico voxel animado (cubo prisma)
	_logo_canvas = Control.new()
	_logo_canvas.custom_minimum_size = Vector2(120, 120)
	_logo_canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_logo_canvas.draw.connect(_draw_voxel_logo)
	vbox.add_child(_logo_canvas)

	_title_lbl = Label.new()
	_title_lbl.text = "SQLTOP"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 52)
	_title_lbl.add_theme_color_override("font_color", Color("#F4B942"))
	_title_lbl.modulate.a = 0.0
	vbox.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.text = "PRESENTS"
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_size_override("font_size", 16)
	_sub_lbl.add_theme_color_override("font_color", Color("#E8D9E0"))
	_sub_lbl.modulate.a = 0.0
	vbox.add_child(_sub_lbl)

	# Barra de carga fluida
	_bar_bg = ColorRect.new()
	_bar_bg.custom_minimum_size = Vector2(280, 7)
	_bar_bg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar_bg.color = Color(0.12, 0.05, 0.09, 0.9)
	vbox.add_child(_bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.color = Color("#2EC4B6")
	_bar_fill.size = Vector2(0, 7)
	_bar_bg.add_child(_bar_fill)

	GameState.play_tone(330.0, 520.0, 0.25, 0.16)

func _draw_voxel_logo() -> void:
	var c := Vector2(60, 60)
	var pulse := 0.85 + clampf(_elapsed * 0.6, 0.0, 0.15) + sin(_elapsed * 4.5) * 0.03
	var r := 44.0 * pulse
	var top := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.88, -r * 0.45), c + Vector2(0, 0), c + Vector2(-r * 0.88, -r * 0.45)])
	var left := PackedVector2Array([c + Vector2(-r * 0.88, -r * 0.45), c, c + Vector2(0, r * 0.95), c + Vector2(-r * 0.88, r * 0.48)])
	var right := PackedVector2Array([c + Vector2(r * 0.88, -r * 0.45), c, c + Vector2(0, r * 0.95), c + Vector2(r * 0.88, r * 0.48)])
	var prism := PackedVector2Array([c + Vector2(0, -r * 0.68), c + Vector2(r * 0.36, -r * 0.45), c + Vector2(0, -r * 0.22), c + Vector2(-r * 0.36, -r * 0.45)])
	_logo_canvas.draw_colored_polygon(top, Color("#5E9E52"))
	_logo_canvas.draw_colored_polygon(left, Color("#4A586E"))
	_logo_canvas.draw_colored_polygon(right, Color("#C86D51"))
	_logo_canvas.draw_colored_polygon(prism, Color("#2EC4B6"))

func _process(delta: float) -> void:
	_elapsed += delta
	var pct := clampf(_elapsed / TOTAL_DURATION, 0.0, 1.0)
	_logo_canvas.queue_redraw()
	_title_lbl.modulate.a = clampf(_elapsed / 0.75, 0.0, 1.0)
	_sub_lbl.modulate.a = clampf((_elapsed - 0.35) / 0.75, 0.0, 0.88)
	_bar_fill.size.x = 280.0 * ease(pct, 0.6)

	if _elapsed >= TOTAL_DURATION:
		set_process(false)
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
