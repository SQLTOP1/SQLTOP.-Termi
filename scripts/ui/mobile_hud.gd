extends CanvasLayer
class_name MobileHUD

var player: PlayerController = null

var hp_bar: ProgressBar = null
var hunger_bar: ProgressBar = null
var mine_bar: ProgressBar = null
var corner_lbl: Label = null
var hotbar_box: HBoxContainer = null
var slab_btn: Button = null
var pause_panel: PanelContainer = null
var craft_panel: PanelContainer = null
var craft_list: VBoxContainer = null
var _notice_timer: float = 0.0

const RECIPES := [
	{ "out": 5,  "qty": 4, "cost": [[4, 1]], "label": "4 Madera (1 Tronco)" },
	{ "out": 21, "qty": 2, "cost": [[5, 1], [3, 1]], "label": "2 Antorchas (1 Madera + 1 Piedra)" },
	{ "out": 22, "qty": 1, "cost": [[5, 2], [8, 1]], "label": "1 Linterna Prisma (2 Madera + 1 Prisma)" },
	{ "out": 20, "qty": 1, "cost": [[3, 3], [5, 2]], "label": "1 Pico Piedra (3 Piedra + 2 Madera)" },
	{ "out": 9,  "qty": 2, "cost": [[3, 2]], "label": "2 Ladrillos (2 Piedra)" },
	{ "out": 23, "qty": 2, "cost": [[6, 2]], "label": "2 Bayas (2 Hojas)" }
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
	cross_h.color = Color(0.95, 0.91, 0.86, 0.82)
	cross_h.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross_h.offset_left = -7; cross_h.offset_right = 7; cross_h.offset_top = -1; cross_h.offset_bottom = 1
	cross_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cross_h)

	var cross_v := ColorRect.new()
	cross_v.color = Color(0.95, 0.91, 0.86, 0.82)
	cross_v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross_v.offset_left = -1; cross_v.offset_right = 1; cross_v.offset_top = -7; cross_v.offset_bottom = 7
	cross_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cross_v)

	# Barra sutil de progreso de minado debajo de la mira
	mine_bar = ProgressBar.new()
	mine_bar.show_percentage = false
	mine_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	mine_bar.offset_left = -26; mine_bar.offset_right = 26; mine_bar.offset_top = 14; mine_bar.offset_bottom = 20
	mine_bar.visible = false
	mine_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mine_bar)

	# Notificación discreta en esquina superior izquierda (nunca tapa el centro)
	corner_lbl = Label.new()
	corner_lbl.position = Vector2(14, 12)
	corner_lbl.add_theme_font_size_override("font_size", 13)
	corner_lbl.add_theme_color_override("font_color", Color("#E8F7F5"))
	corner_lbl.visible = false
	root.add_child(corner_lbl)

	# Botones discretos arriba a la derecha (Crafteo y Pausa — CERO botones creativos)
	var top_r := HBoxContainer.new()
	top_r.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top_r.offset_left = -150; top_r.offset_right = -12; top_r.offset_top = 10; top_r.offset_bottom = 42
	top_r.add_theme_constant_override("separation", 6)
	root.add_child(top_r)

	var b_craft := _mini_btn("Crafteo")
	b_craft.pressed.connect(_open_craft)
	top_r.add_child(b_craft)

	var b_pause := _mini_btn("II")
	b_pause.pressed.connect(_toggle_pause)
	top_r.add_child(b_pause)

	# Joystick compacto a la izquierda
	var joy := VirtualJoystick.new()
	joy.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	joy.offset_left = 22; joy.offset_right = 132; joy.offset_top = -132; joy.offset_bottom = -22
	joy.moved.connect(player.set_joystick)
	root.add_child(joy)

	# 4 botones táctiles compactos a la derecha
	var rgrid := GridContainer.new()
	rgrid.columns = 2
	rgrid.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	rgrid.offset_left = -132; rgrid.offset_right = -16; rgrid.offset_top = -122; rgrid.offset_bottom = -16
	rgrid.add_theme_constant_override("h_separation", 8)
	rgrid.add_theme_constant_override("v_separation", 8)
	root.add_child(rgrid)

	var b_mine := _act_btn("Minar\nAtacar")
	b_mine.button_down.connect(player.start_mine_or_attack)
	b_mine.button_up.connect(player.stop_mine)
	rgrid.add_child(b_mine)

	var b_jump := _act_btn("Saltar", Color(0.24, 0.48, 0.24, 0.45))
	b_jump.pressed.connect(player.trigger_jump)
	rgrid.add_child(b_jump)

	var b_place := _act_btn("Colocar\nUsar")
	b_place.pressed.connect(player.trigger_place_or_use)
	rgrid.add_child(b_place)

	var b_crouch := _act_btn("Agachar")
	b_crouch.pressed.connect(func() -> void:
		var on: bool = player.toggle_crouch()
		b_crouch.modulate = Color("#F4B942") if on else Color.WHITE
	)
	rgrid.add_child(b_crouch)

	# Centro inferior: Barras Vida/Hambre + chip Losa V + Hotbar compacta
	var bot := VBoxContainer.new()
	bot.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bot.offset_left = -165; bot.offset_right = 165; bot.offset_top = -78; bot.offset_bottom = -10
	bot.alignment = BoxContainer.ALIGNMENT_END
	bot.add_theme_constant_override("separation", 4)
	root.add_child(bot)

	var vrow := HBoxContainer.new()
	vrow.alignment = BoxContainer.ALIGNMENT_CENTER
	vrow.add_theme_constant_override("separation", 8)
	bot.add_child(vrow)

	hp_bar = _vital_bar(Color("#D64545"))
	vrow.add_child(hp_bar)

	slab_btn = _mini_btn("LOSA V: OFF")
	slab_btn.custom_minimum_size = Vector2(78, 20)
	slab_btn.pressed.connect(func() -> void:
		var on: bool = player.toggle_slab_mode()
		slab_btn.text = "LOSA V: ON" if on else "LOSA V: OFF"
		slab_btn.modulate = Color("#F4B942") if on else Color.WHITE
	)
	vrow.add_child(slab_btn)

	hunger_bar = _vital_bar(Color("#E89B3C"))
	vrow.add_child(hunger_bar)

	hotbar_box = HBoxContainer.new()
	hotbar_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hotbar_box.add_theme_constant_override("separation", 5)
	bot.add_child(hotbar_box)

	_build_modals(root)

