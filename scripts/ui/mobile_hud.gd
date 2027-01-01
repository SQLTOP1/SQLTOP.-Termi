extends CanvasLayer
class_name MobileHUD

var player: PlayerController = null

enum ModalType { NONE, PAUSE, INVENTORY, CREATIVE, CRAFTING, FURNACE, CHEST, TRADE }
var active_modal: ModalType = ModalType.NONE

var hp_bar: ProgressBar = null
var hunger_bar: ProgressBar = null
var mana_bar: ProgressBar = null
var xp_bar: ProgressBar = null
var lvl_lbl: Label = null
var boss_panel: PanelContainer = null
var boss_name_lbl: Label = null
var boss_hp_bar: ProgressBar = null
var _boss_scan_t: float = 0.0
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
var craft_title_lbl: Label = null
var craft_tab_btns: Dictionary = {}
var craft_cat: String = "blocks"
var craft_only_craftable: bool = true
var craft_filter_btn: Button = null
var craft_search_edit: LineEdit = null
var craft_search_txt: String = ""

var furnace_panel: PanelContainer = null
var furnace_list: VBoxContainer = null
var furnace_prog_bar: ProgressBar = null
var furnace_status_lbl: Label = null
var furnace_in_icon: TextureRect = null
var furnace_fuel_icon: TextureRect = null
var furnace_out_icon: TextureRect = null
var _smelt_active: Dictionary = {}
var _smelt_t: float = 0.0
var _smelt_dur: float = 1.6

var chest_panel: PanelContainer = null
var chest_grid: GridContainer = null
var _active_chest_cell: Vector3i = Vector3i.ZERO

var trade_panel: PanelContainer = null
var trade_list: VBoxContainer = null
var creative_panel: PanelContainer = null
var _notice_timer: float = 0.0

