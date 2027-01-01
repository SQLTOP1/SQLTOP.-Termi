extends Node3D

var _world: VoxelWorld = null
var _sky: SkyController = null
var _cam_pivot: Node3D = null
var _cam: Camera3D = null
var _opts_panel: PanelContainer = null
var _fallback_bg: ColorRect = null
var _bg_faded: bool = false
var _diorama_spawned: bool = false

func _ready() -> void:
	# 1. Construir primero la interfaz táctil a pantalla completa (100% inmediata en Android)
	_build_menu_ui()
	# 2. Cargar el escenario 3D cinematográfico vivo de forma diferida y ligera
	call_deferred("_setup_3d_background")

func _setup_3d_background() -> void:
	_sky = SkyController.new()
	add_child(_sky)

	_cam_pivot = Node3D.new()
	_cam_pivot.position = Vector3(8.5, 13.5, 8.5)
	add_child(_cam_pivot)

	_cam = Camera3D.new()
	_cam.position = Vector3(0.0, 5.2, 16.5)
	_cam.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
	_cam.fov = 65.0
	_cam.far = 110.0
	_cam_pivot.add_child(_cam)
	_cam.current = true
	_sky.follow_target = _cam_pivot

	_world = VoxelWorld.new()
	_world.enable_collision = false
	_world.view_radius_override = 1
	_world.max_chunks_per_frame = 1
	add_child(_world)
	_world.focus_target = _cam_pivot

func _spawn_menu_diorama() -> void:
	if _world == null:
		return
	var gy: int = int(_world.get_ground_y(8.5, 8.5))
	if gy <= VoxelWorld.WATER_LEVEL + 1:
		gy = VoxelWorld.WATER_LEVEL + 2
	if _cam_pivot != null:
		_cam_pivot.position = Vector3(8.5, float(gy) + 1.2, 8.5)

	# Fogata encendida con luz cálida y humo en el claro del menú
	_world.place_campfire_fx(Vector3i(8, gy, 8))

	# Animales pixel-art vivos caminando alrededor de la fogata
	var showcase: Array = [
		["orange_cat", Vector3(10.5, float(gy), 9.2)],
		["deer", Vector3(5.2, float(gy), 11.4)],
		["sheep", Vector3(12.2, float(gy), 5.6)]
	]
	for entry_raw in showcase:
		var entry: Array = entry_raw
		var mob := VoxelMob.new()
		mob.mob_type = str(entry[0])
		mob.world_ref = _world
		mob.decorative_mode = true
		mob.herd_anchor = Vector3(8.5, float(gy), 8.5)
		add_child(mob)
		var sp: Vector3 = entry[1]
		mob.global_position = Vector3(sp.x, _world.get_ground_y(sp.x, sp.z), sp.z)

func _process(delta: float) -> void:
	if _cam_pivot != null:
		_cam_pivot.rotate_y(delta * 0.13)
	if _world != null and _world.built_chunk_count >= 1:
		if not _diorama_spawned:
			_diorama_spawned = true
			_spawn_menu_diorama()
		if not _bg_faded and _fallback_bg != null:
			_fallback_bg.modulate.a = maxf(0.0, _fallback_bg.modulate.a - delta * 2.2)
			if _fallback_bg.modulate.a <= 0.01:
				_fallback_bg.visible = false
				_bg_faded = true

