extends CanvasLayer
class_name MobileHUD

var player: PlayerController = null

var hp_bar: ProgressBar = null
var hunger_bar: ProgressBar = null
var mine_bar: ProgressBar = null
var corner_lbl: Label = null
var item_name_lbl: Label = null
var hotbar_box: HBoxContainer = null
var slab_btn: Button = null
var pause_panel: PanelContainer = null
var craft_panel: PanelContainer = null
var craft_list: VBoxContainer = null
var creative_panel: PanelContainer = null
var _notice_timer: float = 0.0

const RECIPES := [
	{ "out": 5,  "qty": 4, "cost": [[4, 1]], "label": "4 Tablones", "req": "1 Tronco" },
	{ "out": 24, "qty": 4, "cost": [[5, 2]], "label": "4 Palos", "req": "2 Tablones" },
	{ "out": 21, "qty": 2, "cost": [[24, 1], [3, 1]], "label": "2 Antorchas", "req": "1 Palo + 1 Piedra" },
	{ "out": 20, "qty": 1, "cost": [[3, 3], [24, 2]], "label": "Pico de Piedra", "req": "3 Piedra + 2 Palos" },
	{ "out": 25, "qty": 1, "cost": [[3, 2], [24, 1]], "label": "Espada de Piedra", "req": "2 Piedra + 1 Palo" },
	{ "out": 29, "qty": 1, "cost": [[4, 3], [3, 2]], "label": "Fogata Funcional", "req": "3 Troncos + 2 Piedra" },
	{ "out": 22, "qty": 1, "cost": [[5, 2], [8, 1]], "label": "Linterna Prisma", "req": "2 Tablones + 1 Prisma" },
	{ "out": 9,  "qty": 2, "cost": [[3, 2]], "label": "2 Ladrillos", "req": "2 Piedra" }
]

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS

func setup(p: PlayerController) -> void:
	player = p
	_build_hud()
	player.vitals_changed.connect(_on_vitals)
	player.inventory_changed.connect(_refresh_hotbar)
	player.notify_corner.connect(_show_notice)
	player.mining_progress.connect(_on_mine_prog)
	_on_vitals(player.hp, player.hunger)
	_refresh_hotbar()

func _process(delta: float) -> void:
	if _notice_timer > 0.0:
		_notice_timer -= delta
		if _notice_timer <= 0.0 and corner_lbl != null:
			corner_lbl.visible = false

