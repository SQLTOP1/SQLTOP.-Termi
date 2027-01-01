extends CanvasLayer
class_name MobileHUD

var player: PlayerController = null

var hp_bar: ProgressBar = null
var hunger_bar: ProgressBar = null
var mine_bar: ProgressBar = null
var corner_lbl: Label = null
var mission_lbl: Label = null
var item_name_lbl: Label = null
var hotbar_box: HBoxContainer = null
var slab_btn: Button = null
var minimap: Minimap = null

var pause_panel: PanelContainer = null
var craft_panel: PanelContainer = null
var craft_list: VBoxContainer = null
var craft_cat: String = "tools"

var furnace_panel: PanelContainer = null
var furnace_list: VBoxContainer = null
var furnace_prog_bar: ProgressBar = null
var furnace_status_lbl: Label = null
var _smelt_active: Dictionary = {}
var _smelt_t: float = 0.0
var _smelt_dur: float = 1.6

var chest_panel: PanelContainer = null
var chest_list: VBoxContainer = null
var _active_chest_cell := Vector3i.ZERO

var trade_panel: PanelContainer = null
var trade_list: VBoxContainer = null
var creative_panel: PanelContainer = null
var _notice_timer: float = 0.0

# Recetas categorizadas (Herramientas/Armas, Metalurgia/Bloques, Muebles, Supervivencia)
const RECIPES := [
	# Herramientas y Armas (Madera -> Piedra -> Cobre -> Bronce -> Hierro -> Acero -> Titanio)
	{ "cat": "tools", "out": 60, "qty": 1, "cost": [[5, 2], [24, 1]], "label": "Espada Madera" },
	{ "cat": "tools", "out": 70, "qty": 1, "cost": [[5, 3], [24, 2]], "label": "Pico Madera" },
	{ "cat": "tools", "out": 80, "qty": 1, "cost": [[5, 3], [24, 2]], "label": "Hacha Madera" },
	{ "cat": "tools", "out": 61, "qty": 1, "cost": [[3, 2], [24, 1]], "label": "Espada Piedra" },
	{ "cat": "tools", "out": 71, "qty": 1, "cost": [[3, 3], [24, 2]], "label": "Pico Piedra" },
	{ "cat": "tools", "out": 81, "qty": 1, "cost": [[3, 3], [24, 2]], "label": "Hacha Piedra" },
	{ "cat": "tools", "out": 62, "qty": 1, "cost": [[42, 2], [24, 1]], "label": "Espada Cobre" },
	{ "cat": "tools", "out": 72, "qty": 1, "cost": [[42, 3], [24, 2]], "label": "Pico Cobre" },
	{ "cat": "tools", "out": 82, "qty": 1, "cost": [[42, 3], [24, 2]], "label": "Hacha Cobre" },
	{ "cat": "tools", "out": 63, "qty": 1, "cost": [[50, 2], [24, 1]], "label": "Espada Bronce" },
	{ "cat": "tools", "out": 73, "qty": 1, "cost": [[50, 3], [24, 2]], "label": "Pico Bronce" },
	{ "cat": "tools", "out": 83, "qty": 1, "cost": [[50, 3], [24, 2]], "label": "Hacha Bronce" },
	{ "cat": "tools", "out": 64, "qty": 1, "cost": [[41, 2], [24, 1]], "label": "Espada Hierro" },
	{ "cat": "tools", "out": 74, "qty": 1, "cost": [[41, 3], [24, 2]], "label": "Pico Hierro" },
	{ "cat": "tools", "out": 84, "qty": 1, "cost": [[41, 3], [24, 2]], "label": "Hacha Hierro" },
	{ "cat": "tools", "out": 65, "qty": 1, "cost": [[51, 2], [24, 1]], "label": "Espada Acero" },
	{ "cat": "tools", "out": 75, "qty": 1, "cost": [[51, 3], [24, 2]], "label": "Pico Acero" },
	{ "cat": "tools", "out": 85, "qty": 1, "cost": [[51, 3], [24, 2]], "label": "Hacha Acero" },
	{ "cat": "tools", "out": 66, "qty": 1, "cost": [[52, 2], [24, 1]], "label": "Espada Titanio" },
	{ "cat": "tools", "out": 76, "qty": 1, "cost": [[52, 3], [24, 2]], "label": "Pico Titanio" },
	{ "cat": "tools", "out": 86, "qty": 1, "cost": [[52, 3], [24, 2]], "label": "Hacha Titanio" },
	{ "cat": "tools", "out": 88, "qty": 1, "cost": [[5, 4], [41, 1]], "label": "Escudo Reforzado" },

	# Metalurgia y Bloques
	{ "cat": "blocks", "out": 5,  "qty": 4, "cost": [[4, 1]], "label": "4 Tablones" },
	{ "cat": "blocks", "out": 24, "qty": 4, "cost": [[5, 2]], "label": "4 Palos" },
	{ "cat": "blocks", "out": 9,  "qty": 2, "cost": [[3, 2]], "label": "2 Ladrillos" },
	{ "cat": "blocks", "out": 91, "qty": 1, "cost": [[3, 6]], "label": "Horno Metalúrgico" },
	{ "cat": "blocks", "out": 90, "qty": 1, "cost": [[5, 4]], "label": "Mesa de Crafteo" },

	# Muebles Funcionales
	{ "cat": "furniture", "out": 92, "qty": 1, "cost": [[5, 6]], "label": "Cofre Almacén" },
	{ "cat": "furniture", "out": 93, "qty": 1, "cost": [[5, 3], [27, 2]], "label": "Cama Funcional" },
	{ "cat": "furniture", "out": 94, "qty": 1, "cost": [[41, 1], [55, 1]], "label": "Farol Luminoso" },
	{ "cat": "furniture", "out": 95, "qty": 1, "cost": [[5, 3], [24, 2]], "label": "Silla de Madera" },
	{ "cat": "furniture", "out": 96, "qty": 1, "cost": [[5, 4], [24, 2]], "label": "Mesa de Madera" },

	# Supervivencia
	{ "cat": "survival", "out": 55, "qty": 3, "cost": [[24, 1], [30, 1]], "label": "3 Antorchas (Carbón)" },
	{ "cat": "survival", "out": 55, "qty": 2, "cost": [[24, 1], [3, 1]], "label": "2 Antorchas (Piedra)" },
	{ "cat": "survival", "out": 29, "qty": 1, "cost": [[4, 3], [3, 2]], "label": "Fogata Funcional" },
	{ "cat": "survival", "out": 56, "qty": 1, "cost": [[5, 2], [8, 1]], "label": "Linterna Prisma" }
]

