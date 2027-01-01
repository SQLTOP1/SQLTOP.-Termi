extends Node3D

var _world: VoxelWorld
var _sky: SkyController
var _cam_pivot: Node3D
var _cam: Camera3D
var _opts_panel: PanelContainer

func _ready() -> void:
	# Mundo 3D real en tiempo real detrás del menú principal
	_sky = SkyController.new()
	add_child(_sky)

	_world = VoxelWorld.new()
	add_child(_world)
	_world.preload_around(Vector3(8, 12, 8), 2)

	_cam_pivot = Node3D.new()
	_cam_pivot.position = Vector3(8.0, 16.5, 8.0)
	add_child(_cam_pivot)

	_cam = Camera3D.new()
	_cam.position = Vector3(0.0, 6.0, 22.0)
	_cam.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
	_cam_pivot.add_child(_cam)
	_sky.follow_target = _cam_pivot

	_build_menu_ui()

func _process(delta: float) -> void:
	_cam_pivot.rotate_y(delta * 0.14)

func _build_menu_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vbox.offset_left = -180; vbox.offset_right = 180
	vbox.offset_top = -155; vbox.offset_bottom = 155
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	root.add_child(vbox)

	var title := Label.new()
	title.text = "TERRALUM"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color("#F4B942"))
	title.add_theme_color_override("font_shadow_color", Color(0.05, 0.07, 0.14, 0.9))
	title.add_theme_constant_override("shadow_offset_y", 4)
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "Crónicas del Prisma Vivo · SQLTOP"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color("#F2E9DC"))
	vbox.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	vbox.add_child(spacer)

	var btn_play := _make_btn("Jugar Supervivencia", Color("#2EC4B6"))
	btn_play.pressed.connect(func():
		GameState.load_existing_save = false
		GameState.delete_saved_world()
		get_tree().change_scene_to_file("res://scenes/game_world.tscn")
	)
	vbox.add_child(btn_play)

	var btn_cont := _make_btn("Continuar Mundo", Color("#5E9E52"))
	btn_cont.disabled = not GameState.has_saved_world()
	btn_cont.pressed.connect(func():
		GameState.load_existing_save = true
		get_tree().change_scene_to_file("res://scenes/game_world.tscn")
	)
	vbox.add_child(btn_cont)

	var btn_opt := _make_btn("Opciones", Color("#4A586E"))
	btn_opt.pressed.connect(func(): _opts_panel.visible = not _opts_panel.visible)
	vbox.add_child(btn_opt)

	# Panel discreto de opciones
	_opts_panel = PanelContainer.new()
	_opts_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_opts_panel.offset_left = -190; _opts_panel.offset_right = 190
	_opts_panel.offset_top = -110; _opts_panel.offset_bottom = 110
	_opts_panel.visible = false
	root.add_child(_opts_panel)

	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 10)
	_opts_panel.add_child(ov)

	var oh := Label.new()
	oh.text = "Opciones de Rendimiento y Control"
	oh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov.add_child(oh)

	var sens_lbl := Label.new()
	sens_lbl.text = "Sensibilidad táctil"
	ov.add_child(sens_lbl)

	var sl := HSlider.new()
	sl.min_value = 0.002; sl.max_value = 0.010; sl.step = 0.0005
	sl.value = GameState.touch_sensitivity
	sl.value_changed.connect(func(v: float): GameState.touch_sensitivity = v)
	ov.add_child(sl)

	var vd_row := HBoxContainer.new()
	vd_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ov.add_child(vd_row)
	for pair in [["Bajo", 2], ["Medio", 3], ["Alto", 4]]:
		var b := Button.new()
		b.text = pair[0]
		b.pressed.connect(func(): GameState.view_distance_chunks = pair[1])
		vd_row.add_child(b)

	var close_b := Button.new()
	close_b.text = "Cerrar"
	close_b.pressed.connect(func(): _opts_panel.visible = false)
	ov.add_child(close_b)

func _make_btn(txt: String, accent: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(280, 44)
	b.add_theme_font_size_override("font_size", 17)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.10, 0.18, 0.82)
	sb.border_color = accent
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	b.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = accent * Color(1, 1, 1, 0.35)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
	return b