func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Mira central minimalista
	var cross_h := ColorRect.new()
	cross_h.color = Color(0.95, 0.91, 0.86, 0.85)
	cross_h.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross_h.offset_left = -7; cross_h.offset_right = 7; cross_h.offset_top = -1; cross_h.offset_bottom = 1
	cross_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cross_h)

	var cross_v := ColorRect.new()
	cross_v.color = Color(0.95, 0.91, 0.86, 0.85)
	cross_v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross_v.offset_left = -1; cross_v.offset_right = 1; cross_v.offset_top = -7; cross_v.offset_bottom = 7
	cross_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cross_v)

	# Barra sutil de progreso de minado debajo de la mira
	mine_bar = ProgressBar.new()
	mine_bar.show_percentage = false
	mine_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	mine_bar.offset_left = -28; mine_bar.offset_right = 28; mine_bar.offset_top = 15; mine_bar.offset_bottom = 22
	mine_bar.visible = false
	mine_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mine_bar)

	# Notificación discreta arriba a la izquierda
	corner_lbl = Label.new()
	corner_lbl.position = Vector2(16, 14)
	corner_lbl.add_theme_font_size_override("font_size", 14)
	corner_lbl.add_theme_color_override("font_color", Color("#FFF3D6"))
	corner_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.06, 0.1, 0.9))
	corner_lbl.add_theme_constant_override("shadow_offset_y", 2)
	corner_lbl.visible = false
	root.add_child(corner_lbl)

	# Botones superiores derechos (Pausa + Vuelo/Bloques solo en Creativo)
	var top_r := HBoxContainer.new()
	top_r.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top_r.offset_left = -220; top_r.offset_right = -14; top_r.offset_top = 12; top_r.offset_bottom = 46
	top_r.alignment = BoxContainer.ALIGNMENT_END
	top_r.add_theme_constant_override("separation", 8)
	root.add_child(top_r)

	if GameState.creative_mode:
		var b_fly := _pill_btn("Volar")
		b_fly.pressed.connect(func() -> void:
			var on: bool = player.toggle_fly()
			b_fly.modulate = Color("#2EC4B6") if on else Color.WHITE
		)
		top_r.add_child(b_fly)

		var b_blocks := _pill_btn("Bloques")
		b_blocks.pressed.connect(func() -> void:
			if creative_panel != null:
				creative_panel.visible = not creative_panel.visible
		)
		top_r.add_child(b_blocks)

	var b_pause := _pill_btn("II")
	b_pause.pressed.connect(_toggle_pause)
	top_r.add_child(b_pause)

	# Joystick compacto a la izquierda
	var joy := VirtualJoystick.new()
	joy.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	joy.offset_left = 24; joy.offset_right = 144; joy.offset_top = -144; joy.offset_bottom = -24
	joy.moved.connect(player.set_joystick)
	root.add_child(joy)

	# Botones circulares ergonómicos a la derecha para pulgar derecho
	var b_mine := _circle_btn("Minar\nAtacar", Vector2(-176, -158), 70, Color(0.75, 0.28, 0.26, 0.48), Color("#F28866"))
	b_mine.button_down.connect(player.start_mine_or_attack)
	b_mine.button_up.connect(player.stop_mine)
	root.add_child(b_mine)

	var b_place := _circle_btn("Colocar\nUsar", Vector2(-92, -172), 68, Color(0.16, 0.52, 0.56, 0.48), Color("#46E2D6"))
	b_place.pressed.connect(player.trigger_place_or_use)
	root.add_child(b_place)

	var b_jump := _circle_btn("Saltar", Vector2(-94, -92), 72, Color(0.24, 0.56, 0.28, 0.52), Color("#7CE070"))
	b_jump.button_down.connect(func() -> void:
		player.fly_up_held = true
		player.trigger_jump()
	)
	b_jump.button_up.connect(func() -> void: player.fly_up_held = false)
	root.add_child(b_jump)

	var b_crouch := _circle_btn("Agachar", Vector2(-174, -80), 58, Color(0.10, 0.13, 0.22, 0.50), Color(0.92, 0.90, 0.86, 0.45))
	b_crouch.button_down.connect(func() -> void: player.fly_down_held = true)
	b_crouch.button_up.connect(func() -> void: player.fly_down_held = false)
	b_crouch.pressed.connect(func() -> void:
		var on: bool = player.toggle_crouch()
		b_crouch.modulate = Color("#F4B942") if on else Color.WHITE
	)
	root.add_child(b_crouch)

	var b_craft := _circle_btn("Crafteo", Vector2(-246, -104), 58, Color(0.45, 0.30, 0.14, 0.54), Color("#F4B942"))
	b_craft.pressed.connect(_open_craft)
	root.add_child(b_craft)

	# Centro inferior: Nombre del ítem seleccionado + Barras Vida/Hambre + Losa V + Hotbar con íconos pixel-art
	var bot := VBoxContainer.new()
	bot.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bot.offset_left = -195; bot.offset_right = 195; bot.offset_top = -112; bot.offset_bottom = -10
	bot.alignment = BoxContainer.ALIGNMENT_END
	bot.add_theme_constant_override("separation", 4)
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bot)

	item_name_lbl = Label.new()
	item_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item_name_lbl.add_theme_font_size_override("font_size", 13)
	item_name_lbl.add_theme_color_override("font_color", Color("#F6EAD8"))
	item_name_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.06, 0.1, 0.9))
	item_name_lbl.add_theme_constant_override("shadow_offset_y", 2)
	bot.add_child(item_name_lbl)

	var vrow := HBoxContainer.new()
	vrow.alignment = BoxContainer.ALIGNMENT_CENTER
	vrow.add_theme_constant_override("separation", 8)
	bot.add_child(vrow)

	hp_bar = _vital_bar(Color("#D64545"))
	hp_bar.visible = not GameState.creative_mode
	vrow.add_child(hp_bar)

	slab_btn = _pill_btn("LOSA V: OFF")
	slab_btn.custom_minimum_size = Vector2(88, 22)
	slab_btn.pressed.connect(func() -> void:
		var on: bool = player.toggle_slab_mode()
		slab_btn.text = "LOSA V: ON" if on else "LOSA V: OFF"
		slab_btn.modulate = Color("#F4B942") if on else Color.WHITE
	)
	vrow.add_child(slab_btn)

	hunger_bar = _vital_bar(Color("#E89B3C"))
	hunger_bar.visible = not GameState.creative_mode
	vrow.add_child(hunger_bar)

	hotbar_box = HBoxContainer.new()
	hotbar_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hotbar_box.add_theme_constant_override("separation", 6)
	bot.add_child(hotbar_box)

	_build_modals(root)

