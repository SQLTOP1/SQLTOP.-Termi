extends Control

var _elapsed: float = 0.0
const TOTAL_DURATION: float = 2.8

var _logo_frame: PanelContainer
var _logo_tex: TextureRect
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
	vbox.custom_minimum_size = Vector2(440, 340)
	vbox.offset_left = -220
	vbox.offset_right = 220
	vbox.offset_top = -170
	vbox.offset_bottom = 170
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	add_child(vbox)

	# Ícono oficial de Terralum / SQLTOP (personaje + gato naranja)
	_logo_frame = PanelContainer.new()
	_logo_frame.custom_minimum_size = Vector2(148, 148)
	_logo_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_logo_frame.pivot_offset = Vector2(74, 74)
	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = Color(0.10, 0.05, 0.10, 0.92)
	frame_sb.border_color = Color("#F4B942")
	frame_sb.set_border_width_all(3)
	frame_sb.set_corner_radius_all(22)
	frame_sb.set_content_margin_all(4)
	_logo_frame.add_theme_stylebox_override("panel", frame_sb)
	_logo_frame.modulate.a = 0.0
	vbox.add_child(_logo_frame)

	_logo_tex = TextureRect.new()
	_logo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo_tex.custom_minimum_size = Vector2(134, 134)
	var icon_res: Resource = load("res://icon.png")
	if icon_res is Texture2D:
		_logo_tex.texture = icon_res as Texture2D
	_logo_frame.add_child(_logo_tex)

	_title_lbl = Label.new()
	_title_lbl.text = "SQLTOP"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 50)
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

func _process(delta: float) -> void:
	_elapsed += delta
	var pct: float = clampf(_elapsed / TOTAL_DURATION, 0.0, 1.0)
	var logo_a: float = clampf(_elapsed / 0.55, 0.0, 1.0)
	var pulse: float = 0.92 + logo_a * 0.08 + sin(_elapsed * 3.8) * 0.015
	_logo_frame.modulate.a = logo_a
	_logo_frame.scale = Vector2(pulse, pulse)
	_title_lbl.modulate.a = clampf((_elapsed - 0.15) / 0.70, 0.0, 1.0)
	_sub_lbl.modulate.a = clampf((_elapsed - 0.40) / 0.70, 0.0, 0.88)
	_bar_fill.size.x = 280.0 * ease(pct, 0.6)

	if _elapsed >= TOTAL_DURATION:
		set_process(false)
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
