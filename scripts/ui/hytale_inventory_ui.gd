extends PanelContainer
class_name HytaleInventoryUI

signal close_requested()

const COL_BG := Color(0.06, 0.08, 0.12, 0.94)
const COL_SUBPANEL := Color(0.045, 0.062, 0.095, 0.95)
const COL_SLOT := Color(0.032, 0.044, 0.070, 0.96)
const COL_BORDER := Color(0.28, 0.34, 0.44, 0.92)
const COL_GOLD := Color("#D4AF37")
const COL_GOLD_SOFT := Color(0.83, 0.69, 0.22, 0.55)
const COL_TEXT := Color("#F0F4FC")
const COL_MUTED := Color("#9AA8BE")
const COL_OK := Color("#66E88A")
const COL_BAD := Color("#FF6B6B")

var player: PlayerController = null
var _recipes: Array = []

var _left_mode: String = "equip" # "equip" | "bestiary"
var _btn_tab_equip: Button = null
var _btn_tab_bestiary: Button = null
var _equip_view: VBoxContainer = null
var _bestiary_scroll: ScrollContainer = null
var _bestiary_list: VBoxContainer = null

# 3D Character Preview (SubViewport con own_world_3d = true)
var _vp_container: SubViewportContainer = null
var _sub_vp: SubViewport = null
var _char_pivot: Node3D = null
var _char_dragging: bool = false
var _char_drag_id: int = -1
var _char_last_x: float = 0.0
var _char_meshes: Dictionary = {}

# Equipment slot buttons
var _armor_btns: Dictionary = {} # "head"|"chest"|"legs"|"feet" -> Button
var _shield_slot_btn: Button = null
var _acc_btns: Array[Button] = []
var _stats_lbl: Label = null

# Crafting (2-Column Hytale Layout)
var _craft_cat: String = "all" # "all" | "tools" | "blocks" | "stations" | "armor"
var _cat_btns: Dictionary = {}
var _recipe_grid: GridContainer = null
var _selected_recipe_idx: int = 0
var _card_title: Label = null
var _card_icon: TextureRect = null
var _card_ing_box: VBoxContainer = null
var _btn_craft_1: Button = null
var _btn_craft_5: Button = null
var _btn_craft_all: Button = null

# Backpack (27 slots: 9..35) + Hotbar (9 slots: 0..8)
var _slot_btns: Array[Button] = []
var _selected_inv_slot: int = -1
var _sel_info_lbl: Label = null

func setup(p: PlayerController, recipes_ref: Array) -> void:
	player = p
	_recipes = recipes_ref
	_build_ui()
	refresh_all()