func _build_menu_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	# Fondo de respaldo degradado elegante mientras se genera el primer chunk 3D
	_fallback_bg = ColorRect.new()
	_fallback_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fallback_bg.color = Color("#111A2E")
	_fallback_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fallback_bg)

	# Viñeta sutil para legibilidad sobre el escenario 3D vivo
	var scrim := ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.04, 0.07, 0.13, 0.32)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(scrim)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vbox.offset_left = -215
	vbox.offset_right = 215
	vbox.offset_top = -195
	vbox.offset_bottom = 195
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 11)
	root.add_child(vbox)

	# Título estilizado TERRALUM con sombra profunda y acento dorado-cian
	var title := Label.new()
	title.text = "TERRALUM"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", Color("#F6C34A"))
	title.add_theme_color_override("font_shadow_color", Color(0.04, 0.08, 0.16, 0.95))
	title.add_theme_color_override("font_outline_color", Color("#2EC4B6"))
	title.add_theme_constant_override("outline_size", 5)
	title.add_theme_constant_override("shadow_offset_y", 5)
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "SQLTOP EDITION · v2.1 NEXT-GEN VOXEL"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color("#BCEEE8"))
	sub.add_theme_color_override("font_shadow_color", Color(0.04, 0.06, 0.12, 0.9))
	sub.add_theme_constant_override("shadow_offset_y", 2)
	vbox.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(spacer)

	var btn_play := _make_btn("Jugar Supervivencia", Color("#2EC4B6"), 61)
	btn_play.pressed.connect(func() -> void:
		GameState.play_sfx("pop")
		GameState.creative_mode = false
		GameState.load_existing_save = false
		GameState.delete_saved_world()
		get_tree().change_scene_to_file("res://scenes/game_world.tscn")
	)
	vbox.add_child(btn_play)

	var btn_creative := _make_btn("Modo Creativo (Vuelo)", Color("#F4B942"), 8)
	btn_creative.pressed.connect(func() -> void:
		GameState.play_sfx("pop")
		GameState.creative_mode = true
		GameState.load_existing_save = false
		GameState.delete_saved_world()
		get_tree().change_scene_to_file("res://scenes/game_world.tscn")
	)
	vbox.add_child(btn_creative)

	var btn_cont := _make_btn("Continuar Mundo", Color("#5E9E52"), 29)
	btn_cont.disabled = not GameState.has_saved_world()
	btn_cont.pressed.connect(func() -> void:
		GameState.play_sfx("pop")
		GameState.load_existing_save = true
		get_tree().change_scene_to_file("res://scenes/game_world.tscn")
	)
	vbox.add_child(btn_cont)

	var btn_opt := _make_btn("Opciones", Color("#647692"), 71)
	btn_opt.pressed.connect(func() -> void:
		GameState.play_sfx("pop")
		if _opts_panel != null:
			_opts_panel.visible = not _opts_panel.visible
	)
	vbox.add_child(btn_opt)

	# Panel de Opciones (sensibilidad, chunks 2/3/4, sombras ON/OFF)
	_opts_panel = PanelContainer.new()
	_opts_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_opts_panel.offset_left = -210
	_opts_panel.offset_right = 210
	_opts_panel.offset_top = -150
	_opts_panel.offset_bottom = 150
	_opts_panel.visible = false
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.06, 0.09, 0.16, 0.96)
	psb.border_color = Color("#2EC4B6")
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(16)
	psb.set_content_margin_all(16)
	_opts_panel.add_theme_stylebox_override("panel", psb)
	root.add_child(_opts_panel)

	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 10)
	_opts_panel.add_child(ov)

	var oh := Label.new()
	oh.text = "OPCIONES DE RENDIMIENTO Y CONTROL"
	oh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	oh.add_theme_color_override("font_color", Color("#F4B942"))
	ov.add_child(oh)

	var sens_lbl := Label.new()
	sens_lbl.text = "Sensibilidad táctil"
	ov.add_child(sens_lbl)

	var sl := HSlider.new()
	sl.min_value = 0.002
	sl.max_value = 0.010
	sl.step = 0.0005
	sl.value = GameState.touch_sensitivity
	sl.value_changed.connect(func(v: float) -> void: GameState.touch_sensitivity = v)
	ov.add_child(sl)

	var vd_lbl := Label.new()
	vd_lbl.text = "Distancia de visión (chunks)"
	ov.add_child(vd_lbl)

	var vd_row := HBoxContainer.new()
	vd_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vd_row.add_theme_constant_override("separation", 8)
	ov.add_child(vd_row)
	var vd_presets: Array = [["Bajo (2)", 2], ["Medio (3)", 3], ["Alto (4)", 4]]
	for pair_raw in vd_presets:
		var pair: Array = pair_raw
		var lbl_txt: String = str(pair[0])
		var vd_val: int = int(pair[1])
		var b := Button.new()
		b.text = lbl_txt
		b.pressed.connect(func() -> void: GameState.view_distance_chunks = vd_val)
		vd_row.add_child(b)

	var sh_btn := Button.new()
	sh_btn.text = "Calidad de Sombras: ON" if GameState.shadows_enabled else "Calidad de Sombras: OFF"
	sh_btn.pressed.connect(func() -> void:
		GameState.shadows_enabled = not GameState.shadows_enabled
		sh_btn.text = "Calidad de Sombras: ON" if GameState.shadows_enabled else "Calidad de Sombras: OFF"
	)
	ov.add_child(sh_btn)

	var close_b := Button.new()
	close_b.text = "Cerrar"
	close_b.pressed.connect(func() -> void: _opts_panel.visible = false)
	ov.add_child(close_b)

func _make_btn(txt: String, accent: Color, icon_id: int) -> Button:
	var b := Button.new()
	b.text = "    " + txt
	b.custom_minimum_size = Vector2(320, 50)
	b.add_theme_font_size_override("font_size", 18)
	b.pivot_offset = Vector2(160, 25)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.10, 0.18, 0.86)
	sb.border_color = accent
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	b.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = accent * Color(1.0, 1.0, 1.0, 0.36)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
	var sb_d := sb.duplicate() as StyleBoxFlat
	sb_d.bg_color = Color(0.08, 0.10, 0.18, 0.45)
	sb_d.border_color = Color(0.4, 0.45, 0.55, 0.45)
	b.add_theme_stylebox_override("disabled", sb_d)

	var ic := TextureRect.new()
	ic.texture = TexFactory.get_item_icon(icon_id)
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = Vector2(16, 11)
	ic.size = Vector2(28, 28)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)

	b.button_down.connect(func() -> void: b.scale = Vector2(0.96, 0.96))
	b.button_up.connect(func() -> void: b.scale = Vector2.ONE)
	return b
