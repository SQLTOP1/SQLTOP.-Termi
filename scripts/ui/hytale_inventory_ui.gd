extends PanelContainer
class_name HytaleInventoryUI

signal close_requested()

# Paleta exacta de la referencia Hytale (3 paneles + modelo 3D + preview 3D giratorio)
const COL_BACKDROP := Color(0.032, 0.048, 0.074, 0.92)
const COL_PANEL := Color(0.075, 0.114, 0.169, 0.98)
const COL_HEADER := Color(0.118, 0.176, 0.255, 0.98)
const COL_SLOT := Color(0.125, 0.176, 0.243, 0.96)
const COL_SLOT_DARK := Color(0.058, 0.090, 0.137, 0.96)
const COL_BORDER := Color(0.19, 0.26, 0.35, 0.94)
const COL_GOLD := Color("#E5C267")
const COL_GOLD_BG := Color(0.56, 0.42, 0.14, 0.96)
const COL_BTN_STEEL := Color(0.24, 0.31, 0.39, 0.96)
const COL_BTN_DISABLED := Color(0.12, 0.16, 0.22, 0.72)
const COL_TEXT := Color("#EBF1F8")
const COL_MUTED := Color("#8899AE")
const COL_OK := Color("#66E88A")
const COL_BAD := Color("#E85D5D")

var player: PlayerController = null
var _recipes: Array = []

var _left_mode: String = "equip" # "equip" | "bestiary"
var _tab_craft_btn: Button = null
var _tab_bestiary_btn: Button = null
var _tab_bag_btn: Button = null
var _equip_view: VBoxContainer = null
var _bestiary_scroll: ScrollContainer = null
var _bestiary_list: VBoxContainer = null

# Visor 3D del Personaje Hytale (SubViewport con own_world_3d = true)
var _vp_container: SubViewportContainer = null
var _sub_vp: SubViewport = null
var _char_pivot: Node3D = null
var _char_dragging: bool = false
var _char_drag_id: int = -1
var _char_meshes: Dictionary = {}

# Visor 3D Giratorio del Ítem de Crafteo (SubViewport con own_world_3d = true)
var _craft_vp_container: SubViewportContainer = null
var _craft_vp: SubViewport = null
var _craft_item_pivot: Node3D = null
var _craft_preview_id: int = -1

# Slots de Equipo
var _armor_btns: Dictionary = {} # "head"|"chest"|"legs"|"feet" -> Button
var _shield_slot_btn: Button = null
var _acc_btns: Array[Button] = []

# Cuadrícula STATS 2x2
var _stat_hp_lbl: Label = null
var _stat_spd_lbl: Label = null
var _stat_mana_lbl: Label = null
var _stat_def_lbl: Label = null

# Crafteo (Panel 2)
var _craft_cat: String = "all"
var _cat_btns: Dictionary = {}
var _recipe_grid: GridContainer = null
var _selected_recipe_idx: int = 0
var _card_title: Label = null
var _card_ing_box: VBoxContainer = null
var _btn_craft_1: Button = null
var _btn_craft_5: Button = null
var _btn_craft_all: Button = null

# Inventario (Panel 3 - 27 Mochila + 9 Hotbar con punto dorado)
var _slot_btns: Array[Button] = []
var _hb_dots: Array[ColorRect] = []
var _selected_inv_slot: int = -1
var _sel_info_lbl: Label = null

func setup(p: PlayerController, recipes_ref: Array) -> void:
	player = p
	_recipes = recipes_ref
	_build_ui()
	refresh_all()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		set_viewport_active(visible)

func set_viewport_active(active: bool) -> void:
	var mode: SubViewport.UpdateMode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	if _sub_vp != null:
		_sub_vp.render_target_update_mode = mode
	if _craft_vp != null:
		_craft_vp.render_target_update_mode = mode

func _process(delta: float) -> void:
	if not visible:
		return
	if _craft_item_pivot != null:
		_craft_item_pivot.rotation.y += delta * 1.15
	if _char_pivot != null and not _char_dragging:
		# Respiración sutil en el personaje 3D
		_char_pivot.position.y = sin(Time.get_ticks_msec() * 0.0028) * 0.014

