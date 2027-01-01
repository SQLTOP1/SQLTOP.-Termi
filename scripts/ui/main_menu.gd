extends Node3D

var _world: VoxelWorld = null
var _sky: SkyController = null
var _cam_pivot: Node3D = null
var _cam: Camera3D = null
var _play_panel: PanelContainer = null
var _worlds_list_vb: VBoxContainer = null
var _new_world_creative: bool = false
var _opts_panel: PanelContainer = null
var _guide_panel: PanelContainer = null
var _fallback_bg: ColorRect = null
var _title_box: Control = null
var _title_lbl: Label = null
var _splash_lbl: Label = null
var _bg_faded: bool = false
var _diorama_spawned: bool = false
var _anim_t: float = 0.0
var _splash_idx: int = 0
var _splash_timer: float = 0.0

const SPLASH_PHRASES: Array[String] = [
	"¡Con Tomate!",
	"Tabla Periódica Real",
	"60 FPS en móvil",
	"SQLTOP Edition",
	"¡Funde Aleaciones!",
	"Aldeas y Trueque"
]

func _ready() -> void:
	# 1. Construir la UI profesional inmediatamente (0 congelamiento)
	_build_menu_ui()
	# 2. Cargar el diorama 3D cinematográfico vivo de forma diferida
	call_deferred("_setup_3d_background")