# Trueques de Aldeanos
const TRADES := [
	{ "give_id": 5,  "give_qty": 8, "get_id": 26, "get_qty": 3, "label": "3 Carne Asada" },
	{ "give_id": 30, "give_qty": 4, "get_id": 94, "get_qty": 2, "label": "2 Faroles Luminosos" },
	{ "give_id": 41, "give_qty": 2, "get_id": 50, "get_qty": 3, "label": "3 Lingotes Bronce" },
	{ "give_id": 8,  "give_qty": 2, "get_id": 51, "get_qty": 3, "label": "3 Lingotes Acero" },
	{ "give_id": 8,  "give_qty": 3, "get_id": 65, "get_qty": 1, "label": "Espada de Acero" },
	{ "give_id": 44, "give_qty": 2, "get_id": 56, "get_qty": 1, "label": "Linterna Prisma" }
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
	player.mission_updated.connect(_on_mission)
	player.open_furnace.connect(_open_furnace)
	player.open_craft.connect(_open_craft)
	player.open_chest.connect(_open_chest)
	player.open_trade.connect(_open_trade)
	_on_vitals(player.hp, player.hunger)
	_on_mission(player.get_mission_text())
	_refresh_hotbar()

func _process(delta: float) -> void:
	if _notice_timer > 0.0:
		_notice_timer -= delta
		if _notice_timer <= 0.0 and corner_lbl != null:
			corner_lbl.visible = false

	# Animación de fundición en Horno
	if not _smelt_active.is_empty():
		_smelt_t += delta
		var pct: float = clampf(_smelt_t / _smelt_dur, 0.0, 1.0)
		if furnace_prog_bar != null:
			furnace_prog_bar.value = pct * 100.0
		if _smelt_t >= _smelt_dur:
			var out_id: int = int(_smelt_active["out"])
			var out_qty: int = int(_smelt_active["qty"])
			var out_lbl: String = str(_smelt_active["label"])
			_smelt_active = {}
			_smelt_t = 0.0
			if furnace_prog_bar != null:
				furnace_prog_bar.value = 0.0
			if player != null:
				player.add_item(out_id, out_qty)
				GameState.play_sfx("cook")
				_show_notice("Fundido: " + out_lbl)
				if out_id == 41 or out_id == 26:
					player.advance_mission(3)
			if furnace_status_lbl != null:
				furnace_status_lbl.text = "Listo: " + out_lbl
			if furnace_panel != null and furnace_panel.visible:
				_populate_furnace()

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
	mine_bar.offset_left = -34; mine_bar.offset_right = 34; mine_bar.offset_top = 14; mine_bar.offset_bottom = 22
	var mb_bg := StyleBoxFlat.new()
	mb_bg.bg_color = Color(0.05, 0.07, 0.12, 0.78)
	mb_bg.set_corner_radius_all(4)
	mine_bar.add_theme_stylebox_override("background", mb_bg)
	var mb_fill := StyleBoxFlat.new()
	mb_fill.bg_color = Color("#F4B942")
	mb_fill.set_corner_radius_all(4)
	mine_bar.add_theme_stylebox_override("fill", mb_fill)
	mine_bar.visible = false
	mine_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mine_bar)

	# Esquina superior izquierda: Minimapa en tiempo real + Coordenadas
	minimap = Minimap.new()
	minimap.player = player
	minimap.position = Vector2(14, 12)
	root.add_child(minimap)

	# Misión discreta Día 1 + Notificación junto al minimapa
	mission_lbl = Label.new()
	mission_lbl.position = Vector2(134, 14)
	mission_lbl.add_theme_font_size_override("font_size", 12)
	mission_lbl.add_theme_color_override("font_color", Color("#DDF6F2"))
	mission_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.06, 0.1, 0.92))
	mission_lbl.add_theme_constant_override("shadow_offset_y", 2)
	mission_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mission_lbl)

	corner_lbl = Label.new()
	corner_lbl.position = Vector2(134, 34)
	corner_lbl.add_theme_font_size_override("font_size", 14)
	corner_lbl.add_theme_color_override("font_color", Color("#FFE07A"))
	corner_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.06, 0.1, 0.95))
	corner_lbl.add_theme_constant_override("shadow_offset_y", 2)
	corner_lbl.visible = false
	corner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(corner_lbl)

	# Esquina superior derecha: Botón PAUSA / AJUSTES grande y visible (58x58 px) + Creativo
	var top_r := HBoxContainer.new()
	top_r.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top_r.offset_left = -260; top_r.offset_right = -14; top_r.offset_top = 12; top_r.offset_bottom = 72
	top_r.alignment = BoxContainer.ALIGNMENT_END
	top_r.add_theme_constant_override("separation", 8)
	root.add_child(top_r)

	if GameState.creative_mode:
		var b_fly := _pill_btn("Volar")
		b_fly.custom_minimum_size = Vector2(68, 44)
		b_fly.pressed.connect(func() -> void:
			var on: bool = player.toggle_fly()
			b_fly.modulate = Color("#2EC4B6") if on else Color.WHITE
		)
		top_r.add_child(b_fly)

		var b_blocks := _pill_btn("Bloques")
		b_blocks.custom_minimum_size = Vector2(74, 44)
		b_blocks.pressed.connect(func() -> void:
			if creative_panel != null:
				creative_panel.visible = not creative_panel.visible
		)
		top_r.add_child(b_blocks)

	var b_pause := Button.new()
	b_pause.text = "⚙ ⏸"
	b_pause.custom_minimum_size = Vector2(58, 58)
	b_pause.add_theme_font_size_override("font_size", 18)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.08, 0.12, 0.22, 0.82)
	psb.border_color = Color("#F4B942")
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(14)
	b_pause.add_theme_stylebox_override("normal", psb)
	var psb_p := psb.duplicate() as StyleBoxFlat
	psb_p.bg_color = Color(0.18, 0.24, 0.36, 0.92)
	b_pause.add_theme_stylebox_override("hover", psb_p)
	b_pause.add_theme_stylebox_override("pressed", psb_p)
	b_pause.pressed.connect(_toggle_pause)
	top_r.add_child(b_pause)

	# Joystick grande (~1.4x: 154x154 px) a la izquierda
	var joy := VirtualJoystick.new()
	joy.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	joy.offset_left = 20; joy.offset_right = 174; joy.offset_top = -174; joy.offset_bottom = -20
	joy.moved.connect(player.set_joystick)
	root.add_child(joy)

	# Botones circulares grandes (68-76 px) bien separados para pulgar derecho
	var b_mine := _circle_btn("⛏\nMinar", Vector2(-188, -184), 74, Color(0.75, 0.26, 0.24, 0.56), Color("#F28866"))
	b_mine.button_down.connect(player.start_mine_or_attack)
	b_mine.button_up.connect(player.stop_mine)
	root.add_child(b_mine)

	var b_place := _circle_btn("▣\nUsar", Vector2(-96, -196), 74, Color(0.14, 0.52, 0.56, 0.56), Color("#46E2D6"))
	b_place.pressed.connect(player.trigger_place_or_use)
	root.add_child(b_place)

	var b_jump := _circle_btn("▲\nSaltar", Vector2(-96, -102), 76, Color(0.22, 0.58, 0.28, 0.58), Color("#7CE070"))
	b_jump.button_down.connect(func() -> void:
		player.fly_up_held = true
		player.trigger_jump()
	)
	b_jump.button_up.connect(func() -> void: player.fly_up_held = false)
	root.add_child(b_jump)

	var b_crouch := _circle_btn("▼\nAgach", Vector2(-186, -94), 68, Color(0.12, 0.16, 0.26, 0.58), Color(0.92, 0.90, 0.86, 0.52))
	b_crouch.button_down.connect(func() -> void: player.fly_down_held = true)
	b_crouch.button_up.connect(func() -> void: player.fly_down_held = false)
	b_crouch.pressed.connect(func() -> void:
		var on: bool = player.toggle_crouch()
		b_crouch.modulate = Color("#F4B942") if on else Color.WHITE
	)
	root.add_child(b_crouch)

	var b_craft := _circle_btn("⚒\nCraft", Vector2(-272, -112), 68, Color(0.46, 0.30, 0.14, 0.62), Color("#F4B942"))
	b_craft.pressed.connect(_open_craft)
	root.add_child(b_craft)

	# Centro inferior: Nombre del ítem + Vida/Hambre + Losa V + Hotbar
	var bot := VBoxContainer.new()
	bot.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bot.offset_left = -195; bot.offset_right = 195; bot.offset_top = -114; bot.offset_bottom = -8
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
	hotbar_box.add_theme_constant_override("separation", 5)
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
	sb.bg_color = Color(0.06, 0.08, 0.15, 0.65)
	sb.border_color = Color(0.95, 0.91, 0.86, 0.32)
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
	b.add_theme_font_size_override("font_size", 12)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(diam / 2)
	b.add_theme_stylebox_override("normal", sb)
	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = border * Color(1.0, 1.0, 1.0, 0.62)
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
		sb.bg_color = Color(0.08, 0.11, 0.19, 0.80 if is_sel else 0.58)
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
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.96)
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", sb)