func _make_box(bg: Color, border: Color, bw: int = 1, rad: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	return sb

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 12
	offset_top = 10
	offset_right = -12
	offset_bottom = -10
	z_index = 40
	add_theme_stylebox_override("panel", _make_box(COL_BACKDROP, Color(0.18, 0.25, 0.34, 0.75), 1, 8))

	var root_m := MarginContainer.new()
	root_m.add_theme_constant_override("margin_left", 10)
	root_m.add_theme_constant_override("margin_right", 10)
	root_m.add_theme_constant_override("margin_top", 10)
	root_m.add_theme_constant_override("margin_bottom", 10)
	add_child(root_m)

	var main_h := HBoxContainer.new()
	main_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_h.add_theme_constant_override("separation", 10)
	root_m.add_child(main_h)

	# =========================================================
	# PANEL 1 (IZQUIERDA): PERSONAJE HYTALE 3D + EQUIPO + STATS 2x2
	# =========================================================
	var p1 := PanelContainer.new()
	p1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1.size_flags_stretch_ratio = 0.36
	p1.add_theme_stylebox_override("panel", _make_box(COL_PANEL, COL_BORDER, 2, 5))
	main_h.add_child(p1)

	var p1_v := VBoxContainer.new()
	p1_v.add_theme_constant_override("separation", 0)
	p1.add_child(p1_v)

	# Barra superior del Panel 1 (Nombre del Jugador)
	var p1_hdr := PanelContainer.new()
	p1_hdr.custom_minimum_size = Vector2(0, 30)
	p1_hdr.add_theme_stylebox_override("panel", _make_box(COL_HEADER, COL_BORDER, 0, 0))
	p1_v.add_child(p1_hdr)

	var p1_hdr_lbl := Label.new()
	p1_hdr_lbl.text = "Aventurero"
	p1_hdr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p1_hdr_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p1_hdr_lbl.add_theme_font_size_override("font_size", 14)
	p1_hdr_lbl.add_theme_color_override("font_color", COL_TEXT)
	p1_hdr.add_child(p1_hdr_lbl)

	var p1_body_m := MarginContainer.new()
	p1_body_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p1_body_m.add_theme_constant_override("margin_left", 8)
	p1_body_m.add_theme_constant_override("margin_right", 8)
	p1_body_m.add_theme_constant_override("margin_top", 8)
	p1_body_m.add_theme_constant_override("margin_bottom", 8)
	p1_v.add_child(p1_body_m)

	var p1_body := VBoxContainer.new()
	p1_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p1_body.add_theme_constant_override("separation", 6)
	p1_body_m.add_child(p1_body)

	_equip_view = VBoxContainer.new()
	_equip_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_equip_view.add_theme_constant_override("separation", 6)
	p1_body.add_child(_equip_view)

	var stage_row := HBoxContainer.new()
	stage_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_row.add_theme_constant_override("separation", 4)
	_equip_view.add_child(stage_row)

	# Columna Izquierda: 4 slots de Armadura (Casco, Pecho, Piernas, Botas) con detalle visual estilo Hytale
	var armor_col := VBoxContainer.new()
	armor_col.add_theme_constant_override("separation", 6)
	armor_col.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_row.add_child(armor_col)

	var armor_defs: Array = [
		["head", "CASCO"],
		["chest", "PECHO"],
		["legs", "PIERNA"],
		["feet", "BOTAS"]
	]
	for ad_raw in armor_defs:
		var ad: Array = ad_raw
		var skey: String = str(ad[0])
		var shint: String = str(ad[1])
		var ab: Button = _create_equip_slot_btn(shint, 56, true)
		ab.pressed.connect(func() -> void: _on_armor_slot_pressed(skey))
		armor_col.add_child(ab)
		_armor_btns[skey] = ab

	# Centro: Visor 3D del Personaje Hytale (SubViewport con own_world_3d = true)
	var vp_wrap := PanelContainer.new()
	vp_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vp_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vp_wrap.add_theme_stylebox_override("panel", _make_box(Color(0.055, 0.088, 0.135, 0.96), Color(0.12, 0.18, 0.26, 0.50), 1, 5))
	stage_row.add_child(vp_wrap)

	_vp_container = SubViewportContainer.new()
	_vp_container.stretch = true
	_vp_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vp_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vp_container.gui_input.connect(_on_character_vp_input)
	vp_wrap.add_child(_vp_container)

	_sub_vp = SubViewport.new()
	_sub_vp.own_world_3d = true
	_sub_vp.transparent_bg = true
	_sub_vp.msaa_3d = Viewport.MSAA_DISABLED
	_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_sub_vp.size = Vector2i(230, 290)
	_vp_container.add_child(_sub_vp)

	_build_3d_character_stage()

	# Columna Derecha: 3 insignias verticales estilo Hytale (Martillo Crafteo dorado + Calavera Bestiario + Mochila)
	var side_tabs := VBoxContainer.new()
	side_tabs.add_theme_constant_override("separation", 8)
	side_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_row.add_child(side_tabs)

	var tab_craft_row := HBoxContainer.new()
	tab_craft_row.add_theme_constant_override("separation", 2)
	side_tabs.add_child(tab_craft_row)

	_tab_craft_btn = Button.new()
	_tab_craft_btn.text = "⚒"
	_tab_craft_btn.tooltip_text = "Equipo y Crafteo"
	_tab_craft_btn.custom_minimum_size = Vector2(46, 46)
	_tab_craft_btn.add_theme_font_size_override("font_size", 20)
	_tab_craft_btn.pressed.connect(func() -> void:
		_left_mode = "equip"
		_update_left_tabs()
	)
	tab_craft_row.add_child(_tab_craft_btn)

	var arrow_lbl := Label.new()
	arrow_lbl.text = "▶"
	arrow_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow_lbl.add_theme_font_size_override("font_size", 10)
	arrow_lbl.add_theme_color_override("font_color", COL_GOLD)
	tab_craft_row.add_child(arrow_lbl)

	_tab_bestiary_btn = Button.new()
	_tab_bestiary_btn.text = "☠"
	_tab_bestiary_btn.tooltip_text = "Bestiario"
	_tab_bestiary_btn.custom_minimum_size = Vector2(46, 46)
	_tab_bestiary_btn.add_theme_font_size_override("font_size", 20)
	_tab_bestiary_btn.pressed.connect(func() -> void:
		_left_mode = "bestiary"
		_update_left_tabs()
	)
	side_tabs.add_child(_tab_bestiary_btn)

	_tab_bag_btn = Button.new()
	_tab_bag_btn.text = "🎒"
	_tab_bag_btn.tooltip_text = "Ordenar Mochila"
	_tab_bag_btn.custom_minimum_size = Vector2(46, 46)
	_tab_bag_btn.add_theme_font_size_override("font_size", 18)
	_tab_bag_btn.add_theme_stylebox_override("normal", _make_box(COL_SLOT, COL_BORDER, 1, 10))
	_tab_bag_btn.pressed.connect(func() -> void:
		if player != null:
			player.sort_inventory()
			_selected_inv_slot = -1
			refresh_all()
	)
	side_tabs.add_child(_tab_bag_btn)

	# Fila inferior bajo el personaje: Acc 1 | Escudo (con insignia Z) | Acc 2 | Acc 3
	var util_row := HBoxContainer.new()
	util_row.alignment = BoxContainer.ALIGNMENT_CENTER
	util_row.add_theme_constant_override("separation", 6)
	_equip_view.add_child(util_row)

	_acc_btns.clear()
	var acc0: Button = _create_equip_slot_btn("ACC 1", 54, false)
	acc0.pressed.connect(func() -> void: _on_accessory_slot_pressed(0))
	util_row.add_child(acc0)
	_acc_btns.append(acc0)

	var shield_wrap := VBoxContainer.new()
	shield_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	shield_wrap.add_theme_constant_override("separation", 1)
	util_row.add_child(shield_wrap)

	_shield_slot_btn = _create_equip_slot_btn("ESCUDO", 56, false)
	_shield_slot_btn.pressed.connect(_on_shield_slot_pressed)
	shield_wrap.add_child(_shield_slot_btn)

	var z_badge := Label.new()
	z_badge.text = " Z "
	z_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	z_badge.add_theme_font_size_override("font_size", 9)
	z_badge.add_theme_color_override("font_color", COL_TEXT)
	z_badge.add_theme_stylebox_override("normal", _make_box(Color("#24446B"), Color("#4C82B8"), 1, 3))
	shield_wrap.add_child(z_badge)

	var acc1: Button = _create_equip_slot_btn("ACC 2", 54, false)
	acc1.pressed.connect(func() -> void: _on_accessory_slot_pressed(1))
	util_row.add_child(acc1)
	_acc_btns.append(acc1)

	var acc2: Button = _create_equip_slot_btn("ACC 3", 54, false)
	acc2.pressed.connect(func() -> void: _on_accessory_slot_pressed(2))
	util_row.add_child(acc2)
	_acc_btns.append(acc2)

	# Bloque inferior STATS (2x2 exacto como la captura)
	var stats_panel := PanelContainer.new()
	stats_panel.add_theme_stylebox_override("panel", _make_box(COL_SLOT_DARK, COL_BORDER, 1, 4))
	_equip_view.add_child(stats_panel)

	var stats_m := MarginContainer.new()
	stats_m.add_theme_constant_override("margin_left", 10)
	stats_m.add_theme_constant_override("margin_right", 10)
	stats_m.add_theme_constant_override("margin_top", 5)
	stats_m.add_theme_constant_override("margin_bottom", 5)
	stats_panel.add_child(stats_m)

	var stats_v := VBoxContainer.new()
	stats_v.add_theme_constant_override("separation", 3)
	stats_m.add_child(stats_v)

	var st_title := Label.new()
	st_title.text = "STATS"
	st_title.add_theme_font_size_override("font_size", 11)
	st_title.add_theme_color_override("font_color", COL_MUTED)
	stats_v.add_child(st_title)

	var st_grid := GridContainer.new()
	st_grid.columns = 2
	st_grid.add_theme_constant_override("h_separation", 10)
	st_grid.add_theme_constant_override("v_separation", 3)
	stats_v.add_child(st_grid)

	_stat_hp_lbl = _add_stat_cell(st_grid, "♥", Color("#E84A7A"), "Vida")
	_stat_spd_lbl = _add_stat_cell(st_grid, "⚡", Color("#F5C84C"), "Daño / Vel")
	_stat_mana_lbl = _add_stat_cell(st_grid, "◆", Color("#4CA8F5"), "Maná")
	_stat_def_lbl = _add_stat_cell(st_grid, "🛡", Color("#B8C8DC"), "Defensa")

	# Vista BESTIARIO
	_bestiary_scroll = ScrollContainer.new()
	_bestiary_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bestiary_scroll.visible = false
	p1_body.add_child(_bestiary_scroll)

	var best_wrap := VBoxContainer.new()
	best_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	best_wrap.add_theme_constant_override("separation", 6)
	_bestiary_scroll.add_child(best_wrap)

	var back_eq := Button.new()
	back_eq.text = "← Volver a Equipo 3D"
	back_eq.custom_minimum_size = Vector2(0, 32)
	back_eq.add_theme_stylebox_override("normal", _make_box(COL_BTN_STEEL, COL_GOLD, 1, 5))
	back_eq.pressed.connect(func() -> void:
		_left_mode = "equip"
		_update_left_tabs()
	)
	best_wrap.add_child(back_eq)

	_bestiary_list = VBoxContainer.new()
	_bestiary_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bestiary_list.add_theme_constant_override("separation", 6)
	best_wrap.add_child(_bestiary_list)

	# =========================================================
	# COLUMNA DERECHA: PANEL 2 (POCKET CRAFTING) + PANEL 3 (INVENTORY)
	# =========================================================
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 0.64
	right_col.add_theme_constant_override("separation", 10)
	main_h.add_child(right_col)

	# ---------------------------------------------------------
	# PANEL 2 (SUPERIOR DERECHO): CRAFTEO RÁPIDO CON PREVIEW 3D GIRATORIO
	# ---------------------------------------------------------
	var p2 := PanelContainer.new()
	p2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p2.size_flags_stretch_ratio = 0.48
	p2.add_theme_stylebox_override("panel", _make_box(COL_PANEL, COL_BORDER, 2, 5))
	right_col.add_child(p2)

	var p2_v := VBoxContainer.new()
	p2_v.add_theme_constant_override("separation", 0)
	p2.add_child(p2_v)

	var p2_hdr := PanelContainer.new()
	p2_hdr.custom_minimum_size = Vector2(0, 36)
	p2_hdr.add_theme_stylebox_override("panel", _make_box(COL_HEADER, COL_BORDER, 0, 0))
	p2_v.add_child(p2_hdr)

	var p2_hdr_m := MarginContainer.new()
	p2_hdr_m.add_theme_constant_override("margin_left", 10)
	p2_hdr_m.add_theme_constant_override("margin_right", 6)
	p2_hdr_m.add_theme_constant_override("margin_top", 2)
	p2_hdr_m.add_theme_constant_override("margin_bottom", 2)
	p2_hdr.add_child(p2_hdr_m)

	var p2_hdr_h := HBoxContainer.new()
	p2_hdr_h.add_theme_constant_override("separation", 5)
	p2_hdr_m.add_child(p2_hdr_h)

	var p2_title := Label.new()
	p2_title.text = "CRAFTEO RÁPIDO"
	p2_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p2_title.add_theme_font_size_override("font_size", 13)
	p2_title.add_theme_color_override("font_color", COL_TEXT)
	p2_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2_hdr_h.add_child(p2_title)

	var cat_defs: Array = [
		["all", 8, "Todo"],
		["tools", 64, "Armas y Herramientas"],
		["blocks", 5, "Bloques"],
		["stations", 90, "Estaciones"],
		["armor", 135, "Armadura y Escudo"]
	]
	for cd_raw in cat_defs:
		var cd: Array = cd_raw
		var ckey: String = str(cd[0])
		var icon_id: int = int(cd[1])
		var tip: String = str(cd[2])
		var cb := Button.new()
		cb.custom_minimum_size = Vector2(34, 30)
		cb.tooltip_text = tip
		cb.icon = TexFactory.get_item_icon(icon_id)
		cb.expand_icon = true
		cb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cb.pressed.connect(func() -> void:
			_craft_cat = ckey
			_refresh_crafting()
		)
		p2_hdr_h.add_child(cb)
		_cat_btns[ckey] = cb

	var btn_close := Button.new()
	btn_close.text = "✕"
	btn_close.custom_minimum_size = Vector2(36, 30)
	btn_close.add_theme_font_size_override("font_size", 15)
	btn_close.add_theme_color_override("font_color", Color("#FFE8E8"))
	btn_close.add_theme_stylebox_override("normal", _make_box(Color("#4E1C24"), Color("#B84A58"), 1, 4))
	btn_close.pressed.connect(func() -> void:
		emit_signal("close_requested")
	)
	p2_hdr_h.add_child(btn_close)

	var p2_body_m := MarginContainer.new()
	p2_body_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p2_body_m.add_theme_constant_override("margin_left", 8)
	p2_body_m.add_theme_constant_override("margin_right", 8)
	p2_body_m.add_theme_constant_override("margin_top", 8)
	p2_body_m.add_theme_constant_override("margin_bottom", 8)
	p2_v.add_child(p2_body_m)

	var craft_split := HBoxContainer.new()
	craft_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	craft_split.add_theme_constant_override("separation", 10)
	p2_body_m.add_child(craft_split)

	# Mitad Izquierda: Cuadrícula scrollable de iconos de recetas
	var rec_scroll := ScrollContainer.new()
	rec_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_scroll.size_flags_stretch_ratio = 0.42
	rec_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	craft_split.add_child(rec_scroll)

	_recipe_grid = GridContainer.new()
	_recipe_grid.columns = 4
	_recipe_grid.add_theme_constant_override("h_separation", 4)
	_recipe_grid.add_theme_constant_override("v_separation", 4)
	rec_scroll.add_child(_recipe_grid)

	# Mitad Derecha: Ficha de Receta con Visor 3D giratorio + pila CRAFT / x5 | ALL
	var card_panel := PanelContainer.new()
	card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_panel.size_flags_stretch_ratio = 0.58
	card_panel.add_theme_stylebox_override("panel", _make_box(COL_SLOT_DARK, Color(0.14, 0.20, 0.28, 0.8), 1, 5))
	craft_split.add_child(card_panel)

	var card_m := MarginContainer.new()
	card_m.add_theme_constant_override("margin_left", 10)
	card_m.add_theme_constant_override("margin_right", 10)
	card_m.add_theme_constant_override("margin_top", 6)
	card_m.add_theme_constant_override("margin_bottom", 8)
	card_panel.add_child(card_m)

	var card_v := VBoxContainer.new()
	card_v.add_theme_constant_override("separation", 4)
	card_m.add_child(card_v)

	_card_title = Label.new()
	_card_title.text = "SELECCIONA UNA RECETA"
	_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_title.add_theme_font_size_override("font_size", 14)
	_card_title.add_theme_color_override("font_color", COL_TEXT)
	card_v.add_child(_card_title)

	var card_mid := HBoxContainer.new()
	card_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_mid.add_theme_constant_override("separation", 8)
	card_v.add_child(card_mid)

	# Ingredientes a la izquierda
	var ing_scroll := ScrollContainer.new()
	ing_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ing_scroll.size_flags_stretch_ratio = 0.54
	ing_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_mid.add_child(ing_scroll)

	_card_ing_box = VBoxContainer.new()
	_card_ing_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_ing_box.add_theme_constant_override("separation", 6)
	ing_scroll.add_child(_card_ing_box)

	# Columna derecha de la ficha: Visor 3D giratorio + botones CRAFTEAR sobre x5 | TODO
	var card_right := VBoxContainer.new()
	card_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_right.size_flags_stretch_ratio = 0.46
	card_right.alignment = BoxContainer.ALIGNMENT_END
	card_right.add_theme_constant_override("separation", 5)
	card_mid.add_child(card_right)

	_craft_vp_container = SubViewportContainer.new()
	_craft_vp_container.stretch = true
	_craft_vp_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_craft_vp_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_craft_vp_container.custom_minimum_size = Vector2(110, 100)
	card_right.add_child(_craft_vp_container)

	_craft_vp = SubViewport.new()
	_craft_vp.own_world_3d = true
	_craft_vp.transparent_bg = true
	_craft_vp.msaa_3d = Viewport.MSAA_DISABLED
	_craft_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_craft_vp.size = Vector2i(140, 120)
	_craft_vp_container.add_child(_craft_vp)

	_build_3d_craft_preview_stage()

	_btn_craft_1 = Button.new()
	_btn_craft_1.text = "CRAFTEAR"
	_btn_craft_1.custom_minimum_size = Vector2(0, 32)
	_btn_craft_1.add_theme_font_size_override("font_size", 13)
	_btn_craft_1.pressed.connect(func() -> void: _do_craft_selected(1))
	card_right.add_child(_btn_craft_1)

	var sub_btns := HBoxContainer.new()
	sub_btns.add_theme_constant_override("separation", 4)
	card_right.add_child(sub_btns)

	_btn_craft_5 = Button.new()
	_btn_craft_5.text = "x5"
	_btn_craft_5.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_craft_5.custom_minimum_size = Vector2(0, 28)
	_btn_craft_5.add_theme_font_size_override("font_size", 12)
	_btn_craft_5.pressed.connect(func() -> void: _do_craft_selected(5))
	sub_btns.add_child(_btn_craft_5)

	_btn_craft_all = Button.new()
	_btn_craft_all.text = "TODO"
	_btn_craft_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_craft_all.custom_minimum_size = Vector2(0, 28)
	_btn_craft_all.add_theme_font_size_override("font_size", 12)
	_btn_craft_all.pressed.connect(func() -> void: _do_craft_selected(999))
	sub_btns.add_child(_btn_craft_all)

	# ---------------------------------------------------------
	# PANEL 3 (INFERIOR DERECHO): INVENTARIO (9x3 + HOTBAR 1..9)
	# ---------------------------------------------------------
	var p3 := PanelContainer.new()
	p3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p3.size_flags_stretch_ratio = 0.52
	p3.add_theme_stylebox_override("panel", _make_box(COL_PANEL, COL_BORDER, 2, 5))
	right_col.add_child(p3)

	var p3_v := VBoxContainer.new()
	p3_v.add_theme_constant_override("separation", 0)
	p3.add_child(p3_v)

	var p3_hdr := PanelContainer.new()
	p3_hdr.custom_minimum_size = Vector2(0, 30)
	p3_hdr.add_theme_stylebox_override("panel", _make_box(COL_HEADER, COL_BORDER, 0, 0))
	p3_v.add_child(p3_hdr)

	var p3_hdr_m := MarginContainer.new()
	p3_hdr_m.add_theme_constant_override("margin_left", 10)
	p3_hdr_m.add_theme_constant_override("margin_right", 6)
	p3_hdr_m.add_theme_constant_override("margin_top", 2)
	p3_hdr_m.add_theme_constant_override("margin_bottom", 2)
	p3_hdr.add_child(p3_hdr_m)

	var p3_hdr_h := HBoxContainer.new()
	p3_hdr_h.add_theme_constant_override("separation", 6)
	p3_hdr_m.add_child(p3_hdr_h)

	var p3_title := Label.new()
	p3_title.text = "INVENTARIO"
	p3_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p3_title.add_theme_font_size_override("font_size", 13)
	p3_title.add_theme_color_override("font_color", COL_TEXT)
	p3_hdr_h.add_child(p3_title)

	_sel_info_lbl = Label.new()
	_sel_info_lbl.text = ""
	_sel_info_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sel_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sel_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sel_info_lbl.add_theme_font_size_override("font_size", 12)
	_sel_info_lbl.add_theme_color_override("font_color", COL_GOLD)
	p3_hdr_h.add_child(_sel_info_lbl)

	var btn_sort := Button.new()
	btn_sort.text = "⇅"
	btn_sort.tooltip_text = "Ordenar mochila"
	btn_sort.custom_minimum_size = Vector2(32, 24)
	btn_sort.add_theme_font_size_override("font_size", 13)
	btn_sort.add_theme_stylebox_override("normal", _make_box(COL_SLOT_DARK, COL_BORDER, 1, 4))
	btn_sort.pressed.connect(func() -> void:
		if player != null:
			player.sort_inventory()
			_selected_inv_slot = -1
			refresh_all()
	)
	p3_hdr_h.add_child(btn_sort)

	var btn_stack := Button.new()
	btn_stack.text = "📦"
	btn_stack.tooltip_text = "Apilar en cofres cercanos"
	btn_stack.custom_minimum_size = Vector2(32, 24)
	btn_stack.add_theme_font_size_override("font_size", 12)
	btn_stack.add_theme_stylebox_override("normal", _make_box(COL_SLOT_DARK, COL_BORDER, 1, 4))
	btn_stack.pressed.connect(func() -> void:
		if player != null:
			player.quick_stack_to_nearby_chests()
			_selected_inv_slot = -1
			refresh_all()
	)
	p3_hdr_h.add_child(btn_stack)

	var p3_body_m := MarginContainer.new()
	p3_body_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p3_body_m.add_theme_constant_override("margin_left", 8)
	p3_body_m.add_theme_constant_override("margin_right", 8)
	p3_body_m.add_theme_constant_override("margin_top", 8)
	p3_body_m.add_theme_constant_override("margin_bottom", 6)
	p3_v.add_child(p3_body_m)

	var inv_v := VBoxContainer.new()
	inv_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inv_v.add_theme_constant_override("separation", 6)
	p3_body_m.add_child(inv_v)

	_slot_btns.resize(PlayerController.INV_SIZE)
	_hb_dots.clear()

	# 27 slots de mochila (9x3)
	var bag_scroll := ScrollContainer.new()
	bag_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inv_v.add_child(bag_scroll)

	var bag_grid := GridContainer.new()
	bag_grid.columns = 9
	bag_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_grid.add_theme_constant_override("h_separation", 4)
	bag_grid.add_theme_constant_override("v_separation", 4)
	bag_scroll.add_child(bag_grid)

	for bi in range(PlayerController.HOTBAR_SIZE, PlayerController.INV_SIZE):
		var slot_idx: int = bi
		var sb_btn: Button = _create_inv_slot_btn(-1)
		sb_btn.pressed.connect(func() -> void: _on_inv_slot_pressed(slot_idx))
		bag_grid.add_child(sb_btn)
		_slot_btns[slot_idx] = sb_btn

	# Fila inferior Hotbar 9 slots (1..9) con marco dorado + puntito dorado inferior como Hytale
	var hb_row := HBoxContainer.new()
	hb_row.add_theme_constant_override("separation", 4)
	hb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	inv_v.add_child(hb_row)

	for hi in range(PlayerController.HOTBAR_SIZE):
		var h_idx: int = hi
		var col_wrap := VBoxContainer.new()
		col_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
		col_wrap.add_theme_constant_override("separation", 2)
		hb_row.add_child(col_wrap)

		var hb_btn: Button = _create_inv_slot_btn(hi + 1)
		hb_btn.pressed.connect(func() -> void: _on_inv_slot_pressed(h_idx))
		col_wrap.add_child(hb_btn)
		_slot_btns[h_idx] = hb_btn

		var dot_c := CenterContainer.new()
		col_wrap.add_child(dot_c)
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(5, 5)
		dot.color = COL_GOLD
		dot.visible = false
		dot_c.add_child(dot)
		_hb_dots.append(dot)

	_update_left_tabs()

func _add_stat_cell(grid: GridContainer, sym: String, sym_col: Color, lbl_txt: String) -> Label:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	grid.add_child(row)

	var ic := Label.new()
	ic.text = sym
	ic.add_theme_font_size_override("font_size", 15)
	ic.add_theme_color_override("font_color", sym_col)
	row.add_child(ic)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	row.add_child(vb)

	var l_top := Label.new()
	l_top.text = lbl_txt
	l_top.add_theme_font_size_override("font_size", 10)
	l_top.add_theme_color_override("font_color", COL_MUTED)
	vb.add_child(l_top)

	var l_val := Label.new()
	l_val.text = "--"
	l_val.add_theme_font_size_override("font_size", 13)
	l_val.add_theme_color_override("font_color", COL_TEXT)
	vb.add_child(l_val)
	return l_val

func _create_equip_slot_btn(placeholder: String, sz: int, show_eye: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(sz, sz)
	b.clip_contents = true
	b.add_theme_stylebox_override("normal", _make_box(COL_SLOT, COL_BORDER, 1, 5))

	var hint := Label.new()
	hint.name = "Hint"
	hint.text = placeholder
	hint.set_anchors_preset(Control.PRESET_FULL_RECT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98, 0.90))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hint)

	var ico := TextureRect.new()
	ico.name = "Icon"
	ico.set_anchors_preset(Control.PRESET_FULL_RECT)
	ico.offset_left = 6
	ico.offset_top = 6
	ico.offset_right = -6
	ico.offset_bottom = -6
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ico)

	if show_eye:
		var eye := Label.new()
		eye.text = "◉"
		eye.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		eye.offset_left = -14
		eye.offset_top = 1
		eye.offset_right = -2
		eye.add_theme_font_size_override("font_size", 9)
		eye.add_theme_color_override("font_color", Color(0.75, 0.84, 0.94, 0.55))
		eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(eye)
	return b