# Sistema completo de crafteos (Clásicos estilo Minecraft + Tabla Periódica Terralum)
const RECIPES := [
	# === BÁSICOS Y CONSTRUCCIÓN ===
	{ "cat": "blocks", "out": 5,   "qty": 4, "cost": [[4, 1]], "label": "4 Tablones" },
	{ "cat": "blocks", "out": 24,  "qty": 4, "cost": [[5, 2]], "label": "4 Palos" },
	{ "cat": "blocks", "out": 90,  "qty": 1, "cost": [[5, 4]], "label": "Mesa de Crafteo" },
	{ "cat": "blocks", "out": 91,  "qty": 1, "cost": [[3, 8]], "label": "Horno Metalúrgico" },
	{ "cat": "blocks", "out": 92,  "qty": 1, "cost": [[5, 8]], "label": "Cofre Almacén" },
	{ "cat": "blocks", "out": 55,  "qty": 4, "cost": [[24, 1], [30, 1]], "label": "4 Antorchas (Carbón)" },
	{ "cat": "blocks", "out": 55,  "qty": 2, "cost": [[24, 1], [4, 1]], "label": "2 Antorchas (Madera)" },
	{ "cat": "blocks", "out": 97,  "qty": 3, "cost": [[24, 7]], "label": "3 Escaleras de Mano" },
	{ "cat": "blocks", "out": 98,  "qty": 4, "cost": [[5, 6]], "label": "4 Escaleras Madera" },
	{ "cat": "blocks", "out": 99,  "qty": 6, "cost": [[5, 3]], "label": "6 Losas de Madera" },
	{ "cat": "blocks", "out": 100, "qty": 3, "cost": [[5, 4], [24, 2]], "label": "3 Vallas de Madera" },
	{ "cat": "blocks", "out": 101, "qty": 3, "cost": [[5, 6]], "label": "3 Puertas de Madera" },
	{ "cat": "blocks", "out": 102, "qty": 3, "cost": [[41, 6]], "label": "3 Puertas de Hierro" },
	{ "cat": "blocks", "out": 9,   "qty": 4, "cost": [[3, 4]], "label": "4 Piedra Labrada" },
	{ "cat": "blocks", "out": 109, "qty": 1, "cost": [[5, 6], [28, 1]], "label": "Estantería" },
	{ "cat": "blocks", "out": 53,  "qty": 2, "cost": [[7, 2], [30, 1]], "label": "2 Vidrios (Arena+C)" },
	{ "cat": "blocks", "out": 103, "qty": 1, "cost": [[41, 9]], "label": "Bloque de Hierro (Fe)" },
	{ "cat": "blocks", "out": 104, "qty": 1, "cost": [[44, 9]], "label": "Bloque de Oro (Au)" },
	{ "cat": "blocks", "out": 105, "qty": 1, "cost": [[42, 9]], "label": "Bloque de Cobre (Cu)" },
	{ "cat": "blocks", "out": 106, "qty": 1, "cost": [[50, 9]], "label": "Bloque de Bronce" },
	{ "cat": "blocks", "out": 107, "qty": 1, "cost": [[51, 9]], "label": "Bloque de Acero" },
	{ "cat": "blocks", "out": 108, "qty": 1, "cost": [[52, 9]], "label": "Bloque de Titanio" },

	# === HERRAMIENTAS Y ARMAS (TODOS LOS TIERS) ===
	{ "cat": "tools", "out": 70,  "qty": 1, "cost": [[5, 3], [24, 2]], "label": "Pico de Madera" },
	{ "cat": "tools", "out": 60,  "qty": 1, "cost": [[5, 2], [24, 1]], "label": "Espada de Madera" },
	{ "cat": "tools", "out": 80,  "qty": 1, "cost": [[5, 3], [24, 2]], "label": "Hacha de Madera" },
	{ "cat": "tools", "out": 110, "qty": 1, "cost": [[5, 1], [24, 2]], "label": "Pala de Madera" },
	{ "cat": "tools", "out": 120, "qty": 1, "cost": [[5, 2], [24, 2]], "label": "Azada de Madera" },

	{ "cat": "tools", "out": 71,  "qty": 1, "cost": [[3, 3], [24, 2]], "label": "Pico de Piedra" },
	{ "cat": "tools", "out": 61,  "qty": 1, "cost": [[3, 2], [24, 1]], "label": "Espada de Piedra" },
	{ "cat": "tools", "out": 81,  "qty": 1, "cost": [[3, 3], [24, 2]], "label": "Hacha de Piedra" },
	{ "cat": "tools", "out": 111, "qty": 1, "cost": [[3, 1], [24, 2]], "label": "Pala de Piedra" },
	{ "cat": "tools", "out": 121, "qty": 1, "cost": [[3, 2], [24, 2]], "label": "Azada de Piedra" },

	{ "cat": "tools", "out": 72,  "qty": 1, "cost": [[42, 3], [24, 2]], "label": "Pico de Cobre" },
	{ "cat": "tools", "out": 62,  "qty": 1, "cost": [[42, 2], [24, 1]], "label": "Espada de Cobre" },
	{ "cat": "tools", "out": 82,  "qty": 1, "cost": [[42, 3], [24, 2]], "label": "Hacha de Cobre" },

	{ "cat": "tools", "out": 73,  "qty": 1, "cost": [[50, 3], [24, 2]], "label": "Pico de Bronce" },
	{ "cat": "tools", "out": 63,  "qty": 1, "cost": [[50, 2], [24, 1]], "label": "Espada de Bronce" },
	{ "cat": "tools", "out": 83,  "qty": 1, "cost": [[50, 3], [24, 2]], "label": "Hacha de Bronce" },
	{ "cat": "tools", "out": 112, "qty": 1, "cost": [[50, 1], [24, 2]], "label": "Pala de Bronce" },
	{ "cat": "tools", "out": 122, "qty": 1, "cost": [[50, 2], [24, 2]], "label": "Azada de Bronce" },

	{ "cat": "tools", "out": 74,  "qty": 1, "cost": [[41, 3], [24, 2]], "label": "Pico de Hierro" },
	{ "cat": "tools", "out": 64,  "qty": 1, "cost": [[41, 2], [24, 1]], "label": "Espada de Hierro" },
	{ "cat": "tools", "out": 84,  "qty": 1, "cost": [[41, 3], [24, 2]], "label": "Hacha de Hierro" },
	{ "cat": "tools", "out": 113, "qty": 1, "cost": [[41, 1], [24, 2]], "label": "Pala de Hierro" },
	{ "cat": "tools", "out": 123, "qty": 1, "cost": [[41, 2], [24, 2]], "label": "Azada de Hierro" },

	{ "cat": "tools", "out": 77,  "qty": 1, "cost": [[44, 3], [24, 2]], "label": "Pico de Oro" },
	{ "cat": "tools", "out": 67,  "qty": 1, "cost": [[44, 2], [24, 1]], "label": "Espada de Oro" },
	{ "cat": "tools", "out": 87,  "qty": 1, "cost": [[44, 3], [24, 2]], "label": "Hacha de Oro" },

	{ "cat": "tools", "out": 75,  "qty": 1, "cost": [[51, 3], [24, 2]], "label": "Pico de Acero" },
	{ "cat": "tools", "out": 65,  "qty": 1, "cost": [[51, 2], [24, 1]], "label": "Espada de Acero" },
	{ "cat": "tools", "out": 85,  "qty": 1, "cost": [[51, 3], [24, 2]], "label": "Hacha de Acero" },
	{ "cat": "tools", "out": 114, "qty": 1, "cost": [[51, 1], [24, 2]], "label": "Pala de Acero" },
	{ "cat": "tools", "out": 124, "qty": 1, "cost": [[51, 2], [24, 2]], "label": "Azada de Acero" },

	{ "cat": "tools", "out": 76,  "qty": 1, "cost": [[52, 3], [24, 2]], "label": "Pico de Titanio" },
	{ "cat": "tools", "out": 66,  "qty": 1, "cost": [[52, 2], [24, 1]], "label": "Espada de Titanio" },
	{ "cat": "tools", "out": 86,  "qty": 1, "cost": [[52, 3], [24, 2]], "label": "Hacha de Titanio" },
	{ "cat": "tools", "out": 115, "qty": 1, "cost": [[52, 1], [24, 2]], "label": "Pala de Titanio" },
	{ "cat": "tools", "out": 125, "qty": 1, "cost": [[52, 2], [24, 2]], "label": "Azada de Titanio" },

	{ "cat": "tools", "out": 78,  "qty": 1, "cost": [[8, 3], [24, 2]], "label": "Pico de Prisma" },
	{ "cat": "tools", "out": 68,  "qty": 1, "cost": [[8, 2], [24, 1]], "label": "Espada de Prisma" },
	{ "cat": "tools", "out": 89,  "qty": 1, "cost": [[8, 3], [24, 2]], "label": "Hacha de Prisma" },
	{ "cat": "tools", "out": 68,  "qty": 1, "cost": [[147, 1], [52, 2], [24, 1]], "label": "Espada de Prisma (Núcleo)" },
	{ "cat": "tools", "out": 78,  "qty": 1, "cost": [[147, 1], [52, 2], [24, 2]], "label": "Pico de Prisma (Núcleo)" },
	{ "cat": "survival", "out": 143, "qty": 1, "cost": [[147, 1], [52, 4]], "label": "Peto Titanio (Núcleo Prisma)" },

	{ "cat": "tools", "out": 126, "qty": 1, "cost": [[24, 3], [27, 2]], "label": "Arco de Caza" },
	{ "cat": "tools", "out": 127, "qty": 4, "cost": [[24, 1], [3, 1], [25, 1]], "label": "4 Flechas" },
	{ "cat": "tools", "out": 148, "qty": 1, "cost": [[8, 2], [24, 2], [44, 1]], "label": "Bastón de Prisma (Magia)" },
	{ "cat": "tools", "out": 128, "qty": 1, "cost": [[41, 3]], "label": "Cubo de Hierro" },
	{ "cat": "tools", "out": 88,  "qty": 1, "cost": [[5, 6], [41, 1]], "label": "Escudo Reforzado" },

	# === ARMADURA Y SUPERVIVENCIA ===
	{ "cat": "survival", "out": 130, "qty": 1, "cost": [[28, 5]], "label": "Casco de Cuero" },
	{ "cat": "survival", "out": 131, "qty": 1, "cost": [[28, 8]], "label": "Peto de Cuero" },
	{ "cat": "survival", "out": 132, "qty": 1, "cost": [[28, 7]], "label": "Pantalones Cuero" },
	{ "cat": "survival", "out": 133, "qty": 1, "cost": [[28, 4]], "label": "Botas de Cuero" },

	{ "cat": "survival", "out": 134, "qty": 1, "cost": [[41, 5]], "label": "Casco de Hierro" },
	{ "cat": "survival", "out": 135, "qty": 1, "cost": [[41, 8]], "label": "Peto de Hierro" },
	{ "cat": "survival", "out": 136, "qty": 1, "cost": [[41, 7]], "label": "Pantalones Hierro" },
	{ "cat": "survival", "out": 137, "qty": 1, "cost": [[41, 4]], "label": "Botas de Hierro" },

	{ "cat": "survival", "out": 138, "qty": 1, "cost": [[51, 5]], "label": "Casco de Acero" },
	{ "cat": "survival", "out": 139, "qty": 1, "cost": [[51, 8]], "label": "Peto de Acero" },
	{ "cat": "survival", "out": 140, "qty": 1, "cost": [[51, 7]], "label": "Pantalones Acero" },
	{ "cat": "survival", "out": 141, "qty": 1, "cost": [[51, 4]], "label": "Botas de Acero" },

	{ "cat": "survival", "out": 142, "qty": 1, "cost": [[52, 5]], "label": "Casco de Titanio" },
	{ "cat": "survival", "out": 143, "qty": 1, "cost": [[52, 8]], "label": "Peto de Titanio" },
	{ "cat": "survival", "out": 144, "qty": 1, "cost": [[52, 7]], "label": "Pantalones Titanio" },
	{ "cat": "survival", "out": 145, "qty": 1, "cost": [[52, 4]], "label": "Botas de Titanio" },

	{ "cat": "survival", "out": 93,  "qty": 1, "cost": [[27, 3], [5, 3]], "label": "Cama (Guardar Spawn)" },
	{ "cat": "survival", "out": 29,  "qty": 1, "cost": [[4, 3], [24, 3], [30, 1]], "label": "Fogata Funcional" },
	{ "cat": "survival", "out": 94,  "qty": 1, "cost": [[41, 1], [55, 1]], "label": "Farol Luminoso" },
	{ "cat": "survival", "out": 56,  "qty": 1, "cost": [[24, 1], [8, 1]], "label": "Antorcha de Prisma" },
	{ "cat": "survival", "out": 149, "qty": 1, "cost": [[28, 4], [25, 4], [8, 1]], "label": "Botas de Viento (+25% Vel.)" },
	{ "cat": "survival", "out": 150, "qty": 1, "cost": [[44, 2], [25, 4], [8, 1]], "label": "Amuleto Aéreo (Doble Salto)" },
	{ "cat": "survival", "out": 151, "qty": 1, "cost": [[41, 2], [44, 2], [30, 2]], "label": "Anillo de Minero (+35% Minado)" },
	{ "cat": "survival", "out": 146, "qty": 2, "cost": [[6, 3]], "label": "2 Panes (Hojas)" },
	{ "cat": "survival", "out": 26,  "qty": 1, "cost": [[23, 1], [30, 1]], "label": "Carne Asada Rápida" },

	# === MUEBLES FUNCIONALES ===
	{ "cat": "furniture", "out": 96,  "qty": 1, "cost": [[5, 4], [24, 2]], "label": "Mesa de Madera" },
	{ "cat": "furniture", "out": 95,  "qty": 1, "cost": [[5, 3], [24, 2]], "label": "Silla de Madera" },
	{ "cat": "furniture", "out": 109, "qty": 1, "cost": [[5, 6], [28, 1]], "label": "Estantería" },
	{ "cat": "furniture", "out": 92,  "qty": 1, "cost": [[5, 8]], "label": "Cofre Almacén" },
	{ "cat": "furniture", "out": 93,  "qty": 1, "cost": [[27, 3], [5, 3]], "label": "Cama Funcional" },
	{ "cat": "furniture", "out": 94,  "qty": 1, "cost": [[41, 1], [55, 1]], "label": "Farol Luminoso" },
	{ "cat": "furniture", "out": 90,  "qty": 1, "cost": [[5, 4]], "label": "Mesa de Crafteo" },
	{ "cat": "furniture", "out": 91,  "qty": 1, "cost": [[3, 8]], "label": "Horno Metalúrgico" }
]