func _build_modals(root: Control) -> void:
	# 1. Panel Pausa / Ajustes
	pause_panel = PanelContainer.new()
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.offset_left = -200; pause_panel.offset_right = 200
	pause_panel.offset_top = -172; pause_panel.offset_bottom = 172
	pause_panel.visible = false
	_style_modal(pause_panel, Color("#2EC4B6"))
	root.add_child(pause_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	pause_panel.add_child(pv)

	var pt := Label.new(); pt.text = "PAUSA · TERRALUM v2.3"; pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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

	# 2. Panel Crafteo Categorizado + Mochila
	craft_panel = PanelContainer.new()
	craft_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	craft_panel.offset_left = -265; craft_panel.offset_right = 265
	craft_panel.offset_top = -185; craft_panel.offset_bottom = 185
	craft_panel.visible = false
	_style_modal(craft_panel, Color("#F4B942"))
	root.add_child(craft_panel)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	craft_panel.add_child(cv)
	var ct := Label.new(); ct.text = "MESA DE CRAFTEO E INVENTARIO"; ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ct.add_theme_color_override("font_color", Color("#F4B942"))
	cv.add_child(ct)

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 4)
	cv.add_child(tabs)
	var cats: Array = [
		["tools", "Armas/Herr."],
		["blocks", "Metal/Bloq."],
		["furniture", "Muebles"],
		["survival", "Superviv."],
		["bag", "Mochila"]
	]
	for c_raw in cats:
		var c_pair: Array = c_raw
		var ck: String = str(c_pair[0])
		var tb := Button.new()
		tb.text = str(c_pair[1])
		tb.add_theme_font_size_override("font_size", 11)
		tb.pressed.connect(func() -> void:
			craft_cat = ck
			_populate_craft()
		)
		tabs.add_child(tb)

	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(495, 245)
	cv.add_child(sc)
	craft_list = VBoxContainer.new()
	craft_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_list.add_theme_constant_override("separation", 5)
	sc.add_child(craft_list)

	var c_close := Button.new(); c_close.text = "Cerrar"
	c_close.pressed.connect(func() -> void: craft_panel.visible = false)
	cv.add_child(c_close)

	# 3. Panel Horno Metalúrgico (Fundición Pura + Aleaciones Químicas)
	furnace_panel = PanelContainer.new()
	furnace_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	furnace_panel.offset_left = -265; furnace_panel.offset_right = 265
	furnace_panel.offset_top = -185; furnace_panel.offset_bottom = 185
	furnace_panel.visible = false
	_style_modal(furnace_panel, Color("#FF7A28"))
	root.add_child(furnace_panel)

	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 6)
	furnace_panel.add_child(fv)
	var ft := Label.new(); ft.text = "HORNO METALÚRGICO · QUÍMICA Y ALEACIONES"; ft.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ft.add_theme_color_override("font_color", Color("#FF9E48"))
	fv.add_child(ft)

	furnace_status_lbl = Label.new()
	furnace_status_lbl.text = "Combustible requerido: 1 Carbón (C) o 1 Madera por fundición"
	furnace_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	furnace_status_lbl.add_theme_font_size_override("font_size", 11)
	fv.add_child(furnace_status_lbl)

	furnace_prog_bar = _vital_bar(Color("#FF8A2B"))
	furnace_prog_bar.custom_minimum_size = Vector2(460, 12)
	fv.add_child(furnace_prog_bar)

	var fsc := ScrollContainer.new()
	fsc.custom_minimum_size = Vector2(495, 225)
	fv.add_child(fsc)
	furnace_list = VBoxContainer.new()
	furnace_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	furnace_list.add_theme_constant_override("separation", 5)
	fsc.add_child(furnace_list)

	var f_close := Button.new(); f_close.text = "Cerrar"
	f_close.pressed.connect(func() -> void: furnace_panel.visible = false)
	fv.add_child(f_close)

	# 4. Panel Cofre Persistente
	chest_panel = PanelContainer.new()
	chest_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	chest_panel.offset_left = -215; chest_panel.offset_right = 215
	chest_panel.offset_top = -165; chest_panel.offset_bottom = 165
	chest_panel.visible = false
	_style_modal(chest_panel, Color("#B87B3A"))
	root.add_child(chest_panel)

	var chv := VBoxContainer.new()
	chv.add_theme_constant_override("separation", 6)
	chest_panel.add_child(chv)
	var cht := Label.new(); cht.text = "COFRE DE ALMACENAMIENTO"; cht.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cht.add_theme_color_override("font_color", Color("#F4B942"))
	chv.add_child(cht)

	var b_dep := Button.new(); b_dep.text = "Depositar ítem seleccionado (x1)"
	b_dep.pressed.connect(_deposit_into_chest)
	chv.add_child(b_dep)

	var chsc := ScrollContainer.new()
	chsc.custom_minimum_size = Vector2(390, 200)
	chv.add_child(chsc)
	chest_list = VBoxContainer.new()
	chest_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chest_list.add_theme_constant_override("separation", 5)
	chsc.add_child(chest_list)

	var ch_close := Button.new(); ch_close.text = "Cerrar"
	ch_close.pressed.connect(func() -> void: chest_panel.visible = false)
	chv.add_child(ch_close)

	# 5. Panel Comercio / Trueque con Aldeano
	trade_panel = PanelContainer.new()
	trade_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	trade_panel.offset_left = -230; trade_panel.offset_right = 230
	trade_panel.offset_top = -165; trade_panel.offset_bottom = 165
	trade_panel.visible = false
	_style_modal(trade_panel, Color("#2EC4B6"))
	root.add_child(trade_panel)

	var trv := VBoxContainer.new()
	trv.add_theme_constant_override("separation", 6)
	trade_panel.add_child(trv)
	var trt := Label.new(); trt.text = "TRUEQUE DE ALDEA · MERCADER"; trt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trt.add_theme_color_override("font_color", Color("#2EC4B6"))
	trv.add_child(trt)

	var trsc := ScrollContainer.new()
	trsc.custom_minimum_size = Vector2(420, 225)
	trv.add_child(trsc)
	trade_list = VBoxContainer.new()
	trade_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trade_list.add_theme_constant_override("separation", 5)
	trsc.add_child(trade_list)

	var tr_close := Button.new(); tr_close.text = "Cerrar"
	tr_close.pressed.connect(func() -> void: trade_panel.visible = false)
	trv.add_child(tr_close)

	# 6. Selector Creativo v2.1
	if GameState.creative_mode:
		creative_panel = PanelContainer.new()
		creative_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		creative_panel.offset_left = -245; creative_panel.offset_right = 245
		creative_panel.offset_top = -165; creative_panel.offset_bottom = 165
		creative_panel.visible = false
		_style_modal(creative_panel, Color("#2EC4B6"))
		root.add_child(creative_panel)

		var crv := VBoxContainer.new()
		crv.add_theme_constant_override("separation", 6)
		creative_panel.add_child(crv)
		var crt := Label.new(); crt.text = "INVENTARIO CREATIVO v2.3"; crt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		crv.add_child(crt)

		var crsc := ScrollContainer.new()
		crsc.custom_minimum_size = Vector2(455, 240)
		crv.add_child(crsc)
		var grid := GridContainer.new()
		grid.columns = 6
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		crsc.add_child(grid)

		var all_ids: Array[int] = [
			1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 53, 29,
			90, 91, 92, 93, 94, 95, 96, 55, 56, 88, 66, 76, 86,
			30, 41, 42, 50, 51, 52
		]
		for bid: int in all_ids:
			var ib := Button.new()
			ib.custom_minimum_size = Vector2(64, 48)
			var ic := TextureRect.new()
			ic.texture = TexFactory.get_item_icon(bid)
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			ic.offset_left = 12; ic.offset_right = -12; ic.offset_top = 5; ic.offset_bottom = -5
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
	_populate_craft()
	craft_panel.visible = true