func _create_inv_slot_btn(hotbar_num: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(56, 56)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	b.add_theme_stylebox_override("normal", _make_box(COL_SLOT, Color(0.05, 0.08, 0.12, 0.95), 1, 3))

	var ico := TextureRect.new()
	ico.name = "Icon"
	ico.set_anchors_preset(Control.PRESET_FULL_RECT)
	ico.offset_left = 7
	ico.offset_top = 7
	ico.offset_right = -7
	ico.offset_bottom = -7
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ico)

	if hotbar_num > 0:
		var num_l := Label.new()
		num_l.name = "Num"
		num_l.text = str(hotbar_num)
		num_l.offset_left = 4
		num_l.offset_top = 2
		num_l.add_theme_font_size_override("font_size", 11)
		num_l.add_theme_color_override("font_color", Color(0.76, 0.82, 0.90, 0.82))
		num_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(num_l)

	var cnt_l := Label.new()
	cnt_l.name = "Count"
	cnt_l.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cnt_l.offset_left = -36
	cnt_l.offset_top = -20
	cnt_l.offset_right = -4
	cnt_l.offset_bottom = -2
	cnt_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cnt_l.add_theme_font_size_override("font_size", 13)
	cnt_l.add_theme_color_override("font_color", Color.WHITE)
	cnt_l.add_theme_color_override("font_outline_color", Color.BLACK)
	cnt_l.add_theme_constant_override("outline_size", 4)
	cnt_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(cnt_l)
	return b