func _vital_bar(col: Color) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(106, 10)
	pb.show_percentage = false
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color(0.06, 0.08, 0.14, 0.65)
	sb_bg.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("background", sb_bg)
	var sb_f := StyleBoxFlat.new()
	sb_f.bg_color = col
	sb_f.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("fill", sb_f)
	return pb

func _pill_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", 12)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.15, 0.58)
	sb.border_color = Color(0.95, 0.91, 0.86, 0.28)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(5)
	b.add_theme_stylebox_override("normal", sb)
	return b

func _circle_btn(txt: String, br_offset: Vector2, diam: int, bg: Color, border: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	b.offset_left = br_offset.x
	b.offset_top = br_offset.y
	b.offset_right = br_offset.x + float(diam)
	b.offset_bottom = br_offset.y + float(diam)
	b.add_theme_font_size_override("font_size", 11)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(diam / 2)
	b.add_theme_stylebox_override("normal", sb)
	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = border * Color(1.0, 1.0, 1.0, 0.58)
	b.add_theme_stylebox_override("hover", sb_p)
	b.add_theme_stylebox_override("pressed", sb_p)
	return b

func _refresh_hotbar() -> void:
	if hotbar_box == null or player == null:
		return
	for c in hotbar_box.get_children():
		c.queue_free()

	var sel_id: int = int(player.inventory[player.selected_slot].get("id", 0))
	var sel_cnt: int = int(player.inventory[player.selected_slot].get("count", 0))
	if item_name_lbl != null:
		item_name_lbl.text = TexFactory.get_item_name(sel_id) if (sel_cnt > 0 or GameState.creative_mode) else ""

	var slot_count: int = mini(7, player.inventory.size())
	for i in range(slot_count):
		var it: Dictionary = player.inventory[i]
		var id: int = int(it.get("id", 0))
		var cnt: int = int(it.get("count", 0))
		var b := Button.new()
		b.custom_minimum_size = Vector2(48, 48)
		var is_sel: bool = (i == player.selected_slot)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.11, 0.19, 0.78 if is_sel else 0.56)
		sb.border_color = Color("#F4B942") if is_sel else Color(0.92, 0.90, 0.86, 0.25)
		sb.set_border_width_all(3 if is_sel else 1)
		sb.set_corner_radius_all(10)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)

		if cnt > 0 or GameState.creative_mode:
			var icon := TextureRect.new()
			icon.texture = TexFactory.get_item_icon(id)
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			icon.offset_left = 7; icon.offset_right = -7; icon.offset_top = 6; icon.offset_bottom = -8
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(icon)

			var cnt_lbl := Label.new()
			cnt_lbl.text = "∞" if GameState.creative_mode else str(cnt)
			cnt_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			cnt_lbl.offset_left = -24; cnt_lbl.offset_right = -4; cnt_lbl.offset_top = -17; cnt_lbl.offset_bottom = -2
			cnt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			cnt_lbl.add_theme_font_size_override("font_size", 11)
			cnt_lbl.add_theme_color_override("font_color", Color.WHITE)
			cnt_lbl.add_theme_color_override("font_shadow_color", Color.BLACK)
			cnt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(cnt_lbl)

		var idx: int = i
		b.pressed.connect(func() -> void: player.select_slot(idx))
		hotbar_box.add_child(b)