func _make_box(bg: Color, border: Color, bw: int = 1, rad: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	return sb

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 18
	offset_top = 14
	offset_right = -18
	offset_bottom = -14
	z_index = 40
	add_theme_stylebox_override("panel", _make_box(COL_BG, COL_BORDER, 2, 14))

	var root_m := MarginContainer.new()
	root_m.add_theme_constant_override("margin_left", 12)
	root_m.add_theme_constant_override("margin_right", 12)
	root_m.add_theme_constant_override("margin_top", 10)
	root_m.add_theme_constant_override("margin_bottom", 10)
	add_child(root_m)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	root_m.add_child(root_v)

	# === BARRA SUPERIOR ===
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	root_v.add_child(top_bar)

	var title := Label.new()
	title.text = "TERRALUM  •  EQUIPO, CRAFTEO E INVENTARIO"
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", COL_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title)

	var btn_sort := Button.new()
	btn_sort.text = "Ordenar"
	btn_sort.custom_minimum_size = Vector2(90, 34)
	btn_sort.add_theme_font_size_override("font_size", 13)
	btn_sort.add_theme_stylebox_override("normal", _make_box(COL_SUBPANEL, COL_BORDER, 1, 7))
	btn_sort.pressed.connect(func() -> void:
		if player != null:
			player.sort_inventory()
			_selected_inv_slot = -1
			refresh_all()
	)
	top_bar.add_child(btn_sort)

	var btn_stack := Button.new()
	btn_stack.text = "Apilar"
	btn_stack.custom_minimum_size = Vector2(82, 34)
	btn_stack.add_theme_font_size_override("font_size", 13)
	btn_stack.add_theme_stylebox_override("normal", _make_box(COL_SUBPANEL, COL_BORDER, 1, 7))
	btn_stack.pressed.connect(func() -> void:
		if player != null:
			player.quick_stack_to_nearby_chests()
			_selected_inv_slot = -1
			refresh_all()
	)
	top_bar.add_child(btn_stack)

	var btn_close := Button.new()
	btn_close.text = "X"
	btn_close.custom_minimum_size = Vector2(44, 38)
	btn_close.add_theme_font_size_override("font_size", 18)
	btn_close.add_theme_color_override("font_color", Color("#FFE8E8"))
	btn_close.add_theme_stylebox_override("normal", _make_box(Color("#4E1C24"), Color("#B84A58"), 2, 8))
	btn_close.pressed.connect(func() -> void:
		emit_signal("close_requested")
	)
	top_bar.add_child(btn_close)

	# === CUERPO PRINCIPAL DE 3 PANELES ===
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root_v.add_child(body)

	# --- PANEL IZQUIERDO: EQUIPO + MODELO 3D + STATS (+ BESTIARIO) ---
	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.36
	left_panel.add_theme_stylebox_override("panel", _make_box(COL_SUBPANEL, COL_BORDER, 1, 10))
	body.add_child(left_panel)

	var left_m := MarginContainer.new()
	left_m.add_theme_constant_override("margin_left", 8)
	left_m.add_theme_constant_override("margin_right", 8)
	left_m.add_theme_constant_override("margin_top", 8)
	left_m.add_theme_constant_override("margin_bottom", 8)
	left_panel.add_child(left_m)

	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 6)
	left_m.add_child(left_v)

	# Cabecera EQUIPO + pestaña compacta Bestiario
	var left_hdr := HBoxContainer.new()
	left_hdr.add_theme_constant_override("separation", 6)
	left_v.add_child(left_hdr)

	_btn_tab_equip = Button.new()
	_btn_tab_equip.text = "EQUIPO"
	_btn_tab_equip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_tab_equip.custom_minimum_size = Vector2(0, 32)
	_btn_tab_equip.add_theme_font_size_override("font_size", 13)
	_btn_tab_equip.pressed.connect(func() -> void:
		_left_mode = "equip"
		_update_left_tabs()
	)
	left_hdr.add_child(_btn_tab_equip)

	_btn_tab_bestiary = Button.new()
	_btn_tab_bestiary.text = "Bestiario"
	_btn_tab_bestiary.custom_minimum_size = Vector2(96, 32)
	_btn_tab_bestiary.add_theme_font_size_override("font_size", 13)
	_btn_tab_bestiary.pressed.connect(func() -> void:
		_left_mode = "bestiary"
		_update_left_tabs()
	)
	left_hdr.add_child(_btn_tab_bestiary)

	# Vista EQUIPO
	_equip_view = VBoxContainer.new()
	_equip_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_equip_view.add_theme_constant_override("separation", 6)
	left_v.add_child(_equip_view)

	var paperdoll_row := HBoxContainer.new()
	paperdoll_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	paperdoll_row.add_theme_constant_override("separation", 6)
	_equip_view.add_child(paperdoll_row)

	# Columna Izquierda: 4 slots de Armadura (Casco, Pechera, Pantalón, Botas)
	var armor_col := VBoxContainer.new()
	armor_col.add_theme_constant_override("separation", 6)
	armor_col.alignment = BoxContainer.ALIGNMENT_CENTER
	paperdoll_row.add_child(armor_col)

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
		var ab: Button = _create_equip_slot_btn(shint)
		ab.pressed.connect(func() -> void: _on_armor_slot_pressed(skey))
		armor_col.add_child(ab)
		_armor_btns[skey] = ab

	# Centro: Personaje 3D rotatorio en SubViewport propio
	var vp_frame := PanelContainer.new()
	vp_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vp_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vp_frame.add_theme_stylebox_override("panel", _make_box(Color(0.03, 0.045, 0.075, 0.98), COL_BORDER, 1, 8))
	paperdoll_row.add_child(vp_frame)

	_vp_container = SubViewportContainer.new()
	_vp_container.stretch = true
	_vp_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vp_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vp_container.gui_input.connect(_on_character_vp_input)
	vp_frame.add_child(_vp_container)

	_sub_vp = SubViewport.new()
	_sub_vp.own_world_3d = true
	_sub_vp.transparent_bg = true
	_sub_vp.msaa_3d = Viewport.MSAA_DISABLED
	_sub_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_sub_vp.size = Vector2i(220, 280)
	_vp_container.add_child(_sub_vp)

	_build_3d_character_stage()

	# Columna Derecha: Escudo + 3 Accesorios
	var right_eq_col := VBoxContainer.new()
	right_eq_col.add_theme_constant_override("separation", 6)
	right_eq_col.alignment = BoxContainer.ALIGNMENT_CENTER
	paperdoll_row.add_child(right_eq_col)

	_shield_slot_btn = _create_equip_slot_btn("ESCUDO")
	_shield_slot_btn.pressed.connect(_on_shield_slot_pressed)
	right_eq_col.add_child(_shield_slot_btn)

	_acc_btns.clear()
	for ai in range(3):
		var acc_idx: int = ai
		var acc_b: Button = _create_equip_slot_btn("ACC %d" % (ai + 1))
		acc_b.pressed.connect(func() -> void: _on_accessory_slot_pressed(acc_idx))
		right_eq_col.add_child(acc_b)
		_acc_btns.append(acc_b)

	# Bloque inferior: ESTADÍSTICAS
	var stats_box := PanelContainer.new()
	stats_box.add_theme_stylebox_override("panel", _make_box(COL_SLOT, COL_BORDER, 1, 8))
	_equip_view.add_child(stats_box)

	var stats_m := MarginContainer.new()
	stats_m.add_theme_constant_override("margin_left", 10)
	stats_m.add_theme_constant_override("margin_right", 10)
	stats_m.add_theme_constant_override("margin_top", 6)
	stats_m.add_theme_constant_override("margin_bottom", 6)
	stats_box.add_child(stats_m)

	var stats_v := VBoxContainer.new()
	stats_v.add_theme_constant_override("separation", 2)
	stats_m.add_child(stats_v)

	var stats_hdr := Label.new()
	stats_hdr.text = "ESTADÍSTICAS  (Arrastra el personaje para girar)"
	stats_hdr.add_theme_font_size_override("font_size", 11)
	stats_hdr.add_theme_color_override("font_color", COL_GOLD)
	stats_v.add_child(stats_hdr)

	_stats_lbl = Label.new()
	_stats_lbl.add_theme_font_size_override("font_size", 13)
	_stats_lbl.add_theme_color_override("font_color", COL_TEXT)
	_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_v.add_child(_stats_lbl)

	# Vista BESTIARIO (oculta por defecto)
	_bestiary_scroll = ScrollContainer.new()
	_bestiary_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bestiary_scroll.visible = false
	left_v.add_child(_bestiary_scroll)

	_bestiary_list = VBoxContainer.new()
	_bestiary_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bestiary_list.add_theme_constant_override("separation", 6)
	_bestiary_scroll.add_child(_bestiary_list)

	# --- COLUMNA DERECHA: CRAFTEO ARRIBA + MOCHILA/HOTBAR ABAJO ---
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.size_flags_stretch_ratio = 0.64
	right_v.add_theme_constant_override("separation", 8)
	body.add_child(right_v)

	# --- PANEL SUPERIOR DERECHO: CRAFTEO 2 COLUMNAS ESTILO HYTALE ---
	var craft_box := PanelContainer.new()
	craft_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	craft_box.size_flags_stretch_ratio = 0.50
	craft_box.add_theme_stylebox_override("panel", _make_box(COL_SUBPANEL, COL_BORDER, 1, 10))
	right_v.add_child(craft_box)

	var craft_m := MarginContainer.new()
	craft_m.add_theme_constant_override("margin_left", 8)
	craft_m.add_theme_constant_override("margin_right", 8)
	craft_m.add_theme_constant_override("margin_top", 6)
	craft_m.add_theme_constant_override("margin_bottom", 6)
	craft_box.add_child(craft_m)

	var craft_v := VBoxContainer.new()
	craft_v.add_theme_constant_override("separation", 6)
	craft_m.add_child(craft_v)

	# Pestañas de categoría SOLO CON ICONOS
	var cat_bar := HBoxContainer.new()
	cat_bar.add_theme_constant_override("separation", 6)
	craft_v.add_child(cat_bar)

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
		cb.custom_minimum_size = Vector2(52, 42)
		cb.tooltip_text = tip
		cb.icon = TexFactory.get_item_icon(icon_id)
		cb.expand_icon = true
		cb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cb.pressed.connect(func() -> void:
			_craft_cat = ckey
			_refresh_crafting()
		)
		cat_bar.add_child(cb)
		_cat_btns[ckey] = cb

	var craft_lbl := Label.new()
	craft_lbl.text = "CRAFTEO"
	craft_lbl.add_theme_font_size_override("font_size", 13)
	craft_lbl.add_theme_color_override("font_color", COL_GOLD)
	craft_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cat_bar.add_child(craft_lbl)

	# Cuerpo 2 columnas de crafteo
	var craft_split := HBoxContainer.new()
	craft_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	craft_split.add_theme_constant_override("separation", 8)
	craft_v.add_child(craft_split)

	# Mitad izquierda: Cuadrícula scrollable de recetas SOLO ICONOS
	var rec_scroll := ScrollContainer.new()
	rec_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_scroll.size_flags_stretch_ratio = 0.56
	rec_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	craft_split.add_child(rec_scroll)

	_recipe_grid = GridContainer.new()
	_recipe_grid.columns = 6
	_recipe_grid.add_theme_constant_override("h_separation", 5)
	_recipe_grid.add_theme_constant_override("v_separation", 5)
	rec_scroll.add_child(_recipe_grid)

	# Mitad derecha: Ficha de receta seleccionada
	var card_panel := PanelContainer.new()
	card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_panel.size_flags_stretch_ratio = 0.44
	card_panel.add_theme_stylebox_override("panel", _make_box(COL_SLOT, COL_BORDER, 1, 8))
	craft_split.add_child(card_panel)

	var card_m := MarginContainer.new()
	card_m.add_theme_constant_override("margin_left", 8)
	card_m.add_theme_constant_override("margin_right", 8)
	card_m.add_theme_constant_override("margin_top", 6)
	card_m.add_theme_constant_override("margin_bottom", 6)
	card_panel.add_child(card_m)

	var card_v := VBoxContainer.new()
	card_v.add_theme_constant_override("separation", 6)
	card_m.add_child(card_v)

	var card_top := HBoxContainer.new()
	card_top.add_theme_constant_override("separation", 8)
	card_v.add_child(card_top)

	_card_icon = TextureRect.new()
	_card_icon.custom_minimum_size = Vector2(54, 54)
	_card_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_card_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card_top.add_child(_card_icon)

	_card_title = Label.new()
	_card_title.text = "Selecciona una receta"
	_card_title.add_theme_font_size_override("font_size", 15)
	_card_title.add_theme_color_override("font_color", COL_GOLD)
	_card_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_top.add_child(_card_title)

	var ing_scroll := ScrollContainer.new()
	ing_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ing_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_v.add_child(ing_scroll)

	_card_ing_box = VBoxContainer.new()
	_card_ing_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_ing_box.add_theme_constant_override("separation", 4)
	ing_scroll.add_child(_card_ing_box)

	var craft_act_row := HBoxContainer.new()
	craft_act_row.add_theme_constant_override("separation", 6)
	card_v.add_child(craft_act_row)

	_btn_craft_1 = Button.new()
	_btn_craft_1.text = "CRAFTEAR"
	_btn_craft_1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_craft_1.custom_minimum_size = Vector2(0, 38)
	_btn_craft_1.add_theme_font_size_override("font_size", 14)
	_btn_craft_1.pressed.connect(func() -> void: _do_craft_selected(1))
	craft_act_row.add_child(_btn_craft_1)

	_btn_craft_5 = Button.new()
	_btn_craft_5.text = "x5"
	_btn_craft_5.custom_minimum_size = Vector2(46, 38)
	_btn_craft_5.add_theme_font_size_override("font_size", 13)
	_btn_craft_5.pressed.connect(func() -> void: _do_craft_selected(5))
	craft_act_row.add_child(_btn_craft_5)

	_btn_craft_all = Button.new()
	_btn_craft_all.text = "TODO"
	_btn_craft_all.custom_minimum_size = Vector2(60, 38)
	_btn_craft_all.add_theme_font_size_override("font_size", 13)
	_btn_craft_all.pressed.connect(func() -> void: _do_craft_selected(999))
	craft_act_row.add_child(_btn_craft_all)

	# --- PANEL INFERIOR DERECHO: MOCHILA (27 SLOTS) + HOTBAR (9 SLOTS) ---
	var inv_box := PanelContainer.new()
	inv_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inv_box.size_flags_stretch_ratio = 0.50
	inv_box.add_theme_stylebox_override("panel", _make_box(COL_SUBPANEL, COL_BORDER, 1, 10))
	right_v.add_child(inv_box)

	var inv_m := MarginContainer.new()
	inv_m.add_theme_constant_override("margin_left", 8)
	inv_m.add_theme_constant_override("margin_right", 8)
	inv_m.add_theme_constant_override("margin_top", 6)
	inv_m.add_theme_constant_override("margin_bottom", 6)
	inv_box.add_child(inv_m)

	var inv_v := VBoxContainer.new()
	inv_v.add_theme_constant_override("separation", 6)
	inv_m.add_child(inv_v)

	var inv_hdr := HBoxContainer.new()
	inv_v.add_child(inv_hdr)

	var bag_title := Label.new()
	bag_title.text = "MOCHILA"
	bag_title.add_theme_font_size_override("font_size", 12)
	bag_title.add_theme_color_override("font_color", COL_GOLD)
	inv_hdr.add_child(bag_title)

	_sel_info_lbl = Label.new()
	_sel_info_lbl.text = "Toca un slot para mover, intercambiar o equipar"
	_sel_info_lbl.add_theme_font_size_override("font_size", 12)
	_sel_info_lbl.add_theme_color_override("font_color", COL_MUTED)
	_sel_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sel_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	inv_hdr.add_child(_sel_info_lbl)

	_slot_btns.resize(PlayerController.INV_SIZE)

	# 27 slots de mochila (9..35) en 9x3 dentro de ScrollContainer por seguridad en pantallas pequeñas
	var bag_scroll := ScrollContainer.new()
	bag_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inv_v.add_child(bag_scroll)

	var bag_grid := GridContainer.new()
	bag_grid.columns = 9
	bag_grid.add_theme_constant_override("h_separation", 5)
	bag_grid.add_theme_constant_override("v_separation", 5)
	bag_scroll.add_child(bag_grid)

	for bi in range(PlayerController.HOTBAR_SIZE, PlayerController.INV_SIZE):
		var slot_idx: int = bi
		var sb_btn: Button = _create_inv_slot_btn(-1)
		sb_btn.pressed.connect(func() -> void: _on_inv_slot_pressed(slot_idx))
		bag_grid.add_child(sb_btn)
		_slot_btns[slot_idx] = sb_btn

	# Fila inferior destacada con marco dorado fino: Hotbar 9 slots (0..8) numerados 1..9
	var hb_frame := PanelContainer.new()
	hb_frame.add_theme_stylebox_override("panel", _make_box(Color(0.055, 0.068, 0.10, 0.96), COL_GOLD_SOFT, 2, 8))
	inv_v.add_child(hb_frame)

	var hb_m := MarginContainer.new()
	hb_m.add_theme_constant_override("margin_left", 5)
	hb_m.add_theme_constant_override("margin_right", 5)
	hb_m.add_theme_constant_override("margin_top", 4)
	hb_m.add_theme_constant_override("margin_bottom", 4)
	hb_frame.add_child(hb_m)

	var hb_row := HBoxContainer.new()
	hb_row.add_theme_constant_override("separation", 5)
	hb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hb_m.add_child(hb_row)

	for hi in range(PlayerController.HOTBAR_SIZE):
		var h_idx: int = hi
		var hb_btn: Button = _create_inv_slot_btn(hi + 1)
		hb_btn.pressed.connect(func() -> void: _on_inv_slot_pressed(h_idx))
		hb_row.add_child(hb_btn)
		_slot_btns[h_idx] = hb_btn

	_update_left_tabs()