# =========================================================
# PERSONAJE 3D ESTILIZADO HYTALE (IDENTICO A LA REFERENCIA)
# =========================================================
func _build_3d_character_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.088, 0.135, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.88, 0.98)
	env.ambient_light_energy = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	_sub_vp.add_child(we)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.02, 3.35)
	cam.fov = 36.0
	_sub_vp.add_child(cam)
	cam.look_at(Vector3(0.0, 0.94, 0.0), Vector3.UP)

	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.32
	sun.light_color = Color("#FFF4E0")
	sun.rotation_degrees = Vector3(-26.0, 24.0, 0.0)
	_sub_vp.add_child(sun)

	var rim := DirectionalLight3D.new()
	rim.light_energy = 0.70
	rim.light_color = Color("#58DCEB")
	rim.rotation_degrees = Vector3(-18.0, -148.0, 0.0)
	_sub_vp.add_child(rim)

	_char_pivot = Node3D.new()
	_char_pivot.rotation.y = deg_to_rad(10.0)
	_sub_vp.add_child(_char_pivot)

	# Halo turquesa radial bajo las botas (fiel a la captura de Hytale)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.54
	cm.bottom_radius = 0.64
	cm.height = 0.02
	disc.mesh = cm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.14, 0.56, 0.62, 0.44)
	dmat.emission_enabled = true
	dmat.emission = Color("#28C8D4")
	dmat.emission_energy_multiplier = 0.55
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc.material_override = dmat
	disc.position = Vector3(0.0, 0.01, 0.0)
	_char_pivot.add_child(disc)

	# === PIERNAS + BOTAS ALTAS DE AVENTURERO HYTALE ===
	var leg_l := _mk_box(Vector3(0.20, 0.56, 0.22), Color("#3A3846"), 0.82)
	leg_l.position = Vector3(-0.125, 0.42, 0.0)
	_char_pivot.add_child(leg_l)
	var leg_r := _mk_box(Vector3(0.20, 0.56, 0.22), Color("#3A3846"), 0.82)
	leg_r.position = Vector3(0.125, 0.42, 0.0)
	_char_pivot.add_child(leg_r)

	# Rodilleras de cuero
	var knee_l := _mk_box(Vector3(0.23, 0.12, 0.25), Color("#8B5C2E"), 0.65)
	knee_l.position = Vector3(-0.125, 0.46, 0.01)
	_char_pivot.add_child(knee_l)
	var knee_r := _mk_box(Vector3(0.23, 0.12, 0.25), Color("#8B5C2E"), 0.65)
	knee_r.position = Vector3(0.125, 0.46, 0.01)
	_char_pivot.add_child(knee_r)

	# Botas altas con reborde dorado y suela oscura
	var boot_l := _mk_box(Vector3(0.23, 0.30, 0.27), Color("#7D5026"), 0.68)
	boot_l.position = Vector3(-0.125, 0.18, 0.02)
	_char_pivot.add_child(boot_l)
	var boot_r := _mk_box(Vector3(0.23, 0.30, 0.27), Color("#7D5026"), 0.68)
	boot_r.position = Vector3(0.125, 0.18, 0.02)
	_char_pivot.add_child(boot_r)

	var cuff_l := _mk_box(Vector3(0.25, 0.07, 0.29), Color("#B88642"), 0.52)
	cuff_l.position = Vector3(-0.125, 0.33, 0.02)
	_char_pivot.add_child(cuff_l)
	var cuff_r := _mk_box(Vector3(0.25, 0.07, 0.29), Color("#B88642"), 0.52)
	cuff_r.position = Vector3(0.125, 0.33, 0.02)
	_char_pivot.add_child(cuff_r)

	var sole_l := _mk_box(Vector3(0.24, 0.06, 0.29), Color("#2B1F16"), 0.85)
	sole_l.position = Vector3(-0.125, 0.04, 0.02)
	_char_pivot.add_child(sole_l)
	var sole_r := _mk_box(Vector3(0.24, 0.06, 0.29), Color("#2B1F16"), 0.85)
	sole_r.position = Vector3(0.125, 0.04, 0.02)
	_char_pivot.add_child(sole_r)

	# === TORSO: TÚNICA BURDEOS + CHALECO DE CUERO + CINTURÓN CON HEBILLA ===
	var torso := _mk_box(Vector3(0.46, 0.62, 0.26), Color("#6E2A32"), 0.78)
	torso.position = Vector3(0.0, 1.00, 0.0)
	_char_pivot.add_child(torso)

	var shirt_v := _mk_box(Vector3(0.16, 0.36, 0.275), Color("#D8C7B0"), 0.82)
	shirt_v.position = Vector3(0.0, 1.11, 0.005)
	_char_pivot.add_child(shirt_v)

	var belt := _mk_box(Vector3(0.49, 0.09, 0.29), Color("#4A2D18"), 0.65)
	belt.position = Vector3(0.0, 0.74, 0.0)
	_char_pivot.add_child(belt)

	var buckle := _mk_box(Vector3(0.11, 0.09, 0.31), Color("#D8B04C"), 0.32)
	buckle.position = Vector3(0.0, 0.74, 0.01)
	_char_pivot.add_child(buckle)

	# Placa de pechera equipada (hombreras + peto)
	var chest_arm := _mk_box(Vector3(0.52, 0.56, 0.31), Color("#8B5A2B"), 0.42)
	chest_arm.position = Vector3(0.0, 1.02, 0.0)
	chest_arm.visible = false
	_char_pivot.add_child(chest_arm)

	var shld_l := _mk_box(Vector3(0.24, 0.16, 0.26), Color("#8B5A2B"), 0.42)
	shld_l.position = Vector3(-0.34, 1.24, 0.0)
	shld_l.visible = false
	_char_pivot.add_child(shld_l)
	var shld_r := _mk_box(Vector3(0.24, 0.16, 0.26), Color("#8B5A2B"), 0.42)
	shld_r.position = Vector3(0.34, 1.24, 0.0)
	shld_r.visible = false
	_char_pivot.add_child(shld_r)

	# === BRAZOS CON POSTURA HEROICA + GUANTELETES DE CUERO ===
	var arm_l := _mk_box(Vector3(0.18, 0.56, 0.20), Color("#6E2A32"), 0.80)
	arm_l.position = Vector3(-0.34, 0.99, 0.0)
	arm_l.rotation_degrees = Vector3(0.0, 0.0, -7.0)
	_char_pivot.add_child(arm_l)
	var arm_r := _mk_box(Vector3(0.18, 0.56, 0.20), Color("#6E2A32"), 0.80)
	arm_r.position = Vector3(0.34, 0.99, 0.0)
	arm_r.rotation_degrees = Vector3(0.0, 0.0, 7.0)
	_char_pivot.add_child(arm_r)

	var bracer_l := _mk_box(Vector3(0.21, 0.22, 0.23), Color("#8A5B2E"), 0.55)
	bracer_l.position = Vector3(-0.36, 0.84, 0.0)
	bracer_l.rotation_degrees = Vector3(0.0, 0.0, -7.0)
	_char_pivot.add_child(bracer_l)
	var bracer_r := _mk_box(Vector3(0.21, 0.22, 0.23), Color("#8A5B2E"), 0.55)
	bracer_r.position = Vector3(0.36, 0.84, 0.0)
	bracer_r.rotation_degrees = Vector3(0.0, 0.0, 7.0)
	_char_pivot.add_child(bracer_r)

	var hand_l := _mk_box(Vector3(0.16, 0.14, 0.18), Color("#EAC09A"), 0.82)
	hand_l.position = Vector3(-0.38, 0.70, 0.0)
	_char_pivot.add_child(hand_l)
	var hand_r := _mk_box(Vector3(0.16, 0.14, 0.18), Color("#EAC09A"), 0.82)
	hand_r.position = Vector3(0.38, 0.70, 0.0)
	_char_pivot.add_child(hand_r)

	# === CABEZA ESTILO HYTALE (OJOS EXPRESIVOS + FLEQUILLO + CAPUCHA/CASCO) ===
	var head_m := _mk_box(Vector3(0.54, 0.50, 0.50), Color("#F0C5A0"), 0.82)
	head_m.position = Vector3(0.0, 1.58, 0.0)
	_char_pivot.add_child(head_m)

	# Ojos grandes expresivos estilo Hytale (esclerótica blanca + iris oscuro + cejas)
	var scl_l := _mk_box(Vector3(0.12, 0.10, 0.03), Color("#F8FAFC"), 0.30)
	scl_l.position = Vector3(-0.12, 1.56, 0.25)
	_char_pivot.add_child(scl_l)
	var scl_r := _mk_box(Vector3(0.12, 0.10, 0.03), Color("#F8FAFC"), 0.30)
	scl_r.position = Vector3(0.12, 1.56, 0.25)
	_char_pivot.add_child(scl_r)

	var pup_l := _mk_box(Vector3(0.07, 0.08, 0.035), Color("#2B1C14"), 0.25)
	pup_l.position = Vector3(-0.11, 1.56, 0.258)
	_char_pivot.add_child(pup_l)
	var pup_r := _mk_box(Vector3(0.07, 0.08, 0.035), Color("#2B1C14"), 0.25)
	pup_r.position = Vector3(0.11, 1.56, 0.258)
	_char_pivot.add_child(pup_r)

	var brow_l := _mk_box(Vector3(0.13, 0.03, 0.035), Color("#4E2F1A"), 0.70)
	brow_l.position = Vector3(-0.12, 1.63, 0.255)
	_char_pivot.add_child(brow_l)
	var brow_r := _mk_box(Vector3(0.13, 0.03, 0.035), Color("#4E2F1A"), 0.70)
	brow_r.position = Vector3(0.12, 1.63, 0.255)
	_char_pivot.add_child(brow_r)

	var mouth := _mk_box(Vector3(0.08, 0.025, 0.03), Color("#C28A6C"), 0.80)
	mouth.position = Vector3(0.0, 1.44, 0.25)
	_char_pivot.add_child(mouth)

	# Cabello / gorro de aventurero con flequillo y patillas (como la referencia)
	var hair_top := _mk_box(Vector3(0.58, 0.20, 0.54), Color("#6C4222"), 0.80)
	hair_top.position = Vector3(0.0, 1.78, -0.01)
	_char_pivot.add_child(hair_top)
	var hair_back := _mk_box(Vector3(0.58, 0.44, 0.16), Color("#5E381B"), 0.82)
	hair_back.position = Vector3(0.0, 1.57, -0.22)
	_char_pivot.add_child(hair_back)
	var hair_side_l := _mk_box(Vector3(0.10, 0.34, 0.32), Color("#6C4222"), 0.80)
	hair_side_l.position = Vector3(-0.27, 1.56, 0.04)
	_char_pivot.add_child(hair_side_l)
	var hair_side_r := _mk_box(Vector3(0.10, 0.34, 0.32), Color("#6C4222"), 0.80)
	hair_side_r.position = Vector3(0.27, 1.56, 0.04)
	_char_pivot.add_child(hair_side_r)

	# Casco equipado (gorro/yelmo estilizado con visera y borde dorado)
	var helm := _mk_box(Vector3(0.60, 0.26, 0.58), Color("#9B6B36"), 0.42)
	helm.position = Vector3(0.0, 1.79, 0.0)
	helm.visible = false
	_char_pivot.add_child(helm)
	var helm_trim := _mk_box(Vector3(0.62, 0.07, 0.60), Color("#D8B04C"), 0.32)
	helm_trim.position = Vector3(0.0, 1.67, 0.01)
	helm_trim.visible = false
	_char_pivot.add_child(helm_trim)

	# Arma en mano derecha
	var weapon_m := _mk_box(Vector3(0.07, 0.72, 0.10), Color("#A8B4C4"), 0.35)
	weapon_m.position = Vector3(0.45, 0.84, 0.20)
	weapon_m.rotation_degrees = Vector3(36.0, 0.0, -8.0)
	weapon_m.visible = false
	_char_pivot.add_child(weapon_m)

	# Escudo en mano izquierda
	var shield_m := _mk_box(Vector3(0.08, 0.54, 0.42), Color("#7D522D"), 0.48)
	shield_m.position = Vector3(-0.49, 0.90, 0.16)
	shield_m.rotation_degrees = Vector3(0.0, 22.0, 0.0)
	shield_m.visible = false
	_char_pivot.add_child(shield_m)

	_char_meshes = {
		"helm": helm,
		"helm_trim": helm_trim,
		"chest": chest_arm,
		"shld_l": shld_l,
		"shld_r": shld_r,
		"leg_l": leg_l,
		"leg_r": leg_r,
		"knee_l": knee_l,
		"knee_r": knee_r,
		"boot_l": boot_l,
		"boot_r": boot_r,
		"cuff_l": cuff_l,
		"cuff_r": cuff_r,
		"weapon": weapon_m,
		"shield": shield_m
	}

# =========================================================
# VISOR 3D GIRATORIO DEL ÍTEM QUE SE ESTÁ CRAFTEANDO
# =========================================================
func _build_3d_craft_preview_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.058, 0.090, 0.137, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.84, 0.90, 0.98)
	env.ambient_light_energy = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	_craft_vp.add_child(we)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 0.65, 1.85)
	cam.fov = 38.0
	_craft_vp.add_child(cam)
	cam.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)

	var key_l := DirectionalLight3D.new()
	key_l.light_energy = 1.35
	key_l.light_color = Color("#FFF4E2")
	key_l.rotation_degrees = Vector3(-34.0, 32.0, 0.0)
	_craft_vp.add_child(key_l)

	var fill_l := DirectionalLight3D.new()
	fill_l.light_energy = 0.65
	fill_l.light_color = Color("#72C8FF")
	fill_l.rotation_degrees = Vector3(-16.0, -140.0, 0.0)
	_craft_vp.add_child(fill_l)

	_craft_item_pivot = Node3D.new()
	_craft_vp.add_child(_craft_item_pivot)