func _populate_craft() -> void:
	if craft_list == null or player == null:
		return
	for c in craft_list.get_children():
		c.queue_free()

	if craft_cat == "bag":
		var info_l := Label.new()
		info_l.text = "Toca un ítem de la mochila para equiparlo en tu slot activo:"
		info_l.add_theme_font_size_override("font_size", 11)
		craft_list.add_child(info_l)
		var any_bag: bool = false
		for i in range(7, player.inventory.size()):
			var it: Dictionary = player.inventory[i]
			var iid: int = int(it.get("id", 0))
			var icnt: int = int(it.get("count", 0))
			if iid > 0 and icnt > 0:
				any_bag = true
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				craft_list.add_child(row)
				var ic := TextureRect.new()
				ic.texture = TexFactory.get_item_icon(iid)
				ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ic.custom_minimum_size = Vector2(30, 30)
				row.add_child(ic)
				var slot_i: int = i
				var b := Button.new()
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.text = "%s (x%d) → Equipar en Hotbar" % [TexFactory.get_item_name(iid), icnt]
				b.pressed.connect(func() -> void:
					player.swap_slots(player.selected_slot, slot_i)
					_populate_craft()
				)
				row.add_child(b)
		if not any_bag:
			var emp := Label.new(); emp.text = "Mochila vacía (los ítems extra se guardan aquí automáticamente)."
			craft_list.add_child(emp)
		return

	for r_raw in RECIPES:
		var rec: Dictionary = r_raw
		if str(rec["cat"]) != craft_cat:
			continue
		var can: bool = true
		var cost_list: Array = rec["cost"]
		for pair_raw in cost_list:
			var pair: Array = pair_raw
			if player.count_item(int(pair[0])) < int(pair[1]):
				can = false

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		craft_list.add_child(row)

		var ic := TextureRect.new()
		ic.texture = TexFactory.get_item_icon(int(rec["out"]))
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(32, 32)
		row.add_child(ic)

		var b := Button.new()
		b.custom_minimum_size = Vector2(185, 34)
		b.text = str(rec["label"])
		b.disabled = not can
		b.pressed.connect(func() -> void:
			var costs: Array = rec["cost"]
			for p_raw in costs:
				var p: Array = p_raw
				player.consume_item(int(p[0]), int(p[1]))
			var out_i: int = int(rec["out"])
			player.add_item(out_i, int(rec["qty"]))
			GameState.play_sfx("craft")
			_show_notice("Crafteado: " + str(rec["label"]))
			if out_i == 91 or out_i == 29:
				player.advance_mission(2)
			_populate_craft()
		)
		row.add_child(b)

		# Contadores de recursos en vivo (verde si alcanza, rojo si falta)
		for pair_raw in cost_list:
			var pair: Array = pair_raw
			var req_id: int = int(pair[0])
			var req_qty: int = int(pair[1])
			var have: int = player.count_item(req_id)
			var sym: String = ElementsDB.get_symbol_for_item(req_id)
			var tag: String = sym if sym != "" else TexFactory.get_item_name(req_id).substr(0, 8)
			var rl := Label.new()
			rl.text = "%s: %d/%d" % [tag, have, req_qty]
			rl.add_theme_font_size_override("font_size", 11)
			rl.add_theme_color_override("font_color", Color("#6CE67A") if have >= req_qty else Color("#F26C6C"))
			row.add_child(rl)