# Trueques de Aldeanos
const TRADES := [
	{ "give_id": 5,  "give_qty": 8, "get_id": 26, "get_qty": 3, "label": "3 Carne Asada" },
	{ "give_id": 30, "give_qty": 4, "get_id": 94, "get_qty": 2, "label": "2 Faroles Luminosos" },
	{ "give_id": 41, "give_qty": 2, "get_id": 50, "get_qty": 3, "label": "3 Lingotes Bronce" },
	{ "give_id": 8,  "give_qty": 2, "get_id": 51, "get_qty": 3, "label": "3 Lingotes Acero" },
	{ "give_id": 8,  "give_qty": 3, "get_id": 65, "get_qty": 1, "label": "Espada de Acero" },
	{ "give_id": 44, "give_qty": 2, "get_id": 56, "get_qty": 1, "label": "Antorcha Prisma" }
]

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS

func setup(p: PlayerController) -> void:
	player = p
	_build_hud()
	player.vitals_changed.connect(_on_vitals)
	player.mana_changed.connect(_on_mana)
	player.rpg_changed.connect(_on_rpg)
	player.inventory_changed.connect(_refresh_hotbar)
	player.accessories_changed.connect(func() -> void:
		if craft_panel != null and craft_panel.visible and craft_cat == "bag":
			_populate_craft()
	)
	player.notify_corner.connect(_show_notice)
	player.mining_progress.connect(_on_mine_prog)
	player.mission_updated.connect(_on_mission)
	player.open_furnace.connect(_open_furnace)
	player.open_craft.connect(_open_craft)
	player.open_chest.connect(_open_chest)
	player.open_trade.connect(_open_trade)
	_on_vitals(player.hp, player.hunger)
	_on_mana(player.mana, player.max_mana)
	_on_rpg(player.rpg_level, player.rpg_xp, player.get_xp_needed())
	_on_mission(player.get_mission_text())
	_refresh_hotbar()