func _setup_3d_background() -> void:
	_sky = SkyController.new()
	add_child(_sky)

	_cam_pivot = Node3D.new()
	_cam_pivot.position = Vector3(8.5, 31.0, 8.5)
	add_child(_cam_pivot)

	_cam = Camera3D.new()
	_cam.position = Vector3(0.0, 5.0, 15.5)
	_cam.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
	_cam.fov = 62.0
	_cam.far = 115.0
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

	# Fogata encendida + farol de madera y mesa de crafteo (cero minerales en superficie)
	_world.place_campfire_fx(Vector3i(8, gy, 8))
	_world.set_voxel(Vector3i(10, gy, 11), VoxelWorld.pack_v(VoxelWorld.B.LOG, 0, VoxelWorld.Shape.FULL), false)
	_world.set_voxel(Vector3i(10, gy + 1, 11), VoxelWorld.pack_v(VoxelWorld.B.LANTERN_BLK, 0, VoxelWorld.Shape.FULL), false)
	_world.set_voxel(Vector3i(6, gy, 9), VoxelWorld.pack_v(VoxelWorld.B.CRAFT_TABLE, 0, VoxelWorld.Shape.FULL), false)

	# Tomate el gatito naranja + animales caminando alrededor de la fogata
	var showcase: Array = [
		["orange_cat", Vector3(9.8, float(gy), 9.4)],
		["deer", Vector3(5.0, float(gy), 11.4)],
		["sheep", Vector3(12.2, float(gy), 5.8)]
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
	_anim_t += delta
	if _cam_pivot != null:
		_cam_pivot.rotate_y(delta * 0.11)

	# Respiración sutil del título y pulso del splash amarillo estilo Minecraft
	if _title_lbl != null:
		var ts: float = 1.0 + sin(_anim_t * 1.9) * 0.018
		_title_lbl.scale = Vector2(ts, ts)
	if _splash_lbl != null:
		var ss: float = 1.0 + absf(sin(_anim_t * 4.2)) * 0.09
		_splash_lbl.scale = Vector2(ss, ss)
		_splash_timer += delta
		if _splash_timer >= 4.2:
			_splash_timer = 0.0
			_splash_idx = (_splash_idx + 1) % SPLASH_PHRASES.size()
			_splash_lbl.text = SPLASH_PHRASES[_splash_idx]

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

	# Fondo de respaldo mientras entra el primer chunk 3D
	_fallback_bg = ColorRect.new()
	_fallback_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fallback_bg.color = Color("#101B2E")
	_fallback_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fallback_bg)

	# Viñeta suave lateral izquierda para que los botones destaquen dejando libre el valle 3D a la derecha
	var left_scrim := ColorRect.new()
	left_scrim.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	left_scrim.offset_right = 440
	left_scrim.color = Color(0.03, 0.06, 0.12, 0.36)
	left_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(left_scrim)

	# Título emblemático arriba-centro con relieve 3D biselado
	_title_box = Control.new()
	_title_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title_box.offset_top = 18
	_title_box.offset_bottom = 132
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_title_box)
	var title_box: Control = _title_box

	_title_lbl = Label.new()
	_title_lbl.text = "TERRALUM"
	_title_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_title_lbl.offset_left = -260; _title_lbl.offset_right = 260
	_title_lbl.offset_top = 0; _title_lbl.offset_bottom = 80
	_title_lbl.pivot_offset = Vector2(260, 40)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 64)
	_title_lbl.add_theme_color_override("font_color", Color("#F8CA4D"))
	_title_lbl.add_theme_color_override("font_outline_color", Color("#2D1D0D"))
	_title_lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.09, 0.96))
	_title_lbl.add_theme_constant_override("outline_size", 10)
	_title_lbl.add_theme_constant_override("shadow_offset_x", 4)
	_title_lbl.add_theme_constant_override("shadow_offset_y", 7)
	title_box.add_child(_title_lbl)

	# Texto splash amarillo inclinado animado estilo Minecraft
	_splash_lbl = Label.new()
	_splash_lbl.text = SPLASH_PHRASES[0]
	_splash_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_splash_lbl.offset_left = 70; _splash_lbl.offset_right = 330
	_splash_lbl.offset_top = 66; _splash_lbl.offset_bottom = 102
	_splash_lbl.pivot_offset = Vector2(130, 16)
	_splash_lbl.rotation_degrees = -8.5
	_splash_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_splash_lbl.add_theme_font_size_override("font_size", 18)
	_splash_lbl.add_theme_color_override("font_color", Color("#FFF05A"))
	_splash_lbl.add_theme_color_override("font_outline_color", Color("#2A1B04"))
	_splash_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	_splash_lbl.add_theme_constant_override("outline_size", 4)
	_splash_lbl.add_theme_constant_override("shadow_offset_y", 3)
	title_box.add_child(_splash_lbl)

	# Columna principal a la izquierda (con margen seguro para notch en landscape)
	var menu_col := VBoxContainer.new()
	menu_col.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	menu_col.offset_left = 54
	menu_col.offset_right = 368
	menu_col.offset_top = -78
	menu_col.offset_bottom = 156
	menu_col.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_col.add_theme_constant_override("separation", 14)
	root.add_child(menu_col)

	var btn_play := _make_bevel_btn("JUGAR", Color("#2FA85A"), Color("#6CE68E"), Color("#185E32"), 64, 24, 61)
	btn_play.pressed.connect(func() -> void:
		GameState.play_sfx("pop")
		_close_all_modals()
		if _play_panel != null:
			_refresh_worlds_list()
			_play_panel.visible = true
		if _title_box != null:
			_title_box.visible = false
	)
	menu_col.add_child(btn_play)

	var btn_opt := _make_bevel_btn("OPCIONES", Color("#263A56"), Color("#5D82B4"), Color("#142133"), 50, 17, 71)
	btn_opt.pressed.connect(func() -> void:
		GameState.play_sfx("pop")
		_close_all_modals()
		if _opts_panel != null:
			_opts_panel.visible = true
		if _title_box != null:
			_title_box.visible = false
	)
	menu_col.add_child(btn_opt)

	var btn_guide := _make_bevel_btn("GUÍA / ELEMENTOS", Color("#5B3C1C"), Color("#F4B942"), Color("#33200D"), 50, 16, 91)
	btn_guide.pressed.connect(func() -> void:
		GameState.play_sfx("pop")
		_close_all_modals()
		if _guide_panel != null:
			_guide_panel.visible = true
		if _title_box != null:
			_title_box.visible = false
	)
	menu_col.add_child(btn_guide)

	# Insignia compacta SQLTOP + v2.8.1 en la esquina inferior derecha
	var badge := PanelContainer.new()
	badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	badge.offset_left = -228; badge.offset_right = -24
	badge.offset_top = -60; badge.offset_bottom = -16
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.05, 0.08, 0.15, 0.78)
	bsb.border_color = Color(0.96, 0.76, 0.29, 0.55)
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(12)
	bsb.set_content_margin_all(6)
	badge.add_theme_stylebox_override("panel", bsb)
	root.add_child(badge)

	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 8)
	badge.add_child(bh)

	var b_ic := TextureRect.new()
	b_ic.custom_minimum_size = Vector2(28, 28)
	b_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var ic_res: Resource = load("res://icon.png")
	if ic_res is Texture2D:
		b_ic.texture = ic_res as Texture2D
	bh.add_child(b_ic)

	var b_lbl := Label.new()
	b_lbl.text = "SQLTOP · v2.8.1"
	b_lbl.add_theme_font_size_override("font_size", 13)
	b_lbl.add_theme_color_override("font_color", Color("#F6EAD8"))
	bh.add_child(b_lbl)

	_build_play_modal(root)
	_build_options_modal(root)
	_build_guide_modal(root)