func _find_available_fuel() -> int:
	if player == null:
		return 0
	for fid: int in ElementsDB.FUELS:
		if player.count_item(fid) > 0:
			return fid
	return 0

func _open_furnace() -> void:
	_populate_furnace()
	furnace_panel.visible = true

func _populate_furnace() -> void:
	if furnace_list == null or player == null:
		return
	for c in furnace_list.get_children():
		c.queue_free()

	var fuel_id: int = _find_available_fuel()
	if furnace_status_lbl != null and _smelt_active.is_empty():
		if fuel_id > 0:
			furnace_status_lbl.text = "Combustible listo: %s (%d)" % [TexFactory.get_item_name(fuel_id), player.count_item(fuel_id)]
			furnace_status_lbl.add_theme_color_override("font_color", Color("#7CE070"))
		else:
			furnace_status_lbl.text = "Sin combustible: necesita Carbón (C), Tronco o Tablones"
			furnace_status_lbl.add_theme_color_override("font_color", Color("#F26C6C"))

	for r_raw in ElementsDB.SMELT_RECIPES:
		var rec: Dictionary = r_raw
		var in1: int = int(rec["mat1"])
		var in2: int = int(rec["mat2"])
		var h1: int = player.count_item(in1)
		var h2: int = player.count_item(in2) if in2 > 0 else 1
		var can: bool = (fuel_id > 0) and (h1 >= 1) and (in2 == 0 or h2 >= 1) and _smelt_active.is_empty()

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		furnace_list.add_child(row)

		var ic := TextureRect.new()
		ic.texture = TexFactory.get_item_icon(int(rec["out"]))
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(30, 30)
		row.add_child(ic)

		var b := Button.new()
		b.custom_minimum_size = Vector2(210, 32)
		b.text = str(rec["label"])
		b.disabled = not can
		b.pressed.connect(func() -> void:
			var f_use: int = _find_available_fuel()
			if f_use == 0:
				return
			player.consume_item(f_use, 1)
			player.consume_item(in1, 1)
			if in2 > 0:
				player.consume_item(in2, 1)
			_smelt_active = rec
			_smelt_t = 0.0
			if furnace_status_lbl != null:
				furnace_status_lbl.text = "Fundiendo " + str(rec["label"]) + "..."
				furnace_status_lbl.add_theme_color_override("font_color", Color("#FFAE42"))
			_populate_furnace()
		)
		row.add_child(b)

		var rl := Label.new()
		rl.text = "%s (%d)" % [str(rec["formula"]), h1]
		rl.add_theme_font_size_override("font_size", 11)
		rl.add_theme_color_override("font_color", Color("#6CE67A") if can else Color("#F26C6C"))
		row.add_child(rl)