func _process(delta: float) -> void:
	# Actualizar barra de Jefe superior cuando haya un Jefe cercano
	_boss_scan_t -= delta
	if _boss_scan_t <= 0.0 and boss_panel != null and player != null and is_instance_valid(player):
		_boss_scan_t = 0.20
		var active_boss: VoxelMob = null
		for bn in get_tree().get_nodes_in_group("boss_mob"):
			if bn is VoxelMob:
				var bm := bn as VoxelMob
				if bm.state != VoxelMob.FSM.DEAD and bm.global_position.distance_to(player.global_position) < 38.0:
					active_boss = bm
					break
		if active_boss != null:
			boss_panel.visible = true
			if boss_name_lbl != null:
				if active_boss.mob_type == "prism_guardian":
					boss_name_lbl.text = "GUARDIÁN DE PRISMA"
				else:
					boss_name_lbl.text = "TVELKRON, GUARDIÁN ANTIGUO · FASE 2" if active_boss.boss_phase >= 2 else "TVELKRON, GUARDIÁN ANTIGUO"
			if boss_hp_bar != null:
				boss_hp_bar.max_value = active_boss.max_hp
				boss_hp_bar.value = active_boss.hp
		else:
			boss_panel.visible = false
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
				player.add_xp(15)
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
	cross_h.color = Color(0.95, 0.91, 0.86, 0.88)
	cross_h.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross_h.offset_left = -8; cross_h.offset_right = 8; cross_h.offset_top = -1; cross_h.offset_bottom = 1
	cross_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cross_h)

	var cross_v := ColorRect.new()
	cross_v.color = Color(0.95, 0.91, 0.86, 0.88)
	cross_v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross_v.offset_left = -1; cross_v.offset_right = 1; cross_v.offset_top = -8; cross_v.offset_bottom = 8
	cross_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cross_v)

	# Barra sutil de progreso de minado debajo de la mira
	mine_bar = ProgressBar.new()
	mine_bar.show_percentage = false
	mine_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	mine_bar.offset_left = -38; mine_bar.offset_right = 38; mine_bar.offset_top = 15; mine_bar.offset_bottom = 24
	var mb_bg := StyleBoxFlat.new()
	mb_bg.bg_color = Color(0.05, 0.07, 0.12, 0.80)
	mb_bg.set_corner_radius_all(4)
	mine_bar.add_theme_stylebox_override("background", mb_bg)
	var mb_fill := StyleBoxFlat.new()
	mb_fill.bg_color = Color("#F4B942")
	mb_fill.set_corner_radius_all(4)
	mine_bar.add_theme_stylebox_override("fill", mb_fill)
	mine_bar.visible = false
	mine_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mine_bar)

	# Barra de Jefe superior (oculta hasta entrar en combate con Guardián de Prisma / Sylvarok)
	boss_panel = PanelContainer.new()
	boss_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	boss_panel.offset_left = -195; boss_panel.offset_right = 195
	boss_panel.offset_top = 14; boss_panel.offset_bottom = 66
	boss_panel.visible = false
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.06, 0.08, 0.16, 0.88)
	bsb.border_color = Color("#46FFF4")
	bsb.set_border_width_all(2)
	bsb.set_corner_radius_all(12)
	bsb.set_content_margin_all(6)
	boss_panel.add_theme_stylebox_override("panel", bsb)
	root.add_child(boss_panel)

	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 3)
	bvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_panel.add_child(bvb)

	boss_name_lbl = Label.new()
	boss_name_lbl.text = "GUARDIÁN DE PRISMA"
	boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name_lbl.add_theme_font_size_override("font_size", 13)
	boss_name_lbl.add_theme_color_override("font_color", Color("#78FFF6"))
	boss_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bvb.add_child(boss_name_lbl)

	boss_hp_bar = ProgressBar.new()
	boss_hp_bar.custom_minimum_size = Vector2(360, 14)
	boss_hp_bar.show_percentage = false
	boss_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bh_bg := StyleBoxFlat.new()
	bh_bg.bg_color = Color(0.14, 0.06, 0.14, 0.90)
	bh_bg.set_corner_radius_all(5)
	boss_hp_bar.add_theme_stylebox_override("background", bh_bg)
	var bh_f := StyleBoxFlat.new()
	bh_f.bg_color = Color("#D838C8")
	bh_f.set_corner_radius_all(5)
	boss_hp_bar.add_theme_stylebox_override("fill", bh_f)
	bvb.add_child(boss_hp_bar)

	# Nivel RPG y Barra de XP limpia sobre la hotbar
	var xp_row := HBoxContainer.new()
	xp_row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	xp_row.offset_left = -125; xp_row.offset_right = 125
	xp_row.offset_top = -124; xp_row.offset_bottom = -104
	xp_row.alignment = BoxContainer.ALIGNMENT_CENTER
	xp_row.add_theme_constant_override("separation", 6)
	xp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(xp_row)

	lvl_lbl = Label.new()
	lvl_lbl.text = "Nv.1"
	lvl_lbl.add_theme_font_size_override("font_size", 12)
	lvl_lbl.add_theme_color_override("font_color", Color("#72F6C8"))
	lvl_lbl.add_theme_color_override("font_shadow_color", Color.BLACK)
	lvl_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_row.add_child(lvl_lbl)

	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(180, 9)
	xp_bar.show_percentage = false
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var xbg := StyleBoxFlat.new()
	xbg.bg_color = Color(0.05, 0.08, 0.14, 0.78)
	xbg.set_corner_radius_all(4)
	xp_bar.add_theme_stylebox_override("background", xbg)
	var xf := StyleBoxFlat.new()
	xf.bg_color = Color("#38E8A8")
	xf.set_corner_radius_all(4)
	xp_bar.add_theme_stylebox_override("fill", xf)
	xp_row.add_child(xp_bar)

	# Esquina superior izquierda: Minimapa 2x grande (176x202 px) + Coordenadas
	minimap = Minimap.new()
	minimap.player = player
	minimap.position = Vector2(14, 12)
	root.add_child(minimap)

	# Misión discreta + Notificación a la derecha del minimapa grande
	mission_lbl = Label.new()
	mission_lbl.position = Vector2(200, 16)
	mission_lbl.add_theme_font_size_override("font_size", 13)
	mission_lbl.add_theme_color_override("font_color", Color("#DDF6F2"))
	mission_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.06, 0.1, 0.94))
	mission_lbl.add_theme_constant_override("shadow_offset_y", 2)
	mission_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mission_lbl)

	# Banner amarillo de alertas (Tomate/eventos) debajo del área de barra de Jefe (nunca se superpone)
	corner_lbl = Label.new()
	corner_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	corner_lbl.offset_left = -250; corner_lbl.offset_right = 250
	corner_lbl.offset_top = 80; corner_lbl.offset_bottom = 112
	corner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	corner_lbl.add_theme_font_size_override("font_size", 15)
	corner_lbl.add_theme_color_override("font_color", Color("#FFE07A"))
	corner_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.06, 0.1, 0.96))
	corner_lbl.add_theme_constant_override("shadow_offset_y", 2)
	corner_lbl.visible = false
	corner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(corner_lbl)

	# Esquina superior derecha: Botón PAUSA / AJUSTES moderno biselado de 72x72 px
	var top_r := HBoxContainer.new()
	top_r.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top_r.offset_left = -310; top_r.offset_right = -18; top_r.offset_top = 14; top_r.offset_bottom = 88
	top_r.alignment = BoxContainer.ALIGNMENT_END
	top_r.add_theme_constant_override("separation", 10)
	root.add_child(top_r)

	if GameState.creative_mode:
		var b_fly := _pill_btn("Volar")
		b_fly.custom_minimum_size = Vector2(76, 52)
		b_fly.add_theme_font_size_override("font_size", 14)
		b_fly.pressed.connect(func() -> void:
			var on: bool = player.toggle_fly()
			b_fly.modulate = Color("#2EC4B6") if on else Color.WHITE
		)
		top_r.add_child(b_fly)

		var b_blocks := _pill_btn("Bloques")
		b_blocks.custom_minimum_size = Vector2(84, 52)
		b_blocks.add_theme_font_size_override("font_size", 14)
		b_blocks.pressed.connect(func() -> void:
			open_modal(ModalType.NONE if active_modal == ModalType.CREATIVE else ModalType.CREATIVE)
		)
		top_r.add_child(b_blocks)

	var b_pause := Button.new()
	b_pause.text = "⚙"
	b_pause.custom_minimum_size = Vector2(72, 72)
	b_pause.add_theme_font_size_override("font_size", 34)
	b_pause.add_theme_color_override("font_color", Color("#FFF6E5"))
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.08, 0.12, 0.22, 0.88)
	psb.border_color = Color("#F4B942")
	psb.set_border_width_all(3)
	psb.set_corner_radius_all(18)
	psb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	psb.shadow_size = 6
	psb.shadow_offset = Vector2(0, 3)
	b_pause.add_theme_stylebox_override("normal", psb)
	var psb_p := psb.duplicate() as StyleBoxFlat
	psb_p.bg_color = Color(0.18, 0.25, 0.38, 0.96)
	psb_p.border_color = Color("#FFE088")
	b_pause.add_theme_stylebox_override("hover", psb_p)
	b_pause.add_theme_stylebox_override("pressed", psb_p)
	b_pause.pivot_offset = Vector2(36, 36)
	b_pause.button_down.connect(func() -> void: b_pause.scale = Vector2(0.92, 0.92))
	b_pause.button_up.connect(func() -> void: b_pause.scale = Vector2.ONE)
	b_pause.pressed.connect(_toggle_pause)
	top_r.add_child(b_pause)

	# Joystick izquierdo 2.8x más grande (220x220 px)
	var joy := VirtualJoystick.new()
	joy.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	joy.offset_left = 20; joy.offset_right = 240; joy.offset_top = -240; joy.offset_bottom = -20
	joy.moved.connect(player.set_joystick)
	root.add_child(joy)

	# Botones circulares derechos 2.5x-3x más grandes (104-114 px) en arco ergonómico
	var b_mine := _circle_btn("⛏\nMinar", Vector2(-252, -234), 114, Color(0.76, 0.24, 0.22, 0.68), Color("#FF9470"))
	b_mine.button_down.connect(player.start_mine_or_attack)
	b_mine.button_up.connect(player.stop_mine)
	root.add_child(b_mine)

	var b_place := _circle_btn("▣\nUsar", Vector2(-128, -248), 112, Color(0.12, 0.54, 0.58, 0.68), Color("#46F0E2"))
	b_place.pressed.connect(player.trigger_place_or_use)
	root.add_child(b_place)

	var b_jump := _circle_btn("▲\nSaltar", Vector2(-130, -126), 114, Color(0.20, 0.60, 0.28, 0.72), Color("#86EE78"))
	b_jump.button_down.connect(func() -> void:
		player.fly_up_held = true
		player.trigger_jump()
	)
	b_jump.button_up.connect(func() -> void: player.fly_up_held = false)
	root.add_child(b_jump)

	var b_crouch := _circle_btn("▼\nAgach", Vector2(-246, -114), 104, Color(0.12, 0.16, 0.26, 0.70), Color(0.92, 0.90, 0.86, 0.64))
	b_crouch.button_down.connect(func() -> void: player.fly_down_held = true)
	b_crouch.button_up.connect(func() -> void: player.fly_down_held = false)
	b_crouch.pressed.connect(func() -> void:
		var on: bool = player.toggle_crouch()
		b_crouch.modulate = Color("#F4B942") if on else Color.WHITE
	)
	root.add_child(b_crouch)

	var b_craft := _circle_btn("⚒\nCraft", Vector2(-362, -148), 104, Color(0.50, 0.32, 0.12, 0.74), Color("#F4B942"))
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

	mana_bar = _vital_bar(Color("#3C98FF"))
	mana_bar.custom_minimum_size = Vector2(88, 10)
	mana_bar.visible = not GameState.creative_mode
	vrow.add_child(mana_bar)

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
	sb.bg_color = Color(0.06, 0.08, 0.15, 0.72)
	sb.border_color = Color(0.95, 0.91, 0.86, 0.36)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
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
	b.pivot_offset = Vector2(float(diam) * 0.5, float(diam) * 0.5)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color("#FFF8EC"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(diam / 2)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 3)
	b.add_theme_stylebox_override("normal", sb)
	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = border * Color(1.0, 1.0, 1.0, 0.78)
	b.add_theme_stylebox_override("hover", sb_p)
	b.add_theme_stylebox_override("pressed", sb_p)
	b.button_down.connect(func() -> void: b.scale = Vector2(0.90, 0.90))
	b.button_up.connect(func() -> void: b.scale = Vector2.ONE)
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
		sb.bg_color = Color(0.08, 0.11, 0.19, 0.82 if is_sel else 0.58)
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
	# 1. Panel Pausa / Ajustes (z_index = 200: SIEMPRE encima de cualquier modal o HUD)
	pause_panel = PanelContainer.new()
	pause_panel.z_index = 200
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.offset_left = -210; pause_panel.offset_right = 210
	pause_panel.offset_top = -225; pause_panel.offset_bottom = 225
	pause_panel.visible = false
	_style_modal(pause_panel, Color("#2EC4B6"))
	root.add_child(pause_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	pause_panel.add_child(pv)

	var pt := Label.new(); pt.text = "PAUSA · TERRALUM v2.6"; pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_font_size_override("font_size", 16)
	pt.add_theme_color_override("font_color", Color("#F4B942"))
	pv.add_child(pt)

	var sl_lbl := Label.new(); sl_lbl.text = "Sensibilidad táctil"
	pv.add_child(sl_lbl)
	var sl := HSlider.new()
	sl.min_value = 0.002; sl.max_value = 0.010; sl.step = 0.0005
	sl.value = GameState.touch_sensitivity
	sl.value_changed.connect(func(v: float) -> void: GameState.touch_sensitivity = v)
	pv.add_child(sl)

	var mus_lbl := Label.new(); mus_lbl.text = "Volumen Música"
	pv.add_child(mus_lbl)
	var sl_mus := HSlider.new()
	sl_mus.min_value = 0.0; sl_mus.max_value = 1.0; sl_mus.step = 0.05
	sl_mus.value = GameState.music_volume
	sl_mus.value_changed.connect(func(v: float) -> void: GameState.music_volume = v)
	pv.add_child(sl_mus)

	var sfx_lbl := Label.new(); sfx_lbl.text = "Volumen Efectos"
	pv.add_child(sfx_lbl)
	var sl_sfx := HSlider.new()
	sl_sfx.min_value = 0.0; sl_sfx.max_value = 1.0; sl_sfx.step = 0.05
	sl_sfx.value = GameState.sfx_volume
	sl_sfx.value_changed.connect(func(v: float) -> void: GameState.sfx_volume = v)
	pv.add_child(sl_sfx)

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

	# 2. Panel Crafteo Categorizado Completo + Mochila y Accesorios
	craft_panel = PanelContainer.new()
	craft_panel.z_index = 20
	craft_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	craft_panel.offset_left = -320; craft_panel.offset_right = 320
	craft_panel.offset_top = -235; craft_panel.offset_bottom = 235
	craft_panel.visible = false
	_style_modal(craft_panel, Color("#F4B942"))
	root.add_child(craft_panel)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	craft_panel.add_child(cv)
	craft_title_lbl = Label.new()
	craft_title_lbl.text = "MESA DE CRAFTEO · %d RECETAS" % RECIPES.size()
	craft_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	craft_title_lbl.add_theme_font_size_override("font_size", 15)
	craft_title_lbl.add_theme_color_override("font_color", Color("#F4B942"))
	cv.add_child(craft_title_lbl)

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 5)
	cv.add_child(tabs)
	var cats: Array = [
		["blocks", "Construcc."],
		["tools", "Armas/Herr."],
		["survival", "Armad./Sup."],
		["furniture", "Muebles"],
		["bag", "Mochila"]
	]
	for c_raw in cats:
		var c_pair: Array = c_raw
		var ck: String = str(c_pair[0])
		var tb := Button.new()
		tb.text = str(c_pair[1])
		tb.custom_minimum_size = Vector2(108, 32)
		tb.add_theme_font_size_override("font_size", 12)
		tb.pressed.connect(func() -> void:
			craft_cat = ck
			_populate_craft()
		)
		tabs.add_child(tb)
		craft_tab_btns[ck] = tb

	# Barra de filtro "Solo crafteables" (ON por defecto) + Buscador rápido
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 8)
	cv.add_child(filter_row)

	craft_filter_btn = Button.new()
	craft_filter_btn.text = "Solo crafteables: ON"
	craft_filter_btn.custom_minimum_size = Vector2(180, 30)
	craft_filter_btn.modulate = Color("#7CE070")
	craft_filter_btn.pressed.connect(func() -> void:
		craft_only_craftable = not craft_only_craftable
		craft_filter_btn.text = "Solo crafteables: ON" if craft_only_craftable else "Solo crafteables: OFF"
		craft_filter_btn.modulate = Color("#7CE070") if craft_only_craftable else Color.WHITE
		_populate_craft()
	)
	filter_row.add_child(craft_filter_btn)

	craft_search_edit = LineEdit.new()
	craft_search_edit.placeholder_text = "Buscar receta..."
	craft_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_search_edit.custom_minimum_size = Vector2(0, 30)
	craft_search_edit.text_changed.connect(func(nt: String) -> void:
		craft_search_txt = nt.strip_edges().to_lower()
		_populate_craft()
	)
	filter_row.add_child(craft_search_edit)

	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(604, 285)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cv.add_child(sc)
	craft_list = VBoxContainer.new()
	craft_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_list.add_theme_constant_override("separation", 6)
	sc.add_child(craft_list)

	var c_close := Button.new()
	c_close.text = "Cerrar"
	c_close.custom_minimum_size = Vector2(0, 34)
	c_close.pressed.connect(func() -> void: open_modal(ModalType.NONE))
	cv.add_child(c_close)

	# 3. Panel Horno / Fogata Visual (Material + Combustible -> Resultado)
	furnace_panel = PanelContainer.new()
	furnace_panel.z_index = 20
	furnace_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	furnace_panel.offset_left = -290; furnace_panel.offset_right = 290
	furnace_panel.offset_top = -225; furnace_panel.offset_bottom = 225
	furnace_panel.visible = false
	_style_modal(furnace_panel, Color("#FF7A28"))
	root.add_child(furnace_panel)

	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 6)
	furnace_panel.add_child(fv)
	var ft := Label.new(); ft.text = "HORNO / FOGATA · MATERIAL + COMBUSTIBLE → RESULTADO"; ft.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ft.add_theme_color_override("font_color", Color("#FF9E48"))
	fv.add_child(ft)

	# Diagrama visual de 3 ranuras: Material + Combustible -> Resultado
	var f_slots := HBoxContainer.new()
	f_slots.alignment = BoxContainer.ALIGNMENT_CENTER
	f_slots.add_theme_constant_override("separation", 12)
	fv.add_child(f_slots)

	furnace_in_icon = _make_station_slot(f_slots, "Material")
	var plus_l := Label.new(); plus_l.text = "+"; plus_l.add_theme_font_size_override("font_size", 20); f_slots.add_child(plus_l)
	furnace_fuel_icon = _make_station_slot(f_slots, "Combust.")
	var arr_l := Label.new(); arr_l.text = "→"; arr_l.add_theme_font_size_override("font_size", 20); arr_l.add_theme_color_override("font_color", Color("#FF9E48")); f_slots.add_child(arr_l)
	furnace_out_icon = _make_station_slot(f_slots, "Resultado")

	furnace_status_lbl = Label.new()
	furnace_status_lbl.text = "Combustible requerido: 1 Carbón (C) o 1 Madera por fundición"
	furnace_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	furnace_status_lbl.add_theme_font_size_override("font_size", 11)
	fv.add_child(furnace_status_lbl)

	furnace_prog_bar = _vital_bar(Color("#FF8A2B"))
	furnace_prog_bar.custom_minimum_size = Vector2(520, 12)
	fv.add_child(furnace_prog_bar)

	var fsc := ScrollContainer.new()
	fsc.custom_minimum_size = Vector2(540, 215)
	fv.add_child(fsc)
	furnace_list = VBoxContainer.new()
	furnace_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	furnace_list.add_theme_constant_override("separation", 5)
	fsc.add_child(furnace_list)

	var f_close := Button.new(); f_close.text = "Cerrar"
	f_close.pressed.connect(func() -> void: open_modal(ModalType.NONE))
	fv.add_child(f_close)

	# 4. Panel Cofre Persistente (Cuadrícula visual de 20 slots)
	chest_panel = PanelContainer.new()
	chest_panel.z_index = 20
	chest_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	chest_panel.offset_left = -220; chest_panel.offset_right = 220
	chest_panel.offset_top = -195; chest_panel.offset_bottom = 195
	chest_panel.visible = false
	_style_modal(chest_panel, Color("#B87B3A"))
	root.add_child(chest_panel)

	var chv := VBoxContainer.new()
	chv.add_theme_constant_override("separation", 6)
	chest_panel.add_child(chv)
	var cht := Label.new(); cht.text = "COFRE DE ALMACENAMIENTO · 20 SLOTS"; cht.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cht.add_theme_color_override("font_color", Color("#F4B942"))
	chv.add_child(cht)

	var dep_row := HBoxContainer.new()
	dep_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dep_row.add_theme_constant_override("separation", 8)
	chv.add_child(dep_row)

	var b_dep := Button.new(); b_dep.text = "Depositar x1"
	b_dep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_dep.pressed.connect(_deposit_into_chest)
	dep_row.add_child(b_dep)

	var b_qst := Button.new(); b_qst.text = "Guardar rápido"
	b_qst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_qst.modulate = Color("#7CE070")
	b_qst.pressed.connect(func() -> void:
		player.quick_stack_to_nearby_chests()
		_populate_chest()
	)
	dep_row.add_child(b_qst)

	var ch_center := CenterContainer.new()
	ch_center.custom_minimum_size = Vector2(396, 240)
	chv.add_child(ch_center)
	chest_grid = GridContainer.new()
	chest_grid.columns = 5
	chest_grid.add_theme_constant_override("h_separation", 6)
	chest_grid.add_theme_constant_override("v_separation", 6)
	ch_center.add_child(chest_grid)

	var ch_close := Button.new(); ch_close.text = "Cerrar"
	ch_close.pressed.connect(func() -> void: open_modal(ModalType.NONE))
	chv.add_child(ch_close)

	# 5. Panel Comercio / Trueque con Aldeano
	trade_panel = PanelContainer.new()
	trade_panel.z_index = 20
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
	tr_close.pressed.connect(func() -> void: open_modal(ModalType.NONE))
	trv.add_child(tr_close)

	# 6. Selector Creativo v2.6
	if GameState.creative_mode:
		creative_panel = PanelContainer.new()
		creative_panel.z_index = 20
		creative_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		creative_panel.offset_left = -270; creative_panel.offset_right = 270
		creative_panel.offset_top = -185; creative_panel.offset_bottom = 185
		creative_panel.visible = false
		_style_modal(creative_panel, Color("#2EC4B6"))
		root.add_child(creative_panel)

		var crv := VBoxContainer.new()
		crv.add_theme_constant_override("separation", 6)
		creative_panel.add_child(crv)
		var crt := Label.new(); crt.text = "INVENTARIO CREATIVO v2.6"; crt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		crv.add_child(crt)

		var crsc := ScrollContainer.new()
		crsc.custom_minimum_size = Vector2(505, 275)
		crv.add_child(crsc)
		var grid := GridContainer.new()
		grid.columns = 7
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		crsc.add_child(grid)

		var all_ids: Array[int] = [
			1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 53, 29, 109,
			90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102,
			103, 104, 105, 106, 107, 108, 55, 56, 88, 126, 127, 128,
			66, 68, 76, 78, 86, 89, 115, 125, 142, 143, 144, 145,
			30, 31, 32, 34, 41, 42, 44, 50, 51, 52, 26, 146,
			147, 148, 149, 150, 151
		]
		for bid: int in all_ids:
			var ib := Button.new()
			ib.custom_minimum_size = Vector2(62, 48)
			var ic := TextureRect.new()
			ic.texture = TexFactory.get_item_icon(bid)
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			ic.offset_left = 10; ic.offset_right = -10; ic.offset_top = 5; ic.offset_bottom = -5
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ib.add_child(ic)
			var target_id: int = bid
			ib.pressed.connect(func() -> void:
				player.set_creative_slot_item(target_id)
				open_modal(ModalType.NONE)
			)
			grid.add_child(ib)

		var cr_close := Button.new(); cr_close.text = "Cerrar"
		cr_close.pressed.connect(func() -> void: open_modal(ModalType.NONE))
		crv.add_child(cr_close)