func _material_tier_color(item_id: int) -> Color:
	if item_id in [60, 70, 80, 110, 120]: return Color("#9E6C3E") # Madera
	if item_id in [61, 71, 81, 111, 121]: return Color("#929BA6") # Piedra
	if item_id in [62, 72, 82, 105]: return Color("#D97A42") # Cobre
	if item_id in [63, 73, 83, 112, 122, 106]: return Color("#C89246") # Bronce
	if item_id in [64, 74, 84, 113, 123, 103, 128, 102]: return Color("#C4CED8") # Hierro
	if item_id in [65, 75, 85, 114, 124, 107]: return Color("#6E7D90") # Acero
	if item_id in [66, 76, 86, 115, 125, 108]: return Color("#78D4EC") # Titanio
	if item_id in [67, 77, 87, 104]: return Color("#F4CC44") # Oro
	if item_id in [68, 78, 89, 148, 8]: return Color("#5CF8FF") # Prisma
	if item_id >= 130 and item_id <= 145: return _armor_tier_color(item_id)
	return Color("#B89262")

func _rebuild_3d_craft_preview(item_id: int) -> void:
	if _craft_item_pivot == null:
		return
	if item_id == _craft_preview_id:
		return
	_craft_preview_id = item_id
	for c in _craft_item_pivot.get_children():
		c.queue_free()
	if item_id <= 0:
		return

	var col_m: Color = _material_tier_color(item_id)
	var wood_c := Color("#8B5B32")
	var dark_c := Color("#3E2818")

	# 1. Fogata 3D con brasas y llama emisiva (como en la captura!)
	if item_id == 29 or item_id == 11:
		for i in range(4):
			var log_m := _mk_box(Vector3(0.68, 0.14, 0.14), wood_c, 0.85)
			log_m.position = Vector3(0.0, -0.22, 0.0)
			log_m.rotation_degrees = Vector3(0.0, float(i) * 45.0, 0.0)
			_craft_item_pivot.add_child(log_m)
		var flame1 := _mk_emissive_box(Vector3(0.32, 0.42, 0.32), Color("#FF7A18"), 2.2)
		flame1.position = Vector3(0.0, 0.06, 0.0)
		flame1.rotation_degrees = Vector3(0.0, 22.0, 0.0)
		_craft_item_pivot.add_child(flame1)
		var flame2 := _mk_emissive_box(Vector3(0.18, 0.28, 0.18), Color("#FFE24A"), 2.6)
		flame2.position = Vector3(0.0, 0.22, 0.0)
		_craft_item_pivot.add_child(flame2)
		return

	# 2. Antorcha 3D
	if item_id == 55 or item_id == 41 or item_id == 42:
		var stick := _mk_box(Vector3(0.14, 0.66, 0.14), wood_c, 0.82)
		stick.position = Vector3(0.0, -0.06, 0.0)
		_craft_item_pivot.add_child(stick)
		var tip_c: Color = Color("#5CF8FF") if item_id == 42 else Color("#FF9424")
		var fl := _mk_emissive_box(Vector3(0.18, 0.20, 0.18), tip_c, 2.4)
		fl.position = Vector3(0.0, 0.34, 0.0)
		_craft_item_pivot.add_child(fl)
		return

	# 3. Espadas 3D
	if item_id >= 60 and item_id <= 68:
		var hilt := _mk_box(Vector3(0.10, 0.24, 0.10), dark_c, 0.8)
		hilt.position = Vector3(0.0, -0.34, 0.0)
		_craft_item_pivot.add_child(hilt)
		var guard := _mk_box(Vector3(0.38, 0.08, 0.12), Color("#C8A24A"), 0.35)
		guard.position = Vector3(0.0, -0.18, 0.0)
		_craft_item_pivot.add_child(guard)
		var blade := _mk_box(Vector3(0.14, 0.64, 0.06), col_m, 0.28)
		blade.position = Vector3(0.0, 0.18, 0.0)
		_craft_item_pivot.add_child(blade)
		return

	# 4. Picos 3D
	if item_id >= 70 and item_id <= 78:
		var handle := _mk_box(Vector3(0.09, 0.78, 0.09), wood_c, 0.82)
		handle.position = Vector3(0.0, -0.06, 0.0)
		_craft_item_pivot.add_child(handle)
		var head_c := _mk_box(Vector3(0.68, 0.13, 0.12), col_m, 0.32)
		head_c.position = Vector3(0.0, 0.28, 0.0)
		_craft_item_pivot.add_child(head_c)
		var tip_l := _mk_box(Vector3(0.14, 0.16, 0.10), col_m, 0.32)
		tip_l.position = Vector3(-0.34, 0.18, 0.0)
		tip_l.rotation_degrees = Vector3(0.0, 0.0, 26.0)
		_craft_item_pivot.add_child(tip_l)
		var tip_r := _mk_box(Vector3(0.14, 0.16, 0.10), col_m, 0.32)
		tip_r.position = Vector3(0.34, 0.18, 0.0)
		tip_r.rotation_degrees = Vector3(0.0, 0.0, -26.0)
		_craft_item_pivot.add_child(tip_r)
		return

	# 5. Hachas 3D
	if (item_id >= 80 and item_id <= 87) or item_id == 89:
		var h_ax := _mk_box(Vector3(0.09, 0.78, 0.09), wood_c, 0.82)
		h_ax.position = Vector3(0.0, -0.06, 0.0)
		_craft_item_pivot.add_child(h_ax)
		var axe_hd := _mk_box(Vector3(0.34, 0.28, 0.11), col_m, 0.32)
		axe_hd.position = Vector3(0.16, 0.22, 0.0)
		_craft_item_pivot.add_child(axe_hd)
		return

	# 6. Escudo 3D
	if item_id == 88:
		var sh_body := _mk_box(Vector3(0.56, 0.68, 0.10), Color("#7D522D"), 0.55)
		_craft_item_pivot.add_child(sh_body)
		var sh_rim := _mk_box(Vector3(0.62, 0.74, 0.06), Color("#A8B4C4"), 0.35)
		sh_rim.position = Vector3(0.0, 0.0, -0.02)
		_craft_item_pivot.add_child(sh_rim)
		var boss_m := _mk_box(Vector3(0.18, 0.18, 0.14), Color("#D8B04C"), 0.30)
		_craft_item_pivot.add_child(boss_m)
		return

	# 6b. Palas 3D (110..115)
	if item_id >= 110 and item_id <= 115:
		var sh_h := _mk_box(Vector3(0.08, 0.72, 0.08), wood_c, 0.82)
		sh_h.position = Vector3(0.0, -0.10, 0.0)
		_craft_item_pivot.add_child(sh_h)
		var sh_col := _mk_box(Vector3(0.12, 0.08, 0.12), dark_c, 0.65)
		sh_col.position = Vector3(0.0, 0.16, 0.0)
		_craft_item_pivot.add_child(sh_col)
		var sh_b1 := _mk_box(Vector3(0.30, 0.28, 0.07), col_m, 0.32)
		sh_b1.position = Vector3(0.0, 0.30, 0.0)
		_craft_item_pivot.add_child(sh_b1)
		var sh_b2 := _mk_box(Vector3(0.20, 0.12, 0.06), col_m.lightened(0.16), 0.28)
		sh_b2.position = Vector3(0.0, 0.46, 0.0)
		_craft_item_pivot.add_child(sh_b2)
		return

	# 6c. Azadas 3D (120..125)
	if item_id >= 120 and item_id <= 125:
		var ho_h := _mk_box(Vector3(0.08, 0.76, 0.08), wood_c, 0.82)
		ho_h.position = Vector3(0.0, -0.06, 0.0)
		_craft_item_pivot.add_child(ho_h)
		var ho_top := _mk_box(Vector3(0.42, 0.11, 0.10), col_m, 0.34)
		ho_top.position = Vector3(0.16, 0.30, 0.0)
		_craft_item_pivot.add_child(ho_top)
		var ho_tip := _mk_box(Vector3(0.11, 0.20, 0.09), col_m.lightened(0.14), 0.30)
		ho_tip.position = Vector3(0.33, 0.20, 0.0)
		ho_tip.rotation_degrees = Vector3(0.0, 0.0, -14.0)
		_craft_item_pivot.add_child(ho_tip)
		return

	# 6d. Arco de Caza 3D (126)
	if item_id == 126:
		var b_grip := _mk_box(Vector3(0.10, 0.24, 0.10), dark_c, 0.78)
		b_grip.position = Vector3(0.14, 0.0, 0.0)
		_craft_item_pivot.add_child(b_grip)
		var b_up := _mk_box(Vector3(0.08, 0.38, 0.08), wood_c, 0.75)
		b_up.position = Vector3(0.04, 0.28, 0.0)
		b_up.rotation_degrees = Vector3(0.0, 0.0, 28.0)
		_craft_item_pivot.add_child(b_up)
		var b_dn := _mk_box(Vector3(0.08, 0.38, 0.08), wood_c, 0.75)
		b_dn.position = Vector3(0.04, -0.28, 0.0)
		b_dn.rotation_degrees = Vector3(0.0, 0.0, -28.0)
		_craft_item_pivot.add_child(b_dn)
		var b_str := _mk_box(Vector3(0.025, 0.86, 0.025), Color("#EFECE4"), 0.50)
		b_str.position = Vector3(-0.08, 0.0, 0.0)
		_craft_item_pivot.add_child(b_str)
		return

	# 6e. Flechas 3D (127)
	if item_id == 127:
		for ai in range(2):
			var a_root := Node3D.new()
			a_root.rotation_degrees = Vector3(0.0, 0.0, -24.0 if ai == 0 else 18.0)
			a_root.position = Vector3(-0.06 if ai == 0 else 0.06, 0.0, 0.04 if ai == 0 else -0.04)
			_craft_item_pivot.add_child(a_root)
			var shaft := _mk_box(Vector3(0.05, 0.72, 0.05), wood_c, 0.80)
			a_root.add_child(shaft)
			var head_a := _mk_box(Vector3(0.14, 0.16, 0.06), Color("#D2DCE6"), 0.28)
			head_a.position = Vector3(0.0, 0.38, 0.0)
			a_root.add_child(head_a)
			var fletch := _mk_box(Vector3(0.16, 0.14, 0.04), Color("#F6F2EA"), 0.65)
			fletch.position = Vector3(0.0, -0.32, 0.0)
			a_root.add_child(fletch)
		return

	# 6f. Bastón de Prisma 3D (148)
	if item_id == 148:
		var st_shaft := _mk_box(Vector3(0.09, 0.80, 0.09), Color("#36264A"), 0.45)
		st_shaft.position = Vector3(0.0, -0.10, 0.0)
		_craft_item_pivot.add_child(st_shaft)
		var st_ring := _mk_box(Vector3(0.18, 0.08, 0.18), Color("#E5C267"), 0.28)
		st_ring.position = Vector3(0.0, 0.22, 0.0)
		_craft_item_pivot.add_child(st_ring)
		var st_orb := _mk_emissive_box(Vector3(0.24, 0.24, 0.24), Color("#5CF8FF"), 2.4)
		st_orb.position = Vector3(0.0, 0.42, 0.0)
		st_orb.rotation_degrees = Vector3(35.0, 45.0, 20.0)
		_craft_item_pivot.add_child(st_orb)
		return

	# 6g. Palos de Madera 3D (24)
	if item_id == 24:
		var s_ang: Array = [[-22.0, Vector3(-0.08, 0.0, 0.04)], [16.0, Vector3(0.08, -0.02, -0.04)], [-4.0, Vector3(0.0, 0.03, 0.0)]]
		for sa_raw in s_ang:
			var sa: Array = sa_raw
			var st_m := _mk_box(Vector3(0.09, 0.72, 0.09), wood_c, 0.82)
			st_m.position = sa[1]
			st_m.rotation_degrees = Vector3(0.0, 0.0, float(sa[0]))
			_craft_item_pivot.add_child(st_m)
		return

	# 7. Armaduras 3D con relieve, biseles y ribetes dorados/metálicos (Casco, Peto, Pantalón, Botas)
	if item_id >= 130 and item_id <= 145:
		var trim_c: Color = Color("#E8C45A") if item_id >= 138 else col_m.lightened(0.26)
		var dark_trim: Color = col_m.darkened(0.32)
		var slot_mod: int = (item_id - 130) % 4
		if slot_mod == 0: # Casco con visera y cresta 3D
			var hm := _mk_box(Vector3(0.54, 0.44, 0.54), col_m, 0.34)
			_craft_item_pivot.add_child(hm)
			var hm_rim := _mk_box(Vector3(0.58, 0.08, 0.58), trim_c, 0.28)
			hm_rim.position = Vector3(0.0, -0.14, 0.0)
			_craft_item_pivot.add_child(hm_rim)
			var hm_visor := _mk_box(Vector3(0.36, 0.14, 0.08), dark_trim, 0.45)
			hm_visor.position = Vector3(0.0, -0.02, 0.25)
			_craft_item_pivot.add_child(hm_visor)
			var hm_crest := _mk_box(Vector3(0.10, 0.12, 0.48), trim_c, 0.26)
			hm_crest.position = Vector3(0.0, 0.25, 0.0)
			_craft_item_pivot.add_child(hm_crest)
		elif slot_mod == 1: # Peto con placa pectoral, hombreras biseladas y ribete
			var ch := _mk_box(Vector3(0.54, 0.62, 0.30), col_m, 0.34)
			_craft_item_pivot.add_child(ch)
			var plate := _mk_box(Vector3(0.42, 0.34, 0.34), col_m.lightened(0.16), 0.26)
			plate.position = Vector3(0.0, 0.08, 0.0)
			_craft_item_pivot.add_child(plate)
			var crest := _mk_box(Vector3(0.16, 0.18, 0.37), trim_c, 0.24)
			crest.position = Vector3(0.0, 0.08, 0.0)
			_craft_item_pivot.add_child(crest)
			var belt_ch := _mk_box(Vector3(0.56, 0.10, 0.33), dark_trim, 0.48)
			belt_ch.position = Vector3(0.0, -0.22, 0.0)
			_craft_item_pivot.add_child(belt_ch)
			var sl := _mk_box(Vector3(0.22, 0.22, 0.28), col_m.lightened(0.10), 0.32)
			sl.position = Vector3(-0.35, 0.18, 0.0)
			_craft_item_pivot.add_child(sl)
			var sr := _mk_box(Vector3(0.22, 0.22, 0.28), col_m.lightened(0.10), 0.32)
			sr.position = Vector3(0.35, 0.18, 0.0)
			_craft_item_pivot.add_child(sr)
			var sl_t := _mk_box(Vector3(0.24, 0.06, 0.30), trim_c, 0.26)
			sl_t.position = Vector3(-0.35, 0.28, 0.0)
			_craft_item_pivot.add_child(sl_t)
			var sr_t := _mk_box(Vector3(0.24, 0.06, 0.30), trim_c, 0.26)
			sr_t.position = Vector3(0.35, 0.28, 0.0)
			_craft_item_pivot.add_child(sr_t)
		elif slot_mod == 2: # Pantalón con cinturón, hebilla y rodilleras
			var waist := _mk_box(Vector3(0.52, 0.18, 0.30), dark_trim, 0.42)
			waist.position = Vector3(0.0, 0.22, 0.0)
			_craft_item_pivot.add_child(waist)
			var buck := _mk_box(Vector3(0.14, 0.12, 0.34), trim_c, 0.28)
			buck.position = Vector3(0.0, 0.22, 0.0)
			_craft_item_pivot.add_child(buck)
			var ll := _mk_box(Vector3(0.20, 0.46, 0.24), col_m, 0.38)
			ll.position = Vector3(-0.14, -0.08, 0.0)
			_craft_item_pivot.add_child(ll)
			var lr := _mk_box(Vector3(0.20, 0.46, 0.24), col_m, 0.38)
			lr.position = Vector3(0.14, -0.08, 0.0)
			_craft_item_pivot.add_child(lr)
			var kl := _mk_box(Vector3(0.23, 0.12, 0.27), trim_c, 0.30)
			kl.position = Vector3(-0.14, -0.06, 0.01)
			_craft_item_pivot.add_child(kl)
			var kr := _mk_box(Vector3(0.23, 0.12, 0.27), trim_c, 0.30)
			kr.position = Vector3(0.14, -0.06, 0.01)
			_craft_item_pivot.add_child(kr)
		else: # Botas con ribete superior y suela reforzada
			var bl := _mk_box(Vector3(0.22, 0.34, 0.30), col_m, 0.38)
			bl.position = Vector3(-0.16, -0.04, 0.0)
			_craft_item_pivot.add_child(bl)
			var br := _mk_box(Vector3(0.22, 0.34, 0.30), col_m, 0.38)
			br.position = Vector3(0.16, -0.04, 0.0)
			_craft_item_pivot.add_child(br)
			var cl := _mk_box(Vector3(0.25, 0.08, 0.32), trim_c, 0.28)
			cl.position = Vector3(-0.16, 0.12, 0.0)
			_craft_item_pivot.add_child(cl)
			var cr := _mk_box(Vector3(0.25, 0.08, 0.32), trim_c, 0.28)
			cr.position = Vector3(0.16, 0.12, 0.0)
			_craft_item_pivot.add_child(cr)
			var sl_b := _mk_box(Vector3(0.24, 0.07, 0.33), dark_trim, 0.65)
			sl_b.position = Vector3(-0.16, -0.22, 0.01)
			_craft_item_pivot.add_child(sl_b)
			var sr_b := _mk_box(Vector3(0.24, 0.07, 0.33), dark_trim, 0.65)
			sr_b.position = Vector3(0.16, -0.22, 0.01)
			_craft_item_pivot.add_child(sr_b)
		return

	# 7b. Botas de Viento (149): botas esmeralda-doradas con alas blancas esculpidas en 3D
	if item_id == 149:
		var emerald := Color("#2EC48A")
		var gold := Color("#F4C858")
		var wing := Color("#F6FAFF")
		var sole := Color("#1E362E")
		for side_x in [-0.17, 0.17]:
			var sx: float = float(side_x)
			var sgn: float = -1.0 if sx < 0.0 else 1.0
			var boot := _mk_box(Vector3(0.22, 0.36, 0.30), emerald, 0.32)
			boot.position = Vector3(sx, -0.02, 0.0)
			_craft_item_pivot.add_child(boot)
			var cuff := _mk_box(Vector3(0.25, 0.08, 0.32), gold, 0.25)
			cuff.position = Vector3(sx, 0.14, 0.0)
			_craft_item_pivot.add_child(cuff)
			var bs := _mk_box(Vector3(0.24, 0.07, 0.33), sole, 0.65)
			bs.position = Vector3(sx, -0.20, 0.01)
			_craft_item_pivot.add_child(bs)
			var w1 := _mk_box(Vector3(0.06, 0.22, 0.26), wing, 0.28)
			w1.position = Vector3(sx + sgn * 0.15, 0.08, -0.08)
			w1.rotation_degrees = Vector3(18.0, 0.0, -sgn * 22.0)
			_craft_item_pivot.add_child(w1)
			var w2 := _mk_box(Vector3(0.05, 0.14, 0.20), Color("#D4F4FF"), 0.25)
			w2.position = Vector3(sx + sgn * 0.20, 0.18, -0.14)
			w2.rotation_degrees = Vector3(26.0, 0.0, -sgn * 30.0)
			_craft_item_pivot.add_child(w2)
		return

	# 7c. Amuleto Aéreo (150): medallón dorado con núcleo celeste brillante y alas finas
	if item_id == 150:
		var gold_a := Color("#F4C858")
		var gold_d := Color("#B88928")
		var gem := _mk_emissive_box(Vector3(0.26, 0.32, 0.14), Color("#6CEEFF"), 1.35)
		gem.rotation_degrees = Vector3(0.0, 0.0, 45.0)
		_craft_item_pivot.add_child(gem)
		var rim_t := _mk_box(Vector3(0.42, 0.08, 0.18), gold_a, 0.22)
		rim_t.position = Vector3(0.0, 0.24, 0.0)
		_craft_item_pivot.add_child(rim_t)
		var rim_b := _mk_box(Vector3(0.42, 0.08, 0.18), gold_a, 0.22)
		rim_b.position = Vector3(0.0, -0.24, 0.0)
		_craft_item_pivot.add_child(rim_b)
		var rim_l := _mk_box(Vector3(0.08, 0.44, 0.18), gold_a, 0.22)
		rim_l.position = Vector3(-0.21, 0.0, 0.0)
		_craft_item_pivot.add_child(rim_l)
		var rim_r := _mk_box(Vector3(0.08, 0.44, 0.18), gold_a, 0.22)
		rim_r.position = Vector3(0.21, 0.0, 0.0)
		_craft_item_pivot.add_child(rim_r)
		var chain_l := _mk_box(Vector3(0.05, 0.24, 0.05), gold_d, 0.30)
		chain_l.position = Vector3(-0.10, 0.36, 0.0)
		chain_l.rotation_degrees = Vector3(0.0, 0.0, -24.0)
		_craft_item_pivot.add_child(chain_l)
		var chain_r := _mk_box(Vector3(0.05, 0.24, 0.05), gold_d, 0.30)
		chain_r.position = Vector3(0.10, 0.36, 0.0)
		chain_r.rotation_degrees = Vector3(0.0, 0.0, 24.0)
		_craft_item_pivot.add_child(chain_r)
		return

	# 8. Bloque / Estación / Ítem genérico 3D con la textura real del ítem en todas sus caras
	var cube := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.68, 0.68, 0.68)
	cube.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = TexFactory.get_item_icon(item_id)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.68
	cube.material_override = mat
	_craft_item_pivot.add_child(cube)