func _open_chest(cell: Vector3i) -> void:
	_active_chest_cell = cell
	_populate_chest()
	chest_panel.visible = true

func _deposit_into_chest() -> void:
	if player == null or player.world == null:
		return
	var it: Dictionary = player.inventory[player.selected_slot]
	var iid: int = int(it.get("id", 0))
	var icnt: int = int(it.get("count", 0))
	if iid <= 0 or icnt <= 0:
		_show_notice("Selecciona un ítem para depositar")
		return
	var arr: Array = player.world.get_chest_items(_active_chest_cell)
	var stacked: bool = false
	for entry_raw in arr:
		if entry_raw is Dictionary:
			var entry: Dictionary = entry_raw
			if int(entry.get("id", 0)) == iid:
				entry["count"] = int(entry.get("count", 0)) + 1
				stacked = true
				break
	if not stacked:
		arr.append({ "id": iid, "count": 1 })
	player.consume_item(iid, 1)
	GameState.play_sfx("pop")
	_populate_chest()

func _populate_chest() -> void:
	if chest_list == null or player == null or player.world == null:
		return
	for c in chest_list.get_children():
		c.queue_free()
	var arr: Array = player.world.get_chest_items(_active_chest_cell)
	if arr.is_empty():
		var emp := Label.new(); emp.text = "Cofre vacío. Deposita ítems para guardarlos aquí."
		chest_list.add_child(emp)
		return
	for i in range(arr.size()):
		var entry: Dictionary = arr[i]
		var iid: int = int(entry.get("id", 0))
		var icnt: int = int(entry.get("count", 0))
		if icnt <= 0:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		chest_list.add_child(row)
		var ic := TextureRect.new()
		ic.texture = TexFactory.get_item_icon(iid)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(28, 28)
		row.add_child(ic)
		var idx: int = i
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text = "Retirar %s (x%d)" % [TexFactory.get_item_name(iid), icnt]
		b.pressed.connect(func() -> void:
			var a_ref: Array = player.world.get_chest_items(_active_chest_cell)
			if idx < a_ref.size():
				var e_ref: Dictionary = a_ref[idx]
				var cur_c: int = int(e_ref.get("count", 0))
				if cur_c > 0:
					e_ref["count"] = cur_c - 1
					player.add_item(int(e_ref.get("id", 0)), 1)
					if cur_c - 1 <= 0:
						a_ref.remove_at(idx)
					GameState.play_sfx("pop")
					_populate_chest()
		)
		row.add_child(b)