func _make_station_slot(parent_box: HBoxContainer, title_txt: String) -> TextureRect:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	parent_box.add_child(box)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(46, 46)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.14, 0.22, 0.92)
	sb.border_color = Color("#FF9E48")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	pc.add_theme_stylebox_override("panel", sb)
	box.add_child(pc)
	var tr := TextureRect.new()
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(34, 34)
	pc.add_child(tr)
	var tl := Label.new()
	tl.text = title_txt
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.add_theme_font_size_override("font_size", 10)
	tl.add_theme_color_override("font_color", Color("#D8E2F0"))
	box.add_child(tl)
	return tr

func open_modal(target: ModalType) -> void:
	# Máquina de estados única: cierra automáticamente cualquier otro panel antes de abrir el nuevo
	if pause_panel != null: pause_panel.visible = false
	if craft_panel != null: craft_panel.visible = false
	if furnace_panel != null: furnace_panel.visible = false
	if chest_panel != null: chest_panel.visible = false
	if trade_panel != null: trade_panel.visible = false
	if creative_panel != null: creative_panel.visible = false
	active_modal = target
	get_tree().paused = (target == ModalType.PAUSE)
	match target:
		ModalType.PAUSE:
			if pause_panel != null:
				pause_panel.visible = true
				pause_panel.move_to_front()
			if player != null:
				player.save_progress(true)
		ModalType.INVENTORY:
			craft_cat = "bag"
			_populate_craft()
			if craft_panel != null:
				craft_panel.visible = true
		ModalType.CRAFTING:
			if craft_cat == "bag":
				craft_cat = "blocks"
			_populate_craft()
			if craft_panel != null:
				craft_panel.visible = true
		ModalType.CREATIVE:
			if creative_panel != null:
				creative_panel.visible = true
		ModalType.FURNACE:
			_populate_furnace()
			if furnace_panel != null:
				furnace_panel.visible = true
		ModalType.CHEST:
			_populate_chest()
			if chest_panel != null:
				chest_panel.visible = true
		ModalType.TRADE:
			if trade_panel != null:
				trade_panel.visible = true
		_:
			pass