func _close_all_modals() -> void:
	if _play_panel != null: _play_panel.visible = false
	if _opts_panel != null: _opts_panel.visible = false
	if _guide_panel != null: _guide_panel.visible = false
	if _title_box != null: _title_box.visible = true

func _style_modal(p: PanelContainer, border_col: Color) -> void:
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.05, 0.08, 0.15, 0.96)
	psb.border_color = border_col
	psb.set_border_width_all(2)
	psb.border_width_bottom = 5
	psb.set_corner_radius_all(16)
	psb.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", psb)

func _make_small_btn(txt: String, bg: Color, min_sz: Vector2, font_sz: int = 14) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color.WHITE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(6)
	b.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = bg.lightened(0.14)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
	return b

func _build_play_modal(root: Control) -> void:
	_play_panel = PanelContainer.new()
	_play_panel.anchor_left = 0.5; _play_panel.anchor_right = 0.5
	_play_panel.anchor_top = 0.22; _play_panel.anchor_bottom = 0.96
	_play_panel.offset_left = -330; _play_panel.offset_right = 330
	_play_panel.offset_top = 0; _play_panel.offset_bottom = 0
	_play_panel.visible = false
	_style_modal(_play_panel, Color("#46E2A2"))
	root.add_child(_play_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_play_panel.add_child(v)

	var top_bar := HBoxContainer.new()
	v.add_child(top_bar)
	var h := Label.new()
	h.text = "MUNDOS DE TERRALUM"
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_theme_font_size_override("font_size", 20)
	h.add_theme_color_override("font_color", Color("#F6C34A"))
	top_bar.add_child(h)

	var close_b := _make_small_btn("✕", Color("#5B3942"), Vector2(44, 36), 15)
	close_b.pressed.connect(func() -> void:
		GameState.play_sfx("ui")
		_play_panel.visible = false
	)
	top_bar.add_child(close_b)

	# --- CREAR NUEVO MUNDO ---
	var create_box := PanelContainer.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.09, 0.14, 0.22, 0.94)
	csb.border_color = Color("#2EC4B6")
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(12)
	csb.set_content_margin_all(10)
	create_box.add_theme_stylebox_override("panel", csb)
	v.add_child(create_box)

	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 8)
	create_box.add_child(cvb)

	var inputs_row := HBoxContainer.new()
	inputs_row.add_theme_constant_override("separation", 8)
	cvb.add_child(inputs_row)

	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "Nombre del mundo..."
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.custom_minimum_size = Vector2(0, 42)
	name_edit.add_theme_font_size_override("font_size", 14)
	inputs_row.add_child(name_edit)

	var seed_edit := LineEdit.new()
	seed_edit.placeholder_text = "Semilla (vacío = aleatoria)"
	seed_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_edit.custom_minimum_size = Vector2(0, 42)
	seed_edit.add_theme_font_size_override("font_size", 14)
	inputs_row.add_child(seed_edit)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	cvb.add_child(mode_row)

	var surv_btn := _make_small_btn("Supervivencia", Color("#2EC4B6"), Vector2(0, 40), 14)
	surv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var crea_btn := _make_small_btn("Creativo (Vuelo)", Color("#2D3A4E"), Vector2(0, 40), 14)
	crea_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var sync_mode_visual: Callable = func() -> void:
		var sb_on := StyleBoxFlat.new()
		sb_on.bg_color = Color("#2EC4B6")
		sb_on.set_corner_radius_all(10)
		var sb_off := StyleBoxFlat.new()
		sb_off.bg_color = Color("#2D3A4E")
		sb_off.set_corner_radius_all(10)
		surv_btn.add_theme_stylebox_override("normal", sb_off if _new_world_creative else sb_on)
		crea_btn.add_theme_stylebox_override("normal", sb_on if _new_world_creative else sb_off)

	surv_btn.pressed.connect(func() -> void:
		GameState.play_sfx("ui")
		_new_world_creative = false
		sync_mode_visual.call()
	)
	crea_btn.pressed.connect(func() -> void:
		GameState.play_sfx("ui")
		_new_world_creative = true
		sync_mode_visual.call()
	)
	mode_row.add_child(surv_btn)
	mode_row.add_child(crea_btn)
	sync_mode_visual.call()

	var create_go_btn := _make_small_btn("CREAR Y JUGAR", Color("#E6A635"), Vector2(0, 44), 15)
	create_go_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_go_btn.pressed.connect(func() -> void:
		GameState.play_sfx("pop")
		GameState.create_new_world(name_edit.text, _new_world_creative, seed_edit.text)
		get_tree().change_scene_to_file("res://scenes/game_world.tscn")
	)
	cvb.add_child(create_go_btn)

	# --- MUNDOS GUARDADOS ---
	var saved_lbl := Label.new()
	saved_lbl.text = "MUNDOS GUARDADOS"
	saved_lbl.add_theme_font_size_override("font_size", 13)
	saved_lbl.add_theme_color_override("font_color", Color("#9FD8E6"))
	v.add_child(saved_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 145)
	v.add_child(scroll)

	_worlds_list_vb = VBoxContainer.new()
	_worlds_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_worlds_list_vb.add_theme_constant_override("separation", 8)
	scroll.add_child(_worlds_list_vb)

	_refresh_worlds_list()