func _vital_bar(col: Color) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(104, 9)
	pb.show_percentage = false
	var sb_f := StyleBoxFlat.new()
	sb_f.bg_color = col
	sb_f.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("fill", sb_f)
	return pb

func _mini_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", 11)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.15, 0.52)
	sb.border_color = Color(0.95, 0.91, 0.86, 0.25)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", sb)
	return b

func _act_btn(txt: String, bg: Color = Color(0.06, 0.08, 0.15, 0.44)) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(54, 48)
	b.add_theme_font_size_override("font_size", 10)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.95, 0.91, 0.86, 0.28)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	b.add_theme_stylebox_override("normal", sb)
	return b

func _refresh_hotbar() -> void:
	if hotbar_box == null or player == null:
		return
	for c in hotbar_box.get_children():
		c.queue_free()
	var slot_count: int = mini(7, player.inventory.size())
	for i in range(slot_count):
		var it: Dictionary = player.inventory[i]
		var id: int = int(it.get("id", 0))
		var cnt: int = int(it.get("count", 0))
		var b := Button.new()
		b.custom_minimum_size = Vector2(40, 40)
		b.add_theme_font_size_override("font_size", 10)
		var label_txt: String = ""
		var col := Color("#707A88")
		if id == 20:
			label_txt = "Pico"; col = Color("#7B8CA6")
		elif id == 21:
			label_txt = "Luz"; col = Color("#F4B942")
		elif id == 22:
			label_txt = "Pris"; col = Color("#2EC4B6")
		elif id == 23:
			label_txt = "Com"; col = Color("#D64550")
		elif VoxelWorld.BLOCK_INFO.has(id):
			var info: Dictionary = VoxelWorld.BLOCK_INFO[id]
			label_txt = str(info["name"]).substr(0, 3)
			col = info["color"]
		b.text = ("%s\n%d" % [label_txt, cnt]) if cnt > 0 else ""
		var sb := StyleBoxFlat.new()
		sb.bg_color = col * Color(0.65, 0.65, 0.65, 0.78 if cnt > 0 else 0.35)
		sb.border_color = Color("#F4B942") if i == player.selected_slot else Color(0.95, 0.91, 0.86, 0.22)
		sb.set_border_width_all(2 if i == player.selected_slot else 1)
		sb.set_corner_radius_all(8)
		b.add_theme_stylebox_override("normal", sb)
		var idx: int = i
		b.pressed.connect(func() -> void: player.select_slot(idx))
		hotbar_box.add_child(b)

func _build_modals(root: Control) -> void:
	# Panel Pausa
	pause_panel = PanelContainer.new()
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.offset_left = -180; pause_panel.offset_right = 180
	pause_panel.offset_top = -130; pause_panel.offset_bottom = 130
	pause_panel.visible = false
	root.add_child(pause_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	pause_panel.add_child(pv)

	var pt := Label.new(); pt.text = "Pausa · TERRALUM"; pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(pt)

	var sl_lbl := Label.new(); sl_lbl.text = "Sensibilidad táctil"
	pv.add_child(sl_lbl)
	var sl := HSlider.new()
	sl.min_value = 0.002; sl.max_value = 0.010; sl.step = 0.0005
	sl.value = GameState.touch_sensitivity
	sl.value_changed.connect(func(v: float) -> void: GameState.touch_sensitivity = v)
	pv.add_child(sl)

	var vd_row := HBoxContainer.new(); vd_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_child(vd_row)
	var vd_presets: Array = [["Bajo", 2], ["Medio", 3], ["Alto", 4]]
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

	# Panel Crafteo
	craft_panel = PanelContainer.new()
	craft_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	craft_panel.offset_left = -190; craft_panel.offset_right = 190
	craft_panel.offset_top = -140; craft_panel.offset_bottom = 140
	craft_panel.visible = false
	root.add_child(craft_panel)

	var cv := VBoxContainer.new()
	craft_panel.add_child(cv)
	var ct := Label.new(); ct.text = "Crafteo Rápido"; ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(ct)
	craft_list = VBoxContainer.new()
	cv.add_child(craft_list)
	var c_close := Button.new(); c_close.text = "Cerrar"
	c_close.pressed.connect(func() -> void: craft_panel.visible = false)
	cv.add_child(c_close)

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
		var b := Button.new()
		b.text = str(rec["label"])
		b.disabled = not can
		b.pressed.connect(func() -> void:
			var costs: Array = rec["cost"]
			for p_raw in costs:
				var p: Array = p_raw
				player.consume_item(int(p[0]), int(p[1]))
			player.add_item(int(rec["out"]), int(rec["qty"]))
			GameState.play_tone(460.0, 740.0, 0.14, 0.18)
			_show_notice("Crafteado: " + str(rec["label"]))
			_open_craft()
		)
		craft_list.add_child(b)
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
		_notice_timer = 2.0