func _open_craft() -> void:
	open_modal(ModalType.NONE if active_modal == ModalType.CRAFTING else ModalType.CRAFTING)

func _populate_craft() -> void:
	if craft_list == null or player == null:
		return
	for c in craft_list.get_children():
		c.queue_free()

	# Resaltar pestaña activa
	for k in craft_tab_btns.keys():
		var tb: Button = craft_tab_btns[k]
		tb.modulate = Color("#F4B942") if str(k) == craft_cat else Color.WHITE

	if craft_cat == "bag":
		# Botones estilo Terraria: Ordenar + Guardar rápido en cofres cercanos (< 6 bloques)
		var qol_row := HBoxContainer.new()
		qol_row.add_theme_constant_override("separation", 8)
		craft_list.add_child(qol_row)

		var b_sort := Button.new()
		b_sort.text = "⇅ Ordenar"
		b_sort.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_sort.modulate = Color("#72D8FF")
		b_sort.pressed.connect(func() -> void:
			player.sort_inventory()
			_populate_craft()
		)
		qol_row.add_child(b_sort)

		var b_qstack := Button.new()
		b_qstack.text = "📦 Guardar rápido (Cofres <6m)"
		b_qstack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_qstack.modulate = Color("#7CE070")
		b_qstack.pressed.connect(func() -> void:
			player.quick_stack_to_nearby_chests()
			_populate_craft()
		)
		qol_row.add_child(b_qstack)

		# 3 Ranuras de Accesorios estilo Terraria
		var acc_title := Label.new()
		acc_title.text = "ACCESORIOS EQUIPADOS (Toca para retirar):"
		acc_title.add_theme_font_size_override("font_size", 11)
		acc_title.add_theme_color_override("font_color", Color("#78FFF6"))
		craft_list.add_child(acc_title)

		var acc_row := HBoxContainer.new()
		acc_row.add_theme_constant_override("separation", 6)
		craft_list.add_child(acc_row)
		for ai in range(player.accessories.size()):
			var acc_id: int = player.accessories[ai]
			var acc_idx: int = ai
			var ab := Button.new()
			ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ab.custom_minimum_size = Vector2(0, 38)
			if acc_id > 0:
				ab.text = TexFactory.get_item_name(acc_id)
				ab.icon = TexFactory.get_item_icon(acc_id)
				ab.modulate = Color("#78FFF6")
				ab.pressed.connect(func() -> void:
					player.unequip_accessory(acc_idx)
					_populate_craft()
				)
			else:
				ab.text = "Ranura %d (Vacía)" % (ai + 1)
				ab.disabled = true
			acc_row.add_child(ab)

		var info_l := Label.new()
		info_l.text = "Mochila (slots 7..23): toca un ítem para equiparlo"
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
				ic.custom_minimum_size = Vector2(32, 32)
				row.add_child(ic)
				var slot_i: int = i
				var b := Button.new()
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.text = "%s (x%d) → Hotbar" % [TexFactory.get_item_name(iid), icnt]
				b.pressed.connect(func() -> void:
					player.swap_slots(player.selected_slot, slot_i)
					_populate_craft()
				)
				row.add_child(b)
				if player.is_accessory_item(iid):
					var ba := Button.new()
					ba.text = "Equipar Acc."
					ba.modulate = Color("#78FFF6")
					ba.pressed.connect(func() -> void:
						player.equip_accessory_from_slot(slot_i)
						_populate_craft()
					)
					row.add_child(ba)
		if not any_bag:
			var emp := Label.new(); emp.text = "Mochila vacía (los ítems extra se guardan aquí automáticamente)."
			craft_list.add_child(emp)
		return

	var shown_cnt: int = 0
	for r_raw in RECIPES:
		var rec: Dictionary = r_raw
		if craft_search_txt == "" and str(rec["cat"]) != craft_cat:
			continue
		if craft_search_txt != "" and str(rec["label"]).to_lower().find(craft_search_txt) == -1:
			continue
		var can: bool = true
		var cost_list: Array = rec["cost"]
		for pair_raw in cost_list:
			var pair: Array = pair_raw
			if player.count_item(int(pair[0])) < int(pair[1]):
				can = false
		if craft_only_craftable and not can:
			continue
		shown_cnt += 1

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		craft_list.add_child(row)

		var ic := TextureRect.new()
		ic.texture = TexFactory.get_item_icon(int(rec["out"]))
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(34, 34)
		row.add_child(ic)

		var info_col := VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.add_theme_constant_override("separation", 1)
		row.add_child(info_col)

		var name_l := Label.new()
		name_l.text = str(rec["label"])
		name_l.add_theme_font_size_override("font_size", 13)
		name_l.add_theme_color_override("font_color", Color("#FFF6E5") if can else Color("#A5B0C2"))
		info_col.add_child(name_l)

		var req_row := HBoxContainer.new()
		req_row.add_theme_constant_override("separation", 8)
		info_col.add_child(req_row)

		for pair_raw in cost_list:
			var pair: Array = pair_raw
			var req_id: int = int(pair[0])
			var req_qty: int = int(pair[1])
			var have: int = player.count_item(req_id)
			var sym: String = ElementsDB.get_symbol_for_item(req_id)
			var tag: String = sym if sym != "" else TexFactory.get_item_name(req_id).substr(0, 10)
			var rl := Label.new()
			rl.text = "%s: %d/%d" % [tag, have, req_qty]
			rl.add_theme_font_size_override("font_size", 11)
			rl.add_theme_color_override("font_color", Color("#6CE67A") if have >= req_qty else Color("#F26C6C"))
			req_row.add_child(rl)

		var b := Button.new()
		b.custom_minimum_size = Vector2(96, 34)
		b.text = "Craftear"
		b.disabled = not can
		b.modulate = Color("#7CE070") if can else Color(0.75, 0.75, 0.80)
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
	if shown_cnt == 0:
		var no_rec := Label.new()
		no_rec.text = "Sin recetas crafteables aquí · Desactiva 'Solo crafteables' para ver todas."
		no_rec.add_theme_font_size_override("font_size", 12)
		no_rec.add_theme_color_override("font_color", Color("#C8D4E4"))
		craft_list.add_child(no_rec)