func _create_equip_slot_btn(placeholder: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(58, 58)
	b.clip_contents = true
	b.add_theme_stylebox_override("normal", _make_box(COL_SLOT, COL_BORDER, 1, 8))

	var hint := Label.new()
	hint.name = "Hint"
	hint.text = placeholder
	hint.set_anchors_preset(Control.PRESET_FULL_RECT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.50, 0.56, 0.68, 0.55))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hint)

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
	return b

func _create_inv_slot_btn(hotbar_num: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(58, 58)
	b.clip_contents = true
	b.add_theme_stylebox_override("normal", _make_box(COL_SLOT, COL_BORDER, 1, 7))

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
		num_l.add_theme_color_override("font_color", Color(0.84, 0.72, 0.30, 0.85))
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

func _build_3d_character_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.05, 0.085, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.84, 0.96)
	env.ambient_light_energy = 0.88
	var we := WorldEnvironment.new()
	we.environment = env
	_sub_vp.add_child(we)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.05, 2.55)
	cam.fov = 38.0
	_sub_vp.add_child(cam)
	cam.look_at(Vector3(0.0, 0.95, 0.0), Vector3.UP)

	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.25
	sun.light_color = Color("#FFF4E0")
	sun.rotation_degrees = Vector3(-32.0, 28.0, 0.0)
	_sub_vp.add_child(sun)

	var rim := DirectionalLight3D.new()
	rim.light_energy = 0.55
	rim.light_color = Color("#74B8FF")
	rim.rotation_degrees = Vector3(-18.0, -145.0, 0.0)
	_sub_vp.add_child(rim)

	_char_pivot = Node3D.new()
	_char_pivot.rotation.y = deg_to_rad(18.0)
	_sub_vp.add_child(_char_pivot)

	# Pedestal sutil bajo los pies
	var ped := _mk_box(Vector3(0.92, 0.08, 0.92), Color("#1A2438"), 0.7)
	ped.position = Vector3(0.0, 0.04, 0.0)
	_char_pivot.add_child(ped)

	# Cuerpo voxel articulado del jugador
	var leg_l := _mk_box(Vector3(0.22, 0.62, 0.24), Color("#2C3B58"), 0.85)
	leg_l.position = Vector3(-0.13, 0.42, 0.0)
	_char_pivot.add_child(leg_l)
	var leg_r := _mk_box(Vector3(0.22, 0.62, 0.24), Color("#2C3B58"), 0.85)
	leg_r.position = Vector3(0.13, 0.42, 0.0)
	_char_pivot.add_child(leg_r)

	var boot_l := _mk_box(Vector3(0.25, 0.20, 0.28), Color("#3A2B22"), 0.75)
	boot_l.position = Vector3(-0.13, 0.18, 0.01)
	_char_pivot.add_child(boot_l)
	var boot_r := _mk_box(Vector3(0.25, 0.20, 0.28), Color("#3A2B22"), 0.75)
	boot_r.position = Vector3(0.13, 0.18, 0.01)
	_char_pivot.add_child(boot_r)

	var torso := _mk_box(Vector3(0.50, 0.64, 0.28), Color("#3A6D8C"), 0.8)
	torso.position = Vector3(0.0, 1.04, 0.0)
	_char_pivot.add_child(torso)

	var chest_arm := _mk_box(Vector3(0.55, 0.60, 0.33), Color("#8B5A2B"), 0.45)
	chest_arm.position = Vector3(0.0, 1.05, 0.0)
	chest_arm.visible = false
	_char_pivot.add_child(chest_arm)

	var arm_l := _mk_box(Vector3(0.20, 0.58, 0.22), Color("#E0B28A"), 0.82)
	arm_l.position = Vector3(-0.36, 1.02, 0.0)
	_char_pivot.add_child(arm_l)
	var arm_r := _mk_box(Vector3(0.20, 0.58, 0.22), Color("#E0B28A"), 0.82)
	arm_r.position = Vector3(0.36, 1.02, 0.0)
	_char_pivot.add_child(arm_r)

	var head_m := _mk_box(Vector3(0.46, 0.46, 0.46), Color("#E8BC96"), 0.82)
	head_m.position = Vector3(0.0, 1.60, 0.0)
	_char_pivot.add_child(head_m)

	var hair := _mk_box(Vector3(0.49, 0.16, 0.49), Color("#3A2518"), 0.85)
	hair.position = Vector3(0.0, 1.79, 0.0)
	_char_pivot.add_child(hair)

	var eye_l := _mk_box(Vector3(0.07, 0.07, 0.04), Color("#182230"), 0.4)
	eye_l.position = Vector3(-0.10, 1.62, 0.23)
	_char_pivot.add_child(eye_l)
	var eye_r := _mk_box(Vector3(0.07, 0.07, 0.04), Color("#182230"), 0.4)
	eye_r.position = Vector3(0.10, 1.62, 0.23)
	_char_pivot.add_child(eye_r)

	var helm := _mk_box(Vector3(0.52, 0.30, 0.52), Color("#8B5A2B"), 0.42)
	helm.position = Vector3(0.0, 1.74, 0.0)
	helm.visible = false
	_char_pivot.add_child(helm)

	# Arma en mano derecha
	var weapon_m := _mk_box(Vector3(0.07, 0.72, 0.10), Color("#A8B4C4"), 0.35)
	weapon_m.position = Vector3(0.42, 0.92, 0.22)
	weapon_m.rotation_degrees = Vector3(38.0, 0.0, -8.0)
	weapon_m.visible = false
	_char_pivot.add_child(weapon_m)

	# Escudo en mano izquierda
	var shield_m := _mk_box(Vector3(0.08, 0.56, 0.44), Color("#7D522D"), 0.5)
	shield_m.position = Vector3(-0.48, 0.96, 0.14)
	shield_m.rotation_degrees = Vector3(0.0, 22.0, 0.0)
	shield_m.visible = false
	_char_pivot.add_child(shield_m)

	_char_meshes = {
		"helm": helm,
		"chest": chest_arm,
		"leg_l": leg_l,
		"leg_r": leg_r,
		"boot_l": boot_l,
		"boot_r": boot_r,
		"weapon": weapon_m,
		"shield": shield_m
	}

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