func _refresh_worlds_list() -> void:
	if _worlds_list_vb == null:
		return
	for ch in _worlds_list_vb.get_children():
		ch.queue_free()
	var worlds: Array = GameState.list_worlds()
	if worlds.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Aún no tienes mundos guardados. ¡Crea el primero arriba!"
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_font_size_override("font_size", 13)
		empty_lbl.add_theme_color_override("font_color", Color("#92A4B8"))
		_worlds_list_vb.add_child(empty_lbl)
		return

	for raw_w in worlds:
		if not (raw_w is Dictionary):
			continue
		var w: Dictionary = raw_w as Dictionary
		var wid: String = String(w.get("id", ""))
		var wname: String = String(w.get("name", "Mundo"))
		var wseed: int = int(w.get("seed", 42026))
		var wcrea: bool = bool(w.get("creative", false))
		var wdate: String = String(w.get("date", ""))
		var wlvl: int = int(w.get("level", 1))

		var row_panel := PanelContainer.new()
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color(0.10, 0.14, 0.22, 0.94)
		rsb.border_color = Color(0.24, 0.36, 0.48, 0.85)
		rsb.set_border_width_all(1)
		rsb.set_corner_radius_all(10)
		rsb.set_content_margin_all(8)
		row_panel.add_theme_stylebox_override("panel", rsb)
		_worlds_list_vb.add_child(row_panel)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		row_panel.add_child(hb)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(info_vb)

		var n_lbl := Label.new()
		n_lbl.text = "%s  ·  Nv.%d" % [wname, wlvl]
		n_lbl.add_theme_font_size_override("font_size", 15)
		n_lbl.add_theme_color_override("font_color", Color("#F6EAD8"))
		info_vb.add_child(n_lbl)

		var meta_lbl := Label.new()
		var mtxt: String = "Creativo" if wcrea else "Supervivencia"
		meta_lbl.text = "%s · Semilla: %d · %s" % [mtxt, wseed, wdate]
		meta_lbl.add_theme_font_size_override("font_size", 11)
		meta_lbl.add_theme_color_override("font_color", Color("#9EB4C8"))
		info_vb.add_child(meta_lbl)

		var play_w_btn := _make_small_btn("Jugar", Color("#2EC4B6"), Vector2(82, 38), 13)
		play_w_btn.pressed.connect(func() -> void:
			GameState.play_sfx("pop")
			if GameState.select_world(wid):
				get_tree().change_scene_to_file("res://scenes/game_world.tscn")
		)
		hb.add_child(play_w_btn)

		var del_w_btn := _make_small_btn("Borrar", Color("#8E343E"), Vector2(72, 38), 12)
		del_w_btn.pressed.connect(func() -> void:
			GameState.play_sfx("ui")
			GameState.delete_world(wid)
			_refresh_worlds_list()
		)
		hb.add_child(del_w_btn)