func _open_trade() -> void:
	if trade_list == null or player == null:
		return
	for c in trade_list.get_children():
		c.queue_free()
	for t_raw in TRADES:
		var tr: Dictionary = t_raw
		var gid: int = int(tr["give_id"])
		var gq: int = int(tr["give_qty"])
		var have: int = player.count_item(gid)
		var can: bool = have >= gq

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		trade_list.add_child(row)

		var ic := TextureRect.new()
		ic.texture = TexFactory.get_item_icon(int(tr["get_id"]))
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(30, 30)
		row.add_child(ic)

		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text = "%s  [Dar %d %s · Tienes: %d]" % [str(tr["label"]), gq, TexFactory.get_item_name(gid), have]
		b.disabled = not can
		b.pressed.connect(func() -> void:
			player.consume_item(gid, gq)
			player.add_item(int(tr["get_id"]), int(tr["get_qty"]))
			GameState.play_sfx("craft")
			_show_notice("Trueque completado: " + str(tr["label"]))
			_open_trade()
		)
		row.add_child(b)
	trade_panel.visible = true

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

func _on_mission(txt: String) -> void:
	if mission_lbl != null:
		mission_lbl.text = txt

func _show_notice(msg: String) -> void:
	if corner_lbl != null:
		corner_lbl.text = msg
		corner_lbl.visible = true
		_notice_timer = 3.0