func _style_modal(p: PanelContainer, border_col: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.95)
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(14)
	p.add_theme_stylebox_override("panel", sb)

func _build_modals(root: Control) -> void:
	# Panel Pausa
	pause_panel = PanelContainer.new()
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.offset_left = -195; pause_panel.offset_right = 195
	pause_panel.offset_top = -165; pause_panel.offset_bottom = 165
	pause_panel.visible = false
	_style_modal(pause_panel, Color("#2EC4B6"))
	root.add_child(pause_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	pause_panel.add_child(pv)

	var pt := Label.new(); pt.text = "PAUSA · TERRALUM v2.0"; pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_color_override("font_color", Color("#F4B942"))
	pv.add_child(pt)

	var sl_lbl := Label.new(); sl_lbl.text = "Sensibilidad táctil"
	pv.add_child(sl_lbl)
	var sl := HSlider.new()
	sl.min_value = 0.002; sl.max_value = 0.010; sl.step = 0.0005
	sl.value = GameState.touch_sensitivity
	sl.value_changed.connect(func(v: float) -> void: GameState.touch_sensitivity = v)
	pv.add_child(sl)

	var vd_row := HBoxContainer.new(); vd_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vd_row.add_theme_constant_override("separation", 6)
	pv.add_child(vd_row)
	var vd_presets: Array = [["Bajo (2)", 2], ["Medio (3)", 3], ["Alto (4)", 4]]
	for pair_raw in vd_presets:
		var pair: Array = pair_raw
		var lbl_txt: String = str(pair[0])
		var vd_val: int = int(pair[1])
		var vb := Button.new()
		vb.text = lbl_txt
		vb.pressed.connect(func() -> void:
			GameState.view_distance_chunks = vd_val
			_show_notice("Visión: " + lbl_txt)
		)
		vd_row.add_child(vb)

	var sh_btn := Button.new()
	sh_btn.text = "Sombras: ON" if GameState.shadows_enabled else "Sombras: OFF"
	sh_btn.pressed.connect(func() -> void:
		GameState.shadows_enabled = not GameState.shadows_enabled
		sh_btn.text = "Sombras: ON" if GameState.shadows_enabled else "Sombras: OFF"
	)
	pv.add_child(sh_btn)

	var b_save := Button.new(); b_save.text = "Guardar Mundo"
	b_save.pressed.connect(func() -> void: player.save_progress(false))
	pv.add_child(b_save)

	var b_res := Button.new(); b_res.text = "Continuar"
	b_res.pressed.connect(_toggle_pause)
	pv.add_child(b_res)

	var b_menu := Button.new(); b_menu.text = "Menú Principal"
	b_menu.pressed.connect(func() -> void:
		player.save_progress(true)
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	pv.add_child(b_menu)

	# Panel Crafteo Visual con íconos pixel-art
	craft_panel = PanelContainer.new()
	craft_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	craft_panel.offset_left = -225; craft_panel.offset_right = 225
	craft_panel.offset_top = -175; craft_panel.offset_bottom = 175
	craft_panel.visible = false
	_style_modal(craft_panel, Color("#F4B942"))
	root.add_child(craft_panel)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	craft_panel.add_child(cv)
	var ct := Label.new(); ct.text = "MESA DE CRAFTEO"; ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ct.add_theme_color_override("font_color", Color("#F4B942"))
	cv.add_child(ct)

	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(400, 245)
	cv.add_child(sc)
	craft_list = VBoxContainer.new()
	craft_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_list.add_theme_constant_override("separation", 6)
	sc.add_child(craft_list)

	var c_close := Button.new(); c_close.text = "Cerrar"
	c_close.pressed.connect(func() -> void: craft_panel.visible = false)
	cv.add_child(c_close)

	# Selector de Bloques en Modo Creativo
	if GameState.creative_mode:
		creative_panel = PanelContainer.new()
		creative_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		creative_panel.offset_left = -210; creative_panel.offset_right = 210
		creative_panel.offset_top = -140; creative_panel.offset_bottom = 140
		creative_panel.visible = false
		_style_modal(creative_panel, Color("#2EC4B6"))
		root.add_child(creative_panel)

		var crv := VBoxContainer.new()
		crv.add_theme_constant_override("separation", 8)
		creative_panel.add_child(crv)
		var crt := Label.new(); crt.text = "INVENTARIO CREATIVO (Asigna al slot actual)"; crt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		crv.add_child(crt)

		var grid := GridContainer.new()
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		crv.add_child(grid)

		var all_ids: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 20, 25, 21, 22, 29]
		for bid: int in all_ids:
			var ib := Button.new()
			ib.custom_minimum_size = Vector2(68, 52)
			var ic := TextureRect.new()
			ic.texture = TexFactory.get_item_icon(bid)
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			ic.offset_left = 14; ic.offset_right = -14; ic.offset_top = 6; ic.offset_bottom = -6
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ib.add_child(ic)
			var target_id: int = bid
			ib.pressed.connect(func() -> void:
				player.set_creative_slot_item(target_id)
				creative_panel.visible = false
			)
			grid.add_child(ib)

		var cr_close := Button.new(); cr_close.text = "Cerrar"
		cr_close.pressed.connect(func() -> void: creative_panel.visible = false)
		crv.add_child(cr_close)

func _open_craft() -> void:
	if craft_list == null or player == null:
		return
	for c in craft_list.get_children():
		c.queue_free()
	for r_raw in RECIPES:
		var rec: Dictionary = r_raw
		var can: bool = true
		var cost_list: Array = rec["cost"]
		for pair_raw in cost_list:
			var pair: Array = pair_raw
			if player.count_item(int(pair[0])) < int(pair[1]):
				can = false

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		craft_list.add_child(row)

		var ic := TextureRect.new()
		ic.texture = TexFactory.get_item_icon(int(rec["out"]))
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(34, 34)
		row.add_child(ic)

		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text = "%s   [%s]" % [str(rec["label"]), str(rec["req"])]
		b.disabled = not can
		b.pressed.connect(func() -> void:
			var costs: Array = rec["cost"]
			for p_raw in costs:
				var p: Array = p_raw
				player.consume_item(int(p[0]), int(p[1]))
			player.add_item(int(rec["out"]), int(rec["qty"]))
			GameState.play_sfx("craft")
			_show_notice("Crafteado: " + str(rec["label"]))
			_open_craft()
		)
		row.add_child(b)
	craft_panel.visible = true

func _toggle_pause() -> void:
	if pause_panel == null:
		return
	pause_panel.visible = not pause_panel.visible
	get_tree().paused = pause_panel.visible

func _on_vitals(h: float, hg: float) -> void:
	if hp_bar != null:
		hp_bar.value = h
	if hunger_bar != null:
		hunger_bar.value = hg

func _on_mine_prog(pct: float) -> void:
	if mine_bar != null:
		mine_bar.visible = pct > 0.01
		mine_bar.value = pct * 100.0

func _show_notice(msg: String) -> void:
	if corner_lbl != null:
		corner_lbl.text = msg
		corner_lbl.visible = true
		_notice_timer = 2.4