func _build_options_modal(root: Control) -> void:
	_opts_panel = PanelContainer.new()
	_opts_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_opts_panel.offset_left = -215; _opts_panel.offset_right = 215
	_opts_panel.offset_top = -205; _opts_panel.offset_bottom = 205
	_opts_panel.visible = false
	_style_modal(_opts_panel, Color("#2EC4B6"))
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
	sl.min_value = 0.002; sl.max_value = 0.010; sl.step = 0.0005
	sl.value = GameState.touch_sensitivity
	sl.value_changed.connect(func(v: float) -> void: GameState.touch_sensitivity = v)
	ov.add_child(sl)

	var mus_lbl := Label.new()
	mus_lbl.text = "Volumen Música"
	ov.add_child(mus_lbl)
	var sl_mus := HSlider.new()
	sl_mus.min_value = 0.0; sl_mus.max_value = 1.0; sl_mus.step = 0.05
	sl_mus.value = GameState.music_volume
	sl_mus.value_changed.connect(func(v: float) -> void: GameState.music_volume = v)
	ov.add_child(sl_mus)

	var sfx_lbl := Label.new()
	sfx_lbl.text = "Volumen Efectos"
	ov.add_child(sfx_lbl)
	var sl_sfx := HSlider.new()
	sl_sfx.min_value = 0.0; sl_sfx.max_value = 1.0; sl_sfx.step = 0.05
	sl_sfx.value = GameState.sfx_volume
	sl_sfx.value_changed.connect(func(v: float) -> void: GameState.sfx_volume = v)
	ov.add_child(sl_sfx)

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

func _build_guide_modal(root: Control) -> void:
	_guide_panel = PanelContainer.new()
	_guide_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_guide_panel.offset_left = -270; _guide_panel.offset_right = 270
	_guide_panel.offset_top = -170; _guide_panel.offset_bottom = 170
	_guide_panel.visible = false
	_style_modal(_guide_panel, Color("#F4B942"))
	root.add_child(_guide_panel)

	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 8)
	_guide_panel.add_child(gv)

	var gt := Label.new()
	gt.text = "GUÍA RÁPIDA · TABLA PERIÓDICA Y CONTROLES"
	gt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gt.add_theme_font_size_override("font_size", 16)
	gt.add_theme_color_override("font_color", Color("#F4B942"))
	gv.add_child(gt)

	var lines: Array[String] = [
		"• Aleaciones en el Horno (usa Carbón C o Madera):",
		"  Cu + Sn = Bronce  |  Fe + C = Acero  |  Ti + Al = Titanio",
		"  Si + C = Cristal Reforzado  |  S + C = Pólvora",
		"• Progresión de armas/herramientas: Madera → Piedra → Cobre → Bronce → Hierro → Acero → Titanio.",
		"• Bloques funcionales (pulsa Usar): Horno, Mesa de Crafteo, Fogata (cocina carne), Cofre (almacén), Cama (duerme y guarda respawn).",
		"• Tu gato Tomate te sigue, recoge ítems cercanos y maúlla si hay enemigos.",
		"• Explora más allá de 125 bloques para descubrir aldeas raras y hacer trueque."
	]
	for line_txt: String in lines:
		var l := Label.new()
		l.text = line_txt
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_color", Color("#E4EEF6"))
		gv.add_child(l)

	var g_close := Button.new()
	g_close.text = "Cerrar"
	g_close.custom_minimum_size = Vector2(140, 34)
	g_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g_close.pressed.connect(func() -> void: _guide_panel.visible = false)
	gv.add_child(g_close)

func _make_bevel_btn(txt: String, bg_col: Color, top_hi: Color, bot_shade: Color, h_px: int, font_sz: int, icon_id: int) -> Button:
	var b := Button.new()
	b.text = "    " + txt
	b.custom_minimum_size = Vector2(310, h_px)
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color("#FFFDF8"))
	b.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	b.add_theme_constant_override("shadow_offset_y", 2)
	b.pivot_offset = Vector2(155, float(h_px) * 0.5)

	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = top_hi
	sb.border_width_top = 3
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 6
	sb.set_corner_radius_all(12)
	b.add_theme_stylebox_override("normal", sb)

	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = bg_col.lightened(0.12)
	b.add_theme_stylebox_override("hover", sb_h)

	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = bot_shade
	sb_p.border_width_top = 4
	sb_p.border_width_bottom = 2
	b.add_theme_stylebox_override("pressed", sb_p)

	var ic := TextureRect.new()
	ic.texture = TexFactory.get_item_icon(icon_id)
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = Vector2(18, (h_px - 28) / 2)
	ic.size = Vector2(28, 28)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)

	b.button_down.connect(func() -> void: b.scale = Vector2(0.97, 0.95))
	b.button_up.connect(func() -> void: b.scale = Vector2.ONE)
	return b