func _mk_box(sz: Vector3, col: Color, rough: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mi.material_override = mat
	return mi

func _mk_emissive_box(sz: Vector3, col: Color, energy: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.3
	mi.material_override = mat
	return mi

func _set_mesh_color(mi: MeshInstance3D, col: Color) -> void:
	if mi != null and mi.material_override is StandardMaterial3D:
		(mi.material_override as StandardMaterial3D).albedo_color = col

func _armor_tier_color(item_id: int) -> Color:
	if item_id >= 130 and item_id <= 133: return Color("#9A6536") # Cuero Hytale
	if item_id >= 134 and item_id <= 137: return Color("#B6C2CE") # Hierro
	if item_id >= 138 and item_id <= 141: return Color("#5C6B7E") # Acero
	if item_id >= 142 and item_id <= 145: return Color("#78D4EC") # Titanio
	return Color("#7D5026")

func _sync_3d_character() -> void:
	if player == null or _char_meshes.is_empty():
		return
	var h_id: int = int(player.equipped_armor.get("head", 0))
	var c_id: int = int(player.equipped_armor.get("chest", 0))
	var l_id: int = int(player.equipped_armor.get("legs", 0))
	var f_id: int = int(player.equipped_armor.get("feet", 0))

	var helm: MeshInstance3D = _char_meshes["helm"]
	var helm_trim: MeshInstance3D = _char_meshes["helm_trim"]
	helm.visible = h_id > 0
	helm_trim.visible = h_id > 0
	if h_id > 0:
		_set_mesh_color(helm, _armor_tier_color(h_id))

	var chest: MeshInstance3D = _char_meshes["chest"]
	var shld_l: MeshInstance3D = _char_meshes["shld_l"]
	var shld_r: MeshInstance3D = _char_meshes["shld_r"]
	chest.visible = c_id > 0
	shld_l.visible = c_id > 0
	shld_r.visible = c_id > 0
	if c_id > 0:
		var cc: Color = _armor_tier_color(c_id)
		_set_mesh_color(chest, cc)
		_set_mesh_color(shld_l, cc)
		_set_mesh_color(shld_r, cc)

	var leg_col: Color = _armor_tier_color(l_id) if l_id > 0 else Color("#3A3846")
	_set_mesh_color(_char_meshes["leg_l"], leg_col)
	_set_mesh_color(_char_meshes["leg_r"], leg_col)
	var knee_col: Color = _armor_tier_color(l_id).lightened(0.12) if l_id > 0 else Color("#8B5C2E")
	_set_mesh_color(_char_meshes["knee_l"], knee_col)
	_set_mesh_color(_char_meshes["knee_r"], knee_col)

	var boot_col: Color = _armor_tier_color(f_id) if f_id > 0 else Color("#7D5026")
	_set_mesh_color(_char_meshes["boot_l"], boot_col)
	_set_mesh_color(_char_meshes["boot_r"], boot_col)
	var cuff_col: Color = _armor_tier_color(f_id).lightened(0.18) if f_id > 0 else Color("#B88642")
	_set_mesh_color(_char_meshes["cuff_l"], cuff_col)
	_set_mesh_color(_char_meshes["cuff_r"], cuff_col)

	var sh_m: MeshInstance3D = _char_meshes["shield"]
	sh_m.visible = (player.equipped_shield == 88)

	var wep_m: MeshInstance3D = _char_meshes["weapon"]
	var sel_id: int = 0
	if player.selected_slot >= 0 and player.selected_slot < player.inventory.size():
		var it: Dictionary = player.inventory[player.selected_slot]
		if GameState.creative_mode or int(it.get("count", 0)) > 0:
			sel_id = int(it.get("id", 0))
	var is_tool_wep: bool = (sel_id >= 60 and sel_id <= 89) or (sel_id >= 110 and sel_id <= 126) or sel_id == 148
	wep_m.visible = is_tool_wep
	if is_tool_wep:
		_set_mesh_color(wep_m, _material_tier_color(sel_id))

func _on_character_vp_input(event: InputEvent) -> void:
	if _char_pivot == null:
		return
	if event is InputEventScreenTouch:
		var ev_t := event as InputEventScreenTouch
		if ev_t.pressed:
			_char_dragging = true
			_char_drag_id = ev_t.index
		elif ev_t.index == _char_drag_id:
			_char_dragging = false
			_char_drag_id = -1
	elif event is InputEventScreenDrag:
		var ev_d := event as InputEventScreenDrag
		if _char_dragging and ev_d.index == _char_drag_id:
			_char_pivot.rotation.y += ev_d.relative.x * 0.015
	elif event is InputEventMouseButton:
		var ev_mb := event as InputEventMouseButton
		if ev_mb.button_index == MOUSE_BUTTON_LEFT:
			_char_dragging = ev_mb.pressed
	elif event is InputEventMouseMotion and _char_dragging:
		var ev_mm := event as InputEventMouseMotion
		_char_pivot.rotation.y += ev_mm.relative.x * 0.015

func _update_left_tabs() -> void:
	var eq_active: bool = (_left_mode == "equip")
	_equip_view.visible = eq_active
	_bestiary_scroll.visible = not eq_active
	_tab_craft_btn.add_theme_stylebox_override("normal", _make_box(COL_GOLD_BG if eq_active else COL_SLOT, COL_GOLD if eq_active else COL_BORDER, 2 if eq_active else 1, 10))
	_tab_bestiary_btn.add_theme_stylebox_override("normal", _make_box(COL_GOLD_BG if not eq_active else COL_SLOT, COL_GOLD if not eq_active else COL_BORDER, 2 if not eq_active else 1, 10))
	if not eq_active:
		_refresh_bestiary()

func _refresh_bestiary() -> void:
	for c in _bestiary_list.get_children():
		c.queue_free()
	var entries: Array = [
		{ "key": "sporeling", "name": "Esporín", "tag": "Día • Territorial", "lore": "Hongo-slime de praderas y bosques. Suelta esporas y esencia natural." },
		{ "key": "oreback", "name": "Escarabajo de Mena", "tag": "Día • Acorazado", "lore": "Caparazón metálico de cobre o hierro. Suelta menas al ser derrotado." },
		{ "key": "prism_stalker", "name": "Acechador de Prisma", "tag": "Noche • Resonante", "lore": "Depredador veloz de ojos cian. Suelta esquirlas de prisma." },
		{ "key": "ash_wraith", "name": "Espectro de Ceniza", "tag": "Noche • Flotante", "lore": "Entidad que flota entre sombras y lanza proyectiles resonantes." },
		{ "key": "stone_sentinel", "name": "Centinela de Roca", "tag": "Cuevas / Ruinas", "lore": "Guardián pesado de piedra antigua con golpes devastadores." },
		{ "key": "tvelkron", "name": "Tvelkron (Jefe)", "tag": "Santuario >120m", "lore": "Titán de la Fractura del Prisma con 2 fases de combate." }
	]
	for e_raw in entries:
		var e: Dictionary = e_raw
		var k: String = str(e["key"])
		var kills: int = int(GameState.bestiary_kills.get(k, 0))
		var row_p := PanelContainer.new()
		row_p.add_theme_stylebox_override("panel", _make_box(COL_SLOT_DARK, COL_GOLD if kills > 0 else COL_BORDER, 1, 5))
		_bestiary_list.add_child(row_p)

		var rm := MarginContainer.new()
		rm.add_theme_constant_override("margin_left", 8)
		rm.add_theme_constant_override("margin_right", 8)
		rm.add_theme_constant_override("margin_top", 5)
		rm.add_theme_constant_override("margin_bottom", 5)
		row_p.add_child(rm)

		var rv := VBoxContainer.new()
		rv.add_theme_constant_override("separation", 2)
		rm.add_child(rv)

		var h1 := Label.new()
		h1.text = "%s  •  Derrotados: %d" % [str(e["name"]), kills]
		h1.add_theme_font_size_override("font_size", 13)
		h1.add_theme_color_override("font_color", COL_GOLD if kills > 0 else COL_TEXT)
		rv.add_child(h1)

		var h2 := Label.new()
		h2.text = "%s — %s" % [str(e["tag"]), str(e["lore"])]
		h2.add_theme_font_size_override("font_size", 11)
		h2.add_theme_color_override("font_color", COL_MUTED)
		h2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rv.add_child(h2)

func refresh_all() -> void:
	if player == null:
		return
	_refresh_equipment()
	_refresh_inventory_grid()
	_refresh_crafting()
	_sync_3d_character()
	if _left_mode == "bestiary":
		_refresh_bestiary()

func _refresh_equipment() -> void:
	for skey_raw in _armor_btns.keys():
		var skey: String = str(skey_raw)
		var btn: Button = _armor_btns[skey]
		var iid: int = int(player.equipped_armor.get(skey, 0))
		var ico: TextureRect = btn.get_node("Icon") as TextureRect
		var hint: Label = btn.get_node("Hint") as Label
		if iid > 0:
			ico.texture = TexFactory.get_item_icon(iid)
			ico.visible = true
			hint.visible = false
			btn.add_theme_stylebox_override("normal", _make_box(Color("#1A2A40"), COL_GOLD, 1, 5))
		else:
			ico.texture = null
			ico.visible = false
			hint.visible = true
			btn.add_theme_stylebox_override("normal", _make_box(COL_SLOT, COL_BORDER, 1, 5))

	var sh_ico: TextureRect = _shield_slot_btn.get_node("Icon") as TextureRect
	var sh_hint: Label = _shield_slot_btn.get_node("Hint") as Label
	if player.equipped_shield > 0:
		sh_ico.texture = TexFactory.get_item_icon(player.equipped_shield)
		sh_ico.visible = true
		sh_hint.visible = false
		_shield_slot_btn.add_theme_stylebox_override("normal", _make_box(Color("#1A2A40"), COL_GOLD, 2, 5))
	else:
		sh_ico.texture = null
		sh_ico.visible = false
		sh_hint.visible = true
		_shield_slot_btn.add_theme_stylebox_override("normal", _make_box(COL_SLOT, COL_BORDER, 1, 5))

	for ai in range(_acc_btns.size()):
		var ab: Button = _acc_btns[ai]
		var aid: int = player.accessories[ai] if ai < player.accessories.size() else 0
		var a_ico: TextureRect = ab.get_node("Icon") as TextureRect
		var a_hint: Label = ab.get_node("Hint") as Label
		if aid > 0:
			a_ico.texture = TexFactory.get_item_icon(aid)
			a_ico.visible = true
			a_hint.visible = false
			ab.add_theme_stylebox_override("normal", _make_box(Color("#1A2A40"), COL_GOLD, 1, 5))
		else:
			a_ico.texture = null
			a_ico.visible = false
			a_hint.visible = true
			ab.add_theme_stylebox_override("normal", _make_box(COL_SLOT, COL_BORDER, 1, 5))

	_stat_hp_lbl.text = "%d/%d" % [int(roundf(player.hp)), int(roundf(player.max_hp))]
	_stat_spd_lbl.text = "%d  /  %d%%" % [player.get_total_damage_stat(), player.get_move_speed_pct()]
	_stat_mana_lbl.text = "%d/%d" % [int(roundf(player.mana)), int(roundf(player.max_mana))]
	_stat_def_lbl.text = "%d%%" % player.get_armor_defense_pct()

func _refresh_inventory_grid() -> void:
	for i in range(mini(_slot_btns.size(), player.inventory.size())):
		var btn: Button = _slot_btns[i]
		if btn == null:
			continue
		var it: Dictionary = player.inventory[i]
		var iid: int = int(it.get("id", 0))
		var cnt: int = int(it.get("count", 0))
		var ico: TextureRect = btn.get_node("Icon") as TextureRect
		var cnt_l: Label = btn.get_node("Count") as Label
		if iid > 0 and (cnt > 0 or GameState.creative_mode):
			ico.texture = TexFactory.get_item_icon(iid)
			ico.visible = true
			cnt_l.text = "∞" if GameState.creative_mode else (str(cnt) if cnt > 1 else "")
		else:
			ico.texture = null
			ico.visible = false
			cnt_l.text = ""
		var is_sel: bool = (i == _selected_inv_slot)
		var is_active_hb: bool = (i == player.selected_slot)
		var border_c: Color = COL_GOLD if (is_sel or is_active_hb) else Color(0.05, 0.08, 0.12, 0.95)
		var bw: int = 2 if (is_sel or is_active_hb) else 1
		var bg_c: Color = Color("#1F3046") if is_sel else COL_SLOT
		btn.add_theme_stylebox_override("normal", _make_box(bg_c, border_c, bw, 3))
		if i < _hb_dots.size():
			_hb_dots[i].visible = is_active_hb

	if _selected_inv_slot >= 0 and _selected_inv_slot < player.inventory.size():
		var sit: Dictionary = player.inventory[_selected_inv_slot]
		var siid: int = int(sit.get("id", 0))
		if siid > 0:
			var extra_tip: String = ""
			if player.is_armor_item(siid) or player.is_shield_item(siid) or player.is_accessory_item(siid):
				extra_tip = " (toca de nuevo para equipar)"
			_sel_info_lbl.text = "%s%s" % [TexFactory.get_item_name(siid), extra_tip]
		else:
			_sel_info_lbl.text = ""
	else:
		_sel_info_lbl.text = ""

func _on_inv_slot_pressed(idx: int) -> void:
	if player == null or idx < 0 or idx >= player.inventory.size():
		return
	if _selected_inv_slot == -1:
		var it: Dictionary = player.inventory[idx]
		if int(it.get("id", 0)) > 0 and (int(it.get("count", 0)) > 0 or GameState.creative_mode):
			_selected_inv_slot = idx
			if idx < PlayerController.HOTBAR_SIZE:
				player.select_slot(idx)
			GameState.play_sfx("pop")
		elif idx < PlayerController.HOTBAR_SIZE:
			player.select_slot(idx)
		refresh_all()
		return
	if _selected_inv_slot == idx:
		var it2: Dictionary = player.inventory[idx]
		var iid2: int = int(it2.get("id", 0))
		if player.is_armor_item(iid2):
			player.equip_armor_from_slot(idx)
		elif player.is_shield_item(iid2):
			player.equip_shield_from_slot(idx)
		elif player.is_accessory_item(iid2):
			player.equip_accessory_from_slot(idx)
		_selected_inv_slot = -1
		refresh_all()
		return
	var a_it: Dictionary = player.inventory[_selected_inv_slot]
	var b_it: Dictionary = player.inventory[idx]
	if int(a_it.get("id", 0)) == int(b_it.get("id", 0)) and int(a_it.get("id", 0)) > 0 and not GameState.creative_mode:
		b_it["count"] = int(b_it.get("count", 0)) + int(a_it.get("count", 0))
		player.inventory[_selected_inv_slot] = { "id": 0, "count": 0 }
		player.emit_signal("inventory_changed")
	else:
		player.swap_slots(_selected_inv_slot, idx)
	GameState.play_sfx("pop")
	_selected_inv_slot = -1
	refresh_all()

func _on_armor_slot_pressed(skey: String) -> void:
	if player == null:
		return
	if _selected_inv_slot >= 0 and _selected_inv_slot < player.inventory.size():
		var iid: int = int(player.inventory[_selected_inv_slot].get("id", 0))
		if player.is_armor_item(iid) and player.get_armor_slot_key(iid) == skey:
			player.equip_armor_from_slot(_selected_inv_slot)
			_selected_inv_slot = -1
			refresh_all()
			return
	player.unequip_armor_slot(skey)
	refresh_all()

func _on_shield_slot_pressed() -> void:
	if player == null:
		return
	if _selected_inv_slot >= 0 and _selected_inv_slot < player.inventory.size():
		var iid: int = int(player.inventory[_selected_inv_slot].get("id", 0))
		if player.is_shield_item(iid):
			player.equip_shield_from_slot(_selected_inv_slot)
			_selected_inv_slot = -1
			refresh_all()
			return
	player.unequip_shield()
	refresh_all()

func _on_accessory_slot_pressed(acc_idx: int) -> void:
	if player == null:
		return
	if _selected_inv_slot >= 0 and _selected_inv_slot < player.inventory.size():
		var iid: int = int(player.inventory[_selected_inv_slot].get("id", 0))
		if player.is_accessory_item(iid):
			player.equip_accessory_from_slot(_selected_inv_slot)
			_selected_inv_slot = -1
			refresh_all()
			return
	player.unequip_accessory(acc_idx)
	refresh_all()

func _recipe_matches_cat(rec: Dictionary) -> bool:
	if _craft_cat == "all":
		return true
	var out_id: int = int(rec.get("out", 0))
	var rcat: String = str(rec.get("cat", "blocks"))
	if _craft_cat == "stations":
		return out_id in [29, 90, 91, 92, 93, 94, 95, 96, 109]
	if _craft_cat == "armor":
		return (out_id >= 130 and out_id <= 145) or out_id == 88 or out_id == 149 or out_id == 150 or out_id == 151
	if _craft_cat == "tools":
		return rcat == "tools" and out_id != 88
	if _craft_cat == "blocks":
		return rcat == "blocks" and not (out_id in [90, 91, 92, 109])
	return true

func _max_craftable_times(rec: Dictionary) -> int:
	if player == null:
		return 0
	if GameState.creative_mode:
		return 99
	var cost: Array = rec.get("cost", [])
	var max_n: int = 999
	for c_raw in cost:
		var c: Array = c_raw
		var need: int = int(c[1])
		if need <= 0:
			continue
		var have: int = player.count_item(int(c[0]))
		max_n = mini(max_n, have / need)
	return maxi(0, max_n)

func _refresh_crafting() -> void:
	for ck_raw in _cat_btns.keys():
		var ck: String = str(ck_raw)
		var cb: Button = _cat_btns[ck]
		var act: bool = (ck == _craft_cat)
		cb.add_theme_stylebox_override("normal", _make_box(COL_GOLD_BG if act else COL_SLOT_DARK, COL_GOLD if act else COL_BORDER, 2 if act else 1, 5))

	for child in _recipe_grid.get_children():
		child.queue_free()

	var matching_indices: Array[int] = []
	var craftable_first: Array[int] = []
	var locked_after: Array[int] = []
	for ri in range(_recipes.size()):
		var rec: Dictionary = _recipes[ri]
		if not _recipe_matches_cat(rec):
			continue
		if _max_craftable_times(rec) > 0:
			craftable_first.append(ri)
		else:
			locked_after.append(ri)
	for ri_c: int in craftable_first:
		matching_indices.append(ri_c)
	for ri_l: int in locked_after:
		matching_indices.append(ri_l)

	if not matching_indices.is_empty() and not matching_indices.has(_selected_recipe_idx):
		_selected_recipe_idx = matching_indices[0]

	for ri_idx: int in matching_indices:
		var rec: Dictionary = _recipes[ri_idx]
		var out_id: int = int(rec["out"])
		var can_c: bool = _max_craftable_times(rec) > 0
		var is_sel: bool = (ri_idx == _selected_recipe_idx)

		var rb := Button.new()
		rb.custom_minimum_size = Vector2(56, 56)
		rb.clip_contents = true
		var b_col: Color = COL_GOLD if is_sel else (Color("#3C4D63") if can_c else Color(0.14, 0.19, 0.26, 0.72))
		var bg_c: Color = Color("#243A54") if is_sel else (Color("#172638") if can_c else COL_SLOT_DARK)
		rb.add_theme_stylebox_override("normal", _make_box(bg_c, b_col, 2 if is_sel else 1, 4))

		var ico := TextureRect.new()
		ico.set_anchors_preset(Control.PRESET_FULL_RECT)
		ico.offset_left = 7
		ico.offset_top = 7
		ico.offset_right = -7
		ico.offset_bottom = -7
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ico.texture = TexFactory.get_item_icon(out_id)
		ico.modulate = Color(1.08, 1.08, 1.08, 1.0) if can_c else Color(0.62, 0.68, 0.76, 0.86)
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rb.add_child(ico)

		var qty_i: int = int(rec.get("qty", 1))
		if qty_i > 1:
			var ql := Label.new()
			ql.text = str(qty_i)
			ql.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			ql.offset_left = -28
			ql.offset_top = -18
			ql.offset_right = -4
			ql.offset_bottom = -2
			ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			ql.add_theme_font_size_override("font_size", 11)
			ql.add_theme_color_override("font_color", Color.WHITE if can_c else COL_MUTED)
			ql.add_theme_color_override("font_outline_color", Color.BLACK)
			ql.add_theme_constant_override("outline_size", 3)
			ql.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rb.add_child(ql)

		var cap_idx: int = ri_idx
		rb.pressed.connect(func() -> void:
			_selected_recipe_idx = cap_idx
			_refresh_crafting()
		)
		_recipe_grid.add_child(rb)

	_refresh_recipe_card()

func _refresh_recipe_card() -> void:
	for c in _card_ing_box.get_children():
		c.queue_free()
	if _selected_recipe_idx < 0 or _selected_recipe_idx >= _recipes.size():
		_card_title.text = "SIN RECETA"
		_rebuild_3d_craft_preview(0)
		_set_craft_buttons_state(0)
		return
	var rec: Dictionary = _recipes[_selected_recipe_idx]
	var out_id: int = int(rec["out"])
	var qty_out: int = int(rec.get("qty", 1))
	_rebuild_3d_craft_preview(out_id)
	var base_name: String = str(rec.get("label", TexFactory.get_item_name(out_id))).to_upper()
	_card_title.text = "%s%s" % [base_name, (" (x%d)" % qty_out) if qty_out > 1 else ""]

	var cost: Array = rec.get("cost", [])
	for c_raw in cost:
		var c: Array = c_raw
		var cid: int = int(c[0])
		var need: int = int(c[1])
		var have: int = 999 if GameState.creative_mode else player.count_item(cid)
		var ok: bool = have >= need

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_card_ing_box.add_child(row)

		var i_ico := TextureRect.new()
		i_ico.custom_minimum_size = Vector2(30, 30)
		i_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		i_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		i_ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		i_ico.texture = TexFactory.get_item_icon(cid)
		row.add_child(i_ico)

		var txt_col := VBoxContainer.new()
		txt_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_col.add_theme_constant_override("separation", 0)
		row.add_child(txt_col)

		var i_name := Label.new()
		i_name.text = TexFactory.get_item_name(cid)
		i_name.add_theme_font_size_override("font_size", 12)
		i_name.add_theme_color_override("font_color", COL_TEXT)
		txt_col.add_child(i_name)

		var i_cnt := Label.new()
		i_cnt.text = "%s/%d" % ["∞" if GameState.creative_mode else str(have), need]
		i_cnt.add_theme_font_size_override("font_size", 11)
		i_cnt.add_theme_color_override("font_color", COL_OK if ok else COL_BAD)
		txt_col.add_child(i_cnt)

	var max_n: int = _max_craftable_times(rec)
	_set_craft_buttons_state(max_n)

func _set_craft_buttons_state(max_n: int) -> void:
	var can1: bool = max_n >= 1
	var can5: bool = max_n >= 5
	_btn_craft_1.disabled = not can1
	_btn_craft_5.disabled = not can5
	_btn_craft_all.disabled = not can1
	var act_bg := Color("#2B8A5E")
	var act_hov := Color("#36A370")
	var act_bdr := Color("#F4C858")
	var dis_bg := Color("#232B36")
	var dis_bdr := Color("#3A4656")
	_btn_craft_1.add_theme_stylebox_override("normal", _make_box(act_bg if can1 else dis_bg, act_bdr if can1 else dis_bdr, 2 if can1 else 1, 5))
	_btn_craft_1.add_theme_stylebox_override("hover", _make_box(act_hov if can1 else dis_bg, act_bdr if can1 else dis_bdr, 2 if can1 else 1, 5))
	_btn_craft_1.add_theme_stylebox_override("disabled", _make_box(dis_bg, dis_bdr, 1, 5))
	_btn_craft_1.add_theme_color_override("font_color", Color("#FFFDF6") if can1 else Color("#7A8696"))
	_btn_craft_1.add_theme_color_override("font_disabled_color", Color("#6B7787"))
	_btn_craft_5.add_theme_stylebox_override("normal", _make_box(Color("#2D5670") if can5 else dis_bg, act_bdr if can5 else dis_bdr, 1, 4))
	_btn_craft_5.add_theme_stylebox_override("disabled", _make_box(dis_bg, dis_bdr, 1, 4))
	_btn_craft_all.add_theme_stylebox_override("normal", _make_box(Color("#2D5670") if can1 else dis_bg, act_bdr if can1 else dis_bdr, 1, 4))
	_btn_craft_all.add_theme_stylebox_override("disabled", _make_box(dis_bg, dis_bdr, 1, 4))

func _do_craft_selected(times: int) -> void:
	if player == null or _selected_recipe_idx < 0 or _selected_recipe_idx >= _recipes.size():
		return
	var rec: Dictionary = _recipes[_selected_recipe_idx]
	var max_n: int = _max_craftable_times(rec)
	var actual: int = mini(times, max_n)
	if actual <= 0:
		GameState.play_sfx("hit")
		return
	var cost: Array = rec.get("cost", [])
	if not GameState.creative_mode:
		for c_raw in cost:
			var c: Array = c_raw
			player.consume_item(int(c[0]), int(c[1]) * actual)
	var out_id: int = int(rec["out"])
	var total_qty: int = int(rec.get("qty", 1)) * actual
	player.add_item(out_id, total_qty)
	GameState.play_sfx("craft")
	player.emit_signal("notify_corner", "Crafteado: %s x%d" % [TexFactory.get_item_name(out_id), total_qty])
	refresh_all()