func _find_available_fuel() -> int:
	if player == null:
		return 0
	for fid: int in ElementsDB.FUELS:
		if player.count_item(fid) > 0:
			return fid
	return 0

func _open_furnace() -> void:
	open_modal(ModalType.FURNACE)

func _populate_furnace() -> void:
	if furnace_list == null or player == null:
		return
	for c in furnace_list.get_children():
		c.queue_free()

	var fuel_id: int = _find_available_fuel()
	if furnace_fuel_icon != null:
		furnace_fuel_icon.texture = TexFactory.get_item_icon(fuel_id) if fuel_id > 0 else null
	if not _smelt_active.is_empty():
		if furnace_in_icon != null: furnace_in_icon.texture = TexFactory.get_item_icon(int(_smelt_active["mat1"]))
		if furnace_out_icon != null: furnace_out_icon.texture = TexFactory.get_item_icon(int(_smelt_active["out"]))
	else:
		if furnace_in_icon != null: furnace_in_icon.texture = null
		if furnace_out_icon != null: furnace_out_icon.texture = null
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
		b.custom_minimum_size = Vector2(215, 32)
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
	open_modal(ModalType.CHEST)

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
		if arr.size() >= 20:
			_show_notice("Cofre lleno (20/20 slots)")
			return
		arr.append({ "id": iid, "count": 1 })
	player.consume_item(iid, 1)
	GameState.play_sfx("pop")
	_populate_chest()