func _set_mesh_color(mi: MeshInstance3D, col: Color) -> void:
	if mi != null and mi.material_override is StandardMaterial3D:
		(mi.material_override as StandardMaterial3D).albedo_color = col

func _armor_tier_color(item_id: int) -> Color:
	if item_id >= 130 and item_id <= 133: return Color("#8C5A34") # Cuero
	if item_id >= 134 and item_id <= 137: return Color("#AEB8C4") # Hierro
	if item_id >= 138 and item_id <= 141: return Color("#5C6B7E") # Acero
	if item_id >= 142 and item_id <= 145: return Color("#78D4EC") # Titanio
	return Color("#3A2B22")

func _sync_3d_character() -> void:
	if player == null or _char_meshes.is_empty():
		return
	var h_id: int = int(player.equipped_armor.get("head", 0))
	var c_id: int = int(player.equipped_armor.get("chest", 0))
	var l_id: int = int(player.equipped_armor.get("legs", 0))
	var f_id: int = int(player.equipped_armor.get("feet", 0))

	var helm: MeshInstance3D = _char_meshes["helm"]
	helm.visible = h_id > 0
	if h_id > 0:
		_set_mesh_color(helm, _armor_tier_color(h_id))

	var chest: MeshInstance3D = _char_meshes["chest"]
	chest.visible = c_id > 0
	if c_id > 0:
		_set_mesh_color(chest, _armor_tier_color(c_id))

	var leg_col: Color = _armor_tier_color(l_id) if l_id > 0 else Color("#2C3B58")
	_set_mesh_color(_char_meshes["leg_l"], leg_col)
	_set_mesh_color(_char_meshes["leg_r"], leg_col)

	var boot_col: Color = _armor_tier_color(f_id) if f_id > 0 else Color("#3A2B22")
	_set_mesh_color(_char_meshes["boot_l"], boot_col)
	_set_mesh_color(_char_meshes["boot_r"], boot_col)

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
		var wc: Color = Color("#A8B4C4")
		if sel_id == 68 or sel_id == 78 or sel_id == 89 or sel_id == 148:
			wc = Color("#6AF4FF")
		elif sel_id == 67 or sel_id == 77 or sel_id == 87:
			wc = Color("#F4CC44")
		elif sel_id == 60 or sel_id == 70 or sel_id == 80:
			wc = Color("#9B6B3E")
		_set_mesh_color(wep_m, wc)

