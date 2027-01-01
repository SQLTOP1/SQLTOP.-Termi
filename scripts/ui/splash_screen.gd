extends Control

var _elapsed: float = 0.0
const TOTAL_DURATION: float = 2.6

var _logo_frame: PanelContainer = null
var _logo_tex: TextureRect = null
var _title_lbl: Label = null
var _sub_lbl: Label = null
var _bar_fill: ColorRect = null
var _bar_bg: PanelContainer = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Fondo carmesí oscuro elegante a pantalla completa
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#1B0A15")
	add_child(bg)

	# CenterContainer a pantalla completa garantiza centrado perfecto en cualquier relación (16:9, 20:9, 21:9)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	center.add_child(vbox)

	# Ícono oficial cuadrado de Terralum / SQLTOP (~140x140 px)
	_logo_frame = PanelContainer.new()
	_logo_frame.custom_minimum_size = Vector2(144, 144)
	_logo_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_logo_frame.pivot_offset = Vector2(72, 72)
	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = Color(0.10, 0.05, 0.10, 0.94)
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
	_logo_tex.custom_minimum_size = Vector2(132, 132)
	var icon_res: Resource = load("res://icon.png")
	if icon_res is Texture2D:
		_logo_tex.texture = icon_res as Texture2D
	_logo_frame.add_child(_logo_tex)

	_title_lbl = Label.new()
	_title_lbl.text = "SQLTOP"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 52)
	_title_lbl.add_theme_color_override("font_color", Color("#F6C34A"))
	_title_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.06, 0.9))
	_title_lbl.add_theme_constant_override("shadow_offset_y", 3)
	_title_lbl.modulate.a = 0.0
	vbox.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.text = "PRESENTS"
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_size_override("font_size", 16)
	_sub_lbl.add_theme_color_override("font_color", Color("#E8D9E0"))
	_sub_lbl.modulate.a = 0.0
	vbox.add_child(_sub_lbl)

	# Barra de progreso perfectamente centrada debajo
	_bar_bg = PanelContainer.new()
	_bar_bg.custom_minimum_size = Vector2(280, 10)
	_bar_bg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var bar_sb := StyleBoxFlat.new()
	bar_sb.bg_color = Color(0.09, 0.04, 0.08, 0.95)
	bar_sb.border_color = Color(0.95, 0.78, 0.35, 0.35)
	bar_sb.set_border_width_all(1)
	bar_sb.set_corner_radius_all(5)
	_bar_bg.add_theme_stylebox_override("panel", bar_sb)
	vbox.add_child(_bar_bg)

	var bar_holder := Control.new()
	bar_holder.custom_minimum_size = Vector2(276, 8)
	_bar_bg.add_child(bar_holder)

	_bar_fill = ColorRect.new()
	_bar_fill.color = Color("#2EC4B6")
	_bar_fill.position = Vector2(0, 1)
	_bar_fill.size = Vector2(0, 6)
	bar_holder.add_child(_bar_fill)

	GameState.play_tone(330.0, 520.0, 0.25, 0.16)

func _process(delta: float) -> void:
	_elapsed += delta
	var pct: float = clampf(_elapsed / TOTAL_DURATION, 0.0, 1.0)
	var logo_a: float = clampf(_elapsed / 0.55, 0.0, 1.0)
	var pulse: float = 0.94 + logo_a * 0.06 + sin(_elapsed * 3.8) * 0.014
	if _logo_frame != null:
		_logo_frame.modulate.a = logo_a
		_logo_frame.scale = Vector2(pulse, pulse)
	if _title_lbl != null:
		_title_lbl.modulate.a = clampf((_elapsed - 0.15) / 0.65, 0.0, 1.0)
	if _sub_lbl != null:
		_sub_lbl.modulate.a = clampf((_elapsed - 0.38) / 0.65, 0.0, 0.88)
	if _bar_fill != null:
		_bar_fill.size.x = 276.0 * ease(pct, 0.6)

	if _elapsed >= TOTAL_DURATION:
		set_process(false)
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