func _populate_chest() -> void:
	if chest_grid == null or player == null or player.world == null:
		return
	for c in chest_grid.get_children():
		c.queue_free()
	var arr: Array = player.world.get_chest_items(_active_chest_cell)
	for slot_i in range(20):
		var b := Button.new()
		b.custom_minimum_size = Vector2(70, 52)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.10, 0.13, 0.20, 0.88)
		sb.border_color = Color("#B87B3A") if slot_i < arr.size() else Color(0.32, 0.36, 0.44, 0.45)
		sb.set_border_width_all(2 if slot_i < arr.size() else 1)
		sb.set_corner_radius_all(8)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		if slot_i < arr.size() and arr[slot_i] is Dictionary:
			var entry: Dictionary = arr[slot_i]
			var iid: int = int(entry.get("id", 0))
			var icnt: int = int(entry.get("count", 0))
			if iid > 0 and icnt > 0:
				var ic := TextureRect.new()
				ic.texture = TexFactory.get_item_icon(iid)
				ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				ic.offset_left = 10; ic.offset_right = -10; ic.offset_top = 6; ic.offset_bottom = -10
				ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				b.add_child(ic)
				var cl := Label.new()
				cl.text = str(icnt)
				cl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
				cl.offset_left = -28; cl.offset_right = -4; cl.offset_top = -17; cl.offset_bottom = -2
				cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				cl.add_theme_font_size_override("font_size", 11)
				cl.add_theme_color_override("font_color", Color.WHITE)
				cl.add_theme_color_override("font_shadow_color", Color.BLACK)
				cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				b.add_child(cl)
				var idx: int = slot_i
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
		chest_grid.add_child(b)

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
	open_modal(ModalType.TRADE)

func _toggle_pause() -> void:
	open_modal(ModalType.NONE if active_modal == ModalType.PAUSE else ModalType.PAUSE)

func _on_mana(m_val: float, max_m_val: float) -> void:
	if mana_bar != null:
		mana_bar.max_value = maxf(1.0, max_m_val)
		mana_bar.value = m_val

func _on_vitals(h: float, hg: float) -> void:
	if hp_bar != null:
		if player != null:
			hp_bar.max_value = player.max_hp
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

func _on_rpg(lvl: int, xp: int, xp_need: int) -> void:
	if lvl_lbl != null:
		lvl_lbl.text = "Nv.%d" % lvl
	if xp_bar != null:
		xp_bar.max_value = float(maxi(1, xp_need))
		xp_bar.value = float(xp)