func _on_character_vp_input(event: InputEvent) -> void:
	if _char_pivot == null:
		return
	if event is InputEventScreenTouch:
		var ev_t := event as InputEventScreenTouch
		if ev_t.pressed:
			_char_dragging = true
			_char_drag_id = ev_t.index
			_char_last_x = ev_t.position.x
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
			_char_last_x = ev_mb.position.x
	elif event is InputEventMouseMotion and _char_dragging:
		var ev_mm := event as InputEventMouseMotion
		_char_pivot.rotation.y += ev_mm.relative.x * 0.015

func _update_left_tabs() -> void:
	var eq_active: bool = (_left_mode == "equip")
	_equip_view.visible = eq_active
	_bestiary_scroll.visible = not eq_active
	_btn_tab_equip.add_theme_stylebox_override("normal", _make_box(Color("#1A263C") if eq_active else COL_SLOT, COL_GOLD if eq_active else COL_BORDER, 2 if eq_active else 1, 7))
	_btn_tab_bestiary.add_theme_stylebox_override("normal", _make_box(Color("#1A263C") if not eq_active else COL_SLOT, COL_GOLD if not eq_active else COL_BORDER, 2 if not eq_active else 1, 7))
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
		row_p.add_theme_stylebox_override("panel", _make_box(COL_SLOT, COL_GOLD_SOFT if kills > 0 else COL_BORDER, 1, 7))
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
			btn.add_theme_stylebox_override("normal", _make_box(Color("#121D30"), COL_GOLD_SOFT, 1, 8))
		else:
			ico.texture = null
			ico.visible = false
			hint.visible = true
			btn.add_theme_stylebox_override("normal", _make_box(COL_SLOT, COL_BORDER, 1, 8))

	var sh_ico: TextureRect = _shield_slot_btn.get_node("Icon") as TextureRect
	var sh_hint: Label = _shield_slot_btn.get_node("Hint") as Label
	if player.equipped_shield > 0:
		sh_ico.texture = TexFactory.get_item_icon(player.equipped_shield)
		sh_ico.visible = true
		sh_hint.visible = false
		_shield_slot_btn.add_theme_stylebox_override("normal", _make_box(Color("#121D30"), COL_GOLD, 2, 8))
	else:
		sh_ico.texture = null
		sh_ico.visible = false
		sh_hint.visible = true
		_shield_slot_btn.add_theme_stylebox_override("normal", _make_box(COL_SLOT, COL_BORDER, 1, 8))

	for ai in range(_acc_btns.size()):
		var ab: Button = _acc_btns[ai]
		var aid: int = player.accessories[ai] if ai < player.accessories.size() else 0
		var a_ico: TextureRect = ab.get_node("Icon") as TextureRect
		var a_hint: Label = ab.get_node("Hint") as Label
		if aid > 0:
			a_ico.texture = TexFactory.get_item_icon(aid)
			a_ico.visible = true
			a_hint.visible = false
			ab.add_theme_stylebox_override("normal", _make_box(Color("#121D30"), COL_GOLD_SOFT, 1, 8))
		else:
			a_ico.texture = null
			a_ico.visible = false
			a_hint.visible = true
			ab.add_theme_stylebox_override("normal", _make_box(COL_SLOT, COL_BORDER, 1, 8))

	_stats_lbl.text = "Vida: %d/%d   •   Defensa: %d%%\nDaño: %d   •   Velocidad: %d%%   •   Nvl %d" % [
		int(roundf(player.hp)),
		int(roundf(player.max_hp)),
		player.get_armor_defense_pct(),
		player.get_total_damage_stat(),
		player.get_move_speed_pct(),
		player.rpg_level
	]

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
		var border_c: Color = COL_GOLD if is_sel else (COL_GOLD_SOFT if is_active_hb else COL_BORDER)
		var bw: int = 2 if (is_sel or is_active_hb) else 1
		var bg_c: Color = Color("#1B2840") if is_sel else COL_SLOT
		btn.add_theme_stylebox_override("normal", _make_box(bg_c, border_c, bw, 7))

	if _selected_inv_slot >= 0 and _selected_inv_slot < player.inventory.size():
		var sit: Dictionary = player.inventory[_selected_inv_slot]
		var siid: int = int(sit.get("id", 0))
		if siid > 0:
			var extra_tip: String = ""
			if player.is_armor_item(siid) or player.is_shield_item(siid) or player.is_accessory_item(siid):
				extra_tip = " (toca de nuevo para equipar)"
			_sel_info_lbl.text = "%s%s" % [TexFactory.get_item_name(siid), extra_tip]
			_sel_info_lbl.add_theme_color_override("font_color", COL_GOLD)
		else:
			_sel_info_lbl.text = "Slot vacío seleccionado"
			_sel_info_lbl.add_theme_color_override("font_color", COL_MUTED)
	else:
		_sel_info_lbl.text = "Toca un slot para mover, intercambiar o equipar"
		_sel_info_lbl.add_theme_color_override("font_color", COL_MUTED)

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
		refresh_all()
		return
	if _selected_inv_slot == idx:
		# Segundo toque sobre armadura/escudo/accesorio: auto-equipar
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
	# Intercambiar o apilar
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
		cb.add_theme_stylebox_override("normal", _make_box(Color("#1A263C") if act else COL_SLOT, COL_GOLD if act else COL_BORDER, 2 if act else 1, 7))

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
		var b_col: Color = COL_GOLD if is_sel else (Color("#4B5B74") if can_c else Color(0.20, 0.24, 0.32, 0.72))
		var bg_c: Color = Color("#1B2840") if is_sel else COL_SLOT
		rb.add_theme_stylebox_override("normal", _make_box(bg_c, b_col, 2 if is_sel else 1, 7))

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
		ico.modulate = Color.WHITE if can_c else Color(0.42, 0.45, 0.54, 0.75)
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
		_card_title.text = "Sin receta"
		_card_icon.texture = null
		_set_craft_buttons_state(0)
		return
	var rec: Dictionary = _recipes[_selected_recipe_idx]
	var out_id: int = int(rec["out"])
	var qty_out: int = int(rec.get("qty", 1))
	_card_icon.texture = TexFactory.get_item_icon(out_id)
	_card_title.text = "%s%s" % [str(rec.get("label", TexFactory.get_item_name(out_id))), (" (x%d)" % qty_out) if qty_out > 1 else ""]

	var cost: Array = rec.get("cost", [])
	for c_raw in cost:
		var c: Array = c_raw
		var cid: int = int(c[0])
		var need: int = int(c[1])
		var have: int = 999 if GameState.creative_mode else player.count_item(cid)
		var ok: bool = have >= need

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_card_ing_box.add_child(row)

		var i_ico := TextureRect.new()
		i_ico.custom_minimum_size = Vector2(24, 24)
		i_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		i_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		i_ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		i_ico.texture = TexFactory.get_item_icon(cid)
		row.add_child(i_ico)

		var i_name := Label.new()
		i_name.text = TexFactory.get_item_name(cid)
		i_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		i_name.add_theme_font_size_override("font_size", 12)
		i_name.add_theme_color_override("font_color", COL_TEXT)
		row.add_child(i_name)

		var i_cnt := Label.new()
		i_cnt.text = "%s/%d" % ["∞" if GameState.creative_mode else str(have), need]
		i_cnt.add_theme_font_size_override("font_size", 12)
		i_cnt.add_theme_color_override("font_color", COL_OK if ok else COL_BAD)
		row.add_child(i_cnt)

	var max_n: int = _max_craftable_times(rec)
	_set_craft_buttons_state(max_n)

func _set_craft_buttons_state(max_n: int) -> void:
	var can1: bool = max_n >= 1
	var can5: bool = max_n >= 5
	_btn_craft_1.disabled = not can1
	_btn_craft_5.disabled = not can5
	_btn_craft_all.disabled = not can1
	_btn_craft_1.add_theme_stylebox_override("normal", _make_box(Color("#2B5C3B") if can1 else Color(0.12, 0.14, 0.18, 0.7), COL_GOLD if can1 else COL_BORDER, 2 if can1 else 1, 7))
	_btn_craft_5.add_theme_stylebox_override("normal", _make_box(Color("#1F3F4D") if can5 else Color(0.12, 0.14, 0.18, 0.7), COL_GOLD_SOFT if can5 else COL_BORDER, 1, 7))
	_btn_craft_all.add_theme_stylebox_override("normal", _make_box(Color("#1F3F4D") if can1 else Color(0.12, 0.14, 0.18, 0.7), COL_GOLD_SOFT if can1 else COL_BORDER, 1, 7))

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
