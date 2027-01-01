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
var mission_pill: PanelContainer = null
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
var inv_left_tab: String = "bag"
var inv_left_list: VBoxContainer = null
var inv_left_tab_btns: Dictionary = {}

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
var chest_inv_grid: GridContainer = null
var _active_chest_cell: Vector3i = Vector3i.ZERO

var trade_panel: PanelContainer = null
var trade_list: VBoxContainer = null
var creative_panel: PanelContainer = null
class DashCooldownRing extends Control:
	var ratio: float = 0.0
	func _draw() -> void:
		if ratio <= 0.005:
			return
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.5 - 5.0
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * ratio, 32, Color("#68F4FF", 0.92), 5.0, true)

var _notice_timer: float = 0.0
var damage_flash: ColorRect = null
var _dmg_flash_a: float = 0.0
var dash_btn: Button = null
var dash_ring: DashCooldownRing = null
var shield_btn: Button = null
var shape_touch_btn: Button = null
var hytale_inv_ui: HytaleInventoryUI = null
var zone_banner_panel: PanelContainer = null
var zone_title_lbl: Label = null
var zone_sub_lbl: Label = null
var _zone_banner_t: float = 0.0
var _zone_scan_t: float = 0.4
var _last_zone_id: int = -1
var _visited_zones: Dictionary = {}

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
	{ "cat": "survival", "out": 155, "qty": 1, "cost": [[8, 2], [3, 4]], "label": "Piedra de Hogar (Regreso)" },

	# === MUEBLES FUNCIONALES ===
	{ "cat": "furniture", "out": 96,  "qty": 1, "cost": [[5, 4], [24, 2]], "label": "Mesa de Madera" },
	{ "cat": "furniture", "out": 95,  "qty": 1, "cost": [[5, 3], [24, 2]], "label": "Silla de Madera" },
	{ "cat": "furniture", "out": 109, "qty": 1, "cost": [[5, 6], [28, 1]], "label": "Estantería" },
	{ "cat": "furniture", "out": 92,  "qty": 1, "cost": [[5, 8]], "label": "Cofre Almacén" },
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
		if craft_panel != null and craft_panel.visible:
			_populate_left_panel()
			_populate_craft()
	)
	player.notify_corner.connect(_show_notice)
	player.player_damaged.connect(_on_player_damaged)
	player.mining_progress.connect(_on_mine_prog)
	player.mission_updated.connect(_on_mission)
	player.open_furnace.connect(_open_furnace)
	player.open_craft.connect(_open_craft)
	player.open_chest.connect(_open_chest)
	player.open_trade.connect(_open_trade)
	if player.world != null:
		player.world.structure_discovered.connect(_on_structure_banner)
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
	if _dmg_flash_a > 0.0 and damage_flash != null:
		_dmg_flash_a = maxf(0.0, _dmg_flash_a - delta * 2.4)
		damage_flash.color = Color(0.88, 0.12, 0.12, _dmg_flash_a)
		damage_flash.visible = _dmg_flash_a > 0.01

	# Indicador circular de enfriamiento de Dash (1.5s) y estado de Escudo
	if player != null and is_instance_valid(player):
		if dash_ring != null:
			var dr: float = player.get_dash_cd_ratio()
			if absf(dr - dash_ring.ratio) > 0.004 or (dr == 0.0 and dash_ring.ratio > 0.0):
				dash_ring.ratio = dr
				dash_ring.queue_redraw()
			if dash_btn != null:
				dash_btn.modulate = Color(0.70, 0.84, 0.92, 0.82) if dr > 0.0 else Color.WHITE
		if shield_btn != null:
			var has_sh: bool = player.has_shield_available()
			shield_btn.visible = has_sh
			if not has_sh and player.is_blocking:
				player.set_shield_block(false)
			if has_sh:
				shield_btn.modulate = Color("#FFE278") if player.is_blocking else Color.WHITE

		# Detección de cambio de Zona Hytale cada 0.6s
		_zone_scan_t -= delta
		if _zone_scan_t <= 0.0 and player.world != null:
			_zone_scan_t = 0.60
			var zinfo: Dictionary = player.world.get_zone_info(player.global_position)
			var zid: int = int(zinfo.get("id", 1))
			if zid != _last_zone_id:
				_last_zone_id = zid
				if not _visited_zones.has(zid):
					_visited_zones[zid] = true
					var zname: String = str(zinfo.get("name", "ZONA 1"))
					var zsub: String = str(zinfo.get("sub", ""))
					var zcol: Color = zinfo.get("col", Color("#7EE67A"))
					show_zone_banner(zname, zsub, zcol)

	# Fade-in / fade-out elegante del banner de Zona/Estructura (centro superior)
	if zone_banner_panel != null and _zone_banner_t > 0.0:
		_zone_banner_t = maxf(0.0, _zone_banner_t - delta)
		var top_y: float = 74.0 if (boss_panel != null and boss_panel.visible) else 14.0
		zone_banner_panel.offset_top = top_y
		zone_banner_panel.offset_bottom = top_y + 56.0
		var alpha_z: float = 1.0
		if _zone_banner_t > 3.4:
			alpha_z = clampf((4.0 - _zone_banner_t) / 0.6, 0.0, 1.0)
		elif _zone_banner_t < 0.85:
			alpha_z = clampf(_zone_banner_t / 0.85, 0.0, 1.0)
		zone_banner_panel.modulate.a = alpha_z
		zone_banner_panel.visible = (_zone_banner_t > 0.01)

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
	xbg.bg_color = Color(0.068, 0.104, 0.156, 0.76)
	xbg.border_color = Color(0.84, 0.72, 0.36, 0.50)
	xbg.set_border_width_all(1)
	xbg.set_corner_radius_all(4)
	xp_bar.add_theme_stylebox_override("background", xbg)
	var xf := StyleBoxFlat.new()
	xf.bg_color = Color("#38E8A8")
	xf.set_corner_radius_all(3)
	xp_bar.add_theme_stylebox_override("fill", xf)
	xp_row.add_child(xp_bar)

	# Esquina superior izquierda: Minimapa 2x grande (176x202 px) + Coordenadas
	minimap = Minimap.new()
	minimap.player = player
	minimap.position = Vector2(14, 12)
	root.add_child(minimap)

	# Objetivo breve opcional en pastilla oscura translúcida (100% legible sobre cualquier cielo)
	mission_pill = PanelContainer.new()
	mission_pill.position = Vector2(194, 14)
	mission_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mpsb := StyleBoxFlat.new()
	mpsb.bg_color = Color(0.068, 0.104, 0.156, 0.74)
	mpsb.border_color = Color(0.84, 0.72, 0.36, 0.56)
	mpsb.set_border_width_all(1)
	mpsb.set_corner_radius_all(8)
	mpsb.content_margin_left = 10
	mpsb.content_margin_right = 10
	mpsb.content_margin_top = 4
	mpsb.content_margin_bottom = 4
	mission_pill.add_theme_stylebox_override("panel", mpsb)
	root.add_child(mission_pill)

	mission_lbl = Label.new()
	mission_lbl.add_theme_font_size_override("font_size", 12)
	mission_lbl.add_theme_color_override("font_color", Color("#F5F0E4"))
	mission_lbl.add_theme_color_override("font_shadow_color", Color(0.03, 0.05, 0.09, 0.95))
	mission_lbl.add_theme_constant_override("shadow_offset_y", 1)
	mission_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mission_pill.add_child(mission_lbl)

	# Destello rojo de alerta al recibir daño (cierra modales automáticamente)
	damage_flash = ColorRect.new()
	damage_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	damage_flash.color = Color(0.88, 0.12, 0.12, 0.0)
	damage_flash.visible = false
	damage_flash.z_index = 150
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(damage_flash)

	# Banner superior de avisos de jefe/victoria separado limpiamente de números de daño 3D
	corner_lbl = Label.new()
	corner_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	corner_lbl.offset_left = -280; corner_lbl.offset_right = 280
	corner_lbl.offset_top = 74; corner_lbl.offset_bottom = 108
	corner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	corner_lbl.add_theme_font_size_override("font_size", 15)
	corner_lbl.add_theme_color_override("font_color", Color("#FFE07A"))
	corner_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.06, 0.1, 0.96))
	corner_lbl.add_theme_constant_override("shadow_offset_y", 2)
	corner_lbl.visible = false
	corner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(corner_lbl)

	# Banner elegante estilo Hytale al descubrir Zona o Estructura (centro superior, nunca tapa minimapa)
	zone_banner_panel = PanelContainer.new()
	zone_banner_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	zone_banner_panel.offset_left = -225; zone_banner_panel.offset_right = 225
	zone_banner_panel.offset_top = 14; zone_banner_panel.offset_bottom = 70
	zone_banner_panel.visible = false
	zone_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var zsb := StyleBoxFlat.new()
	zsb.bg_color = Color(0.05, 0.08, 0.15, 0.82)
	zsb.border_color = Color("#F4B942")
	zsb.set_border_width_all(2)
	zsb.set_corner_radius_all(14)
	zsb.set_content_margin_all(6)
	zone_banner_panel.add_theme_stylebox_override("panel", zsb)
	root.add_child(zone_banner_panel)

	var zvb := VBoxContainer.new()
	zvb.alignment = BoxContainer.ALIGNMENT_CENTER
	zvb.add_theme_constant_override("separation", 1)
	zvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone_banner_panel.add_child(zvb)

	zone_title_lbl = Label.new()
	zone_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zone_title_lbl.add_theme_font_size_override("font_size", 16)
	zone_title_lbl.add_theme_color_override("font_color", Color("#FFF3D4"))
	zone_title_lbl.add_theme_color_override("font_shadow_color", Color(0.04, 0.05, 0.09, 0.95))
	zone_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zvb.add_child(zone_title_lbl)

	zone_sub_lbl = Label.new()
	zone_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zone_sub_lbl.add_theme_font_size_override("font_size", 11)
	zone_sub_lbl.add_theme_color_override("font_color", Color("#C6D8EA"))
	zone_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zvb.add_child(zone_sub_lbl)

	# Esquina superior derecha: Botón PAUSA / AJUSTES moderno biselado de 72x72 px
	var top_r := HBoxContainer.new()
	top_r.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top_r.offset_left = -310; top_r.offset_right = -18; top_r.offset_top = 14; top_r.offset_bottom = 88
	top_r.alignment = BoxContainer.ALIGNMENT_END
	top_r.add_theme_constant_override("separation", 10)
	root.add_child(top_r)

	if GameState.creative_mode:
		var b_fly := _pill_btn("Volar")
		b_fly.custom_minimum_size = Vector2(92, 62)
		b_fly.add_theme_font_size_override("font_size", 16)
		b_fly.pressed.connect(func() -> void:
			var on: bool = player.toggle_fly()
			b_fly.modulate = Color("#2EC4B6") if on else Color.WHITE
		)
		top_r.add_child(b_fly)

		var b_blocks := _pill_btn("Bloques")
		b_blocks.custom_minimum_size = Vector2(100, 62)
		b_blocks.add_theme_font_size_override("font_size", 16)
		b_blocks.pressed.connect(func() -> void:
			open_modal(ModalType.NONE if active_modal == ModalType.CREATIVE else ModalType.CREATIVE)
		)
		top_r.add_child(b_blocks)

	var b_pause := Button.new()
	b_pause.text = "⚙"
	b_pause.custom_minimum_size = Vector2(66, 66)
	b_pause.add_theme_font_size_override("font_size", 31)
	b_pause.add_theme_color_override("font_color", Color("#FFF6E5"))
	b_pause.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.09, 0.90))
	b_pause.add_theme_constant_override("outline_size", 2)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.068, 0.104, 0.156, 0.56)
	psb.border_color = Color(0.90, 0.76, 0.40, 0.82)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(16)
	psb.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
	psb.shadow_size = 5
	psb.shadow_offset = Vector2(0, 2)
	b_pause.add_theme_stylebox_override("normal", psb)
	var psb_p := psb.duplicate() as StyleBoxFlat
	psb_p.bg_color = Color(0.14, 0.21, 0.32, 0.76)
	psb_p.border_color = Color("#FFE28A")
	b_pause.add_theme_stylebox_override("hover", psb_p)
	b_pause.add_theme_stylebox_override("pressed", psb_p)
	b_pause.pivot_offset = Vector2(33, 33)
	b_pause.button_down.connect(func() -> void: b_pause.scale = Vector2(0.92, 0.92))
	b_pause.button_up.connect(func() -> void: b_pause.scale = Vector2.ONE)
	b_pause.pressed.connect(_toggle_pause)
	top_r.add_child(b_pause)

	# Joystick izquierdo escalado +20% (264x264 px)
	var joy := VirtualJoystick.new()
	joy.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	joy.offset_left = 18; joy.offset_right = 282; joy.offset_top = -282; joy.offset_bottom = -18
	joy.moved.connect(player.set_joystick)
	root.add_child(joy)

	# Botones circulares derechos escalados +20% (124-136 px) en arco ergonómico
	var b_mine := _circle_btn("⛏\nMinar", Vector2(-296, -280), 136, Color(0.76, 0.24, 0.22, 0.68), Color("#FF9470"))
	b_mine.button_down.connect(player.start_mine_or_attack)
	b_mine.button_up.connect(player.stop_mine)
	root.add_child(b_mine)

	var b_place := _circle_btn("▣\nUsar", Vector2(-150, -296), 134, Color(0.12, 0.54, 0.58, 0.68), Color("#46F0E2"))
	b_place.pressed.connect(player.trigger_place_or_use)
	root.add_child(b_place)

	var b_jump := _circle_btn("▲\nSaltar", Vector2(-152, -148), 136, Color(0.20, 0.60, 0.28, 0.72), Color("#86EE78"))
	b_jump.button_down.connect(func() -> void:
		player.fly_up_held = true
		player.trigger_jump()
	)
	b_jump.button_up.connect(func() -> void: player.fly_up_held = false)
	root.add_child(b_jump)

	var b_crouch := _circle_btn("▼\nAgach", Vector2(-288, -134), 124, Color(0.12, 0.16, 0.26, 0.70), Color(0.92, 0.90, 0.86, 0.64))
	b_crouch.button_down.connect(func() -> void: player.fly_down_held = true)
	b_crouch.button_up.connect(func() -> void: player.fly_down_held = false)
	b_crouch.pressed.connect(func() -> void:
		var on: bool = player.toggle_crouch()
		b_crouch.modulate = Color("#F4B942") if on else Color.WHITE
	)
	root.add_child(b_crouch)

	var b_craft := _circle_btn("⚒\nInv/Cr", Vector2(-422, -168), 124, Color(0.50, 0.32, 0.12, 0.74), Color("#F4B942"))
	b_craft.pressed.connect(_open_craft)
	root.add_child(b_craft)

	# Botón táctil Dash (Esquivar) con anillo circular de enfriamiento de 1.5s
	dash_btn = _circle_btn("💨\nDash", Vector2(-422, -298), 114, Color(0.10, 0.42, 0.58, 0.74), Color("#78F4FF"))
	dash_btn.pressed.connect(func() -> void:
		player.trigger_dash()
	)
	root.add_child(dash_btn)

	dash_ring = DashCooldownRing.new()
	dash_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dash_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dash_btn.add_child(dash_ring)

	# Botón táctil Escudo / Bloqueo (solo visible cuando el jugador lleva un Escudo equipado)
	shield_btn = _circle_btn("🛡\nBloq", Vector2(-296, -402), 106, Color(0.24, 0.32, 0.46, 0.78), Color("#E8C872"))
	shield_btn.visible = player.has_shield_available()
	shield_btn.button_down.connect(func() -> void:
		player.set_shield_block(true)
	)
	shield_btn.button_up.connect(func() -> void:
		player.set_shield_block(false)
	)
	root.add_child(shield_btn)

	# Botón táctil Forma (solo visible al sostener bloques construibles, separado de Dash e Inv/Cr)
	shape_touch_btn = _circle_btn("◧\nForma", Vector2(-150, -408), 98, Color(0.16, 0.24, 0.38, 0.78), Color("#D4AF37"))
	shape_touch_btn.visible = player.is_holding_buildable_block()
	shape_touch_btn.pressed.connect(func() -> void:
		var sname: String = player.cycle_build_shape()
		if slab_btn != null:
			slab_btn.text = "Forma: " + sname
			slab_btn.modulate = Color("#F4B942") if sname != "Bloque" else Color.WHITE
		shape_touch_btn.modulate = Color("#FFE278") if sname != "Bloque" else Color.WHITE
	)
	root.add_child(shape_touch_btn)

	# Centro inferior: Nombre del ítem + Vida/Hambre + Botón Forma + Hotbar (+20%)
	var bot := VBoxContainer.new()
	bot.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bot.offset_left = -286; bot.offset_right = 286; bot.offset_top = -128; bot.offset_bottom = -8
	bot.alignment = BoxContainer.ALIGNMENT_END
	bot.add_theme_constant_override("separation", 4)
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bot)

	item_name_lbl = Label.new()
	item_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item_name_lbl.add_theme_font_size_override("font_size", 14)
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

	slab_btn = _pill_btn("Forma: Bloque")
	slab_btn.custom_minimum_size = Vector2(118, 30)
	slab_btn.add_theme_font_size_override("font_size", 13)
	slab_btn.pressed.connect(func() -> void:
		var sname: String = player.cycle_build_shape()
		slab_btn.text = "Forma: " + sname
		slab_btn.modulate = Color("#F4B942") if sname != "Bloque" else Color.WHITE
	)
	vrow.add_child(slab_btn)

	hunger_bar = _vital_bar(Color("#E89B3C"))
	hunger_bar.visible = not GameState.creative_mode
	vrow.add_child(hunger_bar)

	mana_bar = _vital_bar(Color("#3C98FF"))
	mana_bar.custom_minimum_size = Vector2(88, 10)
	mana_bar.visible = not GameState.creative_mode
	vrow.add_child(mana_bar)

	var hb_frame := PanelContainer.new()
	hb_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var hb_sb := StyleBoxFlat.new()
	hb_sb.bg_color = Color(0.068, 0.104, 0.156, 0.66)
	hb_sb.border_color = Color(0.84, 0.72, 0.36, 0.56)
	hb_sb.set_border_width_all(2)
	hb_sb.set_corner_radius_all(12)
	hb_sb.content_margin_left = 6
	hb_sb.content_margin_right = 6
	hb_sb.content_margin_top = 5
	hb_sb.content_margin_bottom = 5
	hb_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	hb_sb.shadow_size = 6
	hb_sb.shadow_offset = Vector2(0, 2)
	hb_frame.add_theme_stylebox_override("panel", hb_sb)
	bot.add_child(hb_frame)

	hotbar_box = HBoxContainer.new()
	hotbar_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hotbar_box.add_theme_constant_override("separation", 5)
	hb_frame.add_child(hotbar_box)

	_build_modals(root)

func _vital_bar(col: Color) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(106, 11)
	pb.show_percentage = false
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color(0.068, 0.104, 0.156, 0.78)
	sb_bg.border_color = Color(0.84, 0.72, 0.36, 0.52)
	sb_bg.set_border_width_all(1)
	sb_bg.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("background", sb_bg)
	var sb_f := StyleBoxFlat.new()
	sb_f.bg_color = col
	sb_f.set_corner_radius_all(3)
	pb.add_theme_stylebox_override("fill", sb_f)
	return pb

func _pill_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", Color("#F5EFE2"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.068, 0.104, 0.156, 0.58)
	sb.border_color = Color(0.84, 0.72, 0.36, 0.62)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(5)
	b.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.13, 0.19, 0.28, 0.74)
	sb_h.border_color = Color("#E5C267")
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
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
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color("#FFF9EE"))
	b.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.09, 0.92))
	b.add_theme_constant_override("outline_size", 2)
	b.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.08, 0.85))
	b.add_theme_constant_override("shadow_offset_y", 2)
	# Cristal oscuro translúcido Hytale (alpha 0.52) con matiz sutil del color de acción y borde brillante de 2px
	var glass_base := Color(0.068, 0.104, 0.156, 1.0).lerp(Color(bg.r, bg.g, bg.b, 1.0), 0.24)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(glass_base.r, glass_base.g, glass_base.b, 0.52)
	sb.border_color = Color(border.r, border.g, border.b, 0.88)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(diam / 2)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 2)
	b.add_theme_stylebox_override("normal", sb)
	var sb_p := sb.duplicate() as StyleBoxFlat
	var press_col: Color = glass_base.lerp(Color(border.r, border.g, border.b, 1.0), 0.38)
	sb_p.bg_color = Color(press_col.r, press_col.g, press_col.b, 0.70)
	sb_p.border_color = Color(minf(1.0, border.r + 0.12), minf(1.0, border.g + 0.12), minf(1.0, border.b + 0.12), 0.98)
	b.add_theme_stylebox_override("hover", sb_p)
	b.add_theme_stylebox_override("pressed", sb_p)
	b.button_down.connect(func() -> void: b.scale = Vector2(0.92, 0.92))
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
	var show_shape: bool = player.is_holding_buildable_block()
	if slab_btn != null:
		slab_btn.visible = show_shape
		if show_shape:
			var sname: String = player.get_build_shape_name()
			slab_btn.text = "Forma: " + sname
			slab_btn.modulate = Color("#F4B942") if sname != "Bloque" else Color.WHITE
	if shape_touch_btn != null:
		shape_touch_btn.visible = show_shape
		if show_shape:
			shape_touch_btn.modulate = Color("#FFE278") if player.get_build_shape_name() != "Bloque" else Color.WHITE
	if shield_btn != null:
		shield_btn.visible = player.has_shield_available()

	var slot_count: int = mini(PlayerController.HOTBAR_SIZE, player.inventory.size())
	for i in range(slot_count):
		var it: Dictionary = player.inventory[i]
		var id: int = int(it.get("id", 0))
		var cnt: int = int(it.get("count", 0))
		var b := Button.new()
		b.custom_minimum_size = Vector2(52, 52)
		var is_sel: bool = (i == player.selected_slot)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.11, 0.16, 0.24, 0.86) if is_sel else Color(0.068, 0.104, 0.156, 0.62)
		sb.border_color = Color("#E5C267") if is_sel else Color(0.55, 0.64, 0.76, 0.34)
		sb.set_border_width_all(2 if is_sel else 1)
		sb.set_corner_radius_all(8)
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
			icon.offset_left = 3; icon.offset_right = -3; icon.offset_top = 3; icon.offset_bottom = -3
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

		var num_l := Label.new()
		num_l.text = str(i + 1)
		num_l.offset_left = 3; num_l.offset_top = 1
		num_l.add_theme_font_size_override("font_size", 10)
		num_l.add_theme_color_override("font_color", Color(0.84, 0.72, 0.30, 0.85))
		num_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(num_l)

		var idx: int = i
		b.pressed.connect(func() -> void: player.select_slot(idx))
		hotbar_box.add_child(b)
	if hytale_inv_ui != null and hytale_inv_ui.visible:
		hytale_inv_ui.refresh_all()

func _style_pause_btn(txt: String, bg_col: Color, border_col: Color, min_h: int = 36) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, min_h)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", Color("#FAF4E6"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(2 if border_col == Color("#F4C858") else 1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(6)
	b.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = bg_col.lightened(0.14)
	sb_h.border_color = Color("#F4C858")
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
	return b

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

	var pt := Label.new(); pt.text = "PAUSA · TERRALUM v2.8.4"; pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
		var vb := _style_pause_btn(lbl_txt, Color(0.10, 0.16, 0.25, 0.94), Color(0.62, 0.72, 0.84, 0.45), 32)
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.pressed.connect(func() -> void:
			GameState.view_distance_chunks = vd_val
			_show_notice("Visión: " + lbl_txt)
		)
		vd_row.add_child(vb)

	var sh_btn := _style_pause_btn("Sombras: ON" if GameState.shadows_enabled else "Sombras: OFF", Color(0.10, 0.16, 0.25, 0.94), Color(0.78, 0.68, 0.40, 0.55), 36)
	sh_btn.pressed.connect(func() -> void:
		GameState.shadows_enabled = not GameState.shadows_enabled
		sh_btn.text = "Sombras: ON" if GameState.shadows_enabled else "Sombras: OFF"
	)
	pv.add_child(sh_btn)

	var b_save := _style_pause_btn("Guardar Mundo", Color(0.10, 0.16, 0.25, 0.94), Color(0.78, 0.68, 0.40, 0.55), 36)
	b_save.pressed.connect(func() -> void: player.save_progress(false))
	pv.add_child(b_save)

	var b_res := _style_pause_btn("Continuar", Color("#2B8A5E"), Color("#F4C858"), 40)
	b_res.pressed.connect(_toggle_pause)
	pv.add_child(b_res)

	var b_menu := _style_pause_btn("Menú Principal", Color(0.24, 0.13, 0.17, 0.92), Color(0.78, 0.42, 0.46, 0.62), 36)
	b_menu.pressed.connect(func() -> void:
		player.save_progress(true)
		if player.world != null:
			player.world.shutdown_workers()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	pv.add_child(b_menu)

	# 2. Panel Dividido estilo Minecraft: Izquierda (Mochila / Ropa / Bestiario) + Derecha (Crafteo)
	hytale_inv_ui = HytaleInventoryUI.new()
	hytale_inv_ui.visible = false
	root.add_child(hytale_inv_ui)
	hytale_inv_ui.setup(player, RECIPES)
	hytale_inv_ui.close_requested.connect(func() -> void: open_modal(ModalType.NONE))

	craft_panel = PanelContainer.new()
	craft_panel.z_index = 20
	craft_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	craft_panel.offset_left = -430; craft_panel.offset_right = 430
	craft_panel.offset_top = -245; craft_panel.offset_bottom = 245
	craft_panel.visible = false
	_style_modal(craft_panel, Color("#F4B942"))
	root.add_child(craft_panel)

	var outer_v := VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 6)
	craft_panel.add_child(outer_v)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 8)
	outer_v.add_child(hdr_row)

	craft_title_lbl = Label.new()
	craft_title_lbl.text = "INVENTARIO, EQUIPO Y CRAFTEO · TERRALUM v2.8.4"
	craft_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_title_lbl.add_theme_font_size_override("font_size", 15)
	craft_title_lbl.add_theme_color_override("font_color", Color("#F4B942"))
	hdr_row.add_child(craft_title_lbl)

	var c_close := Button.new()
	c_close.text = "✕ Cerrar"
	c_close.custom_minimum_size = Vector2(96, 30)
	c_close.pressed.connect(func() -> void: open_modal(ModalType.NONE))
	hdr_row.add_child(c_close)

	var split_h := HBoxContainer.new()
	split_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split_h.add_theme_constant_override("separation", 10)
	outer_v.add_child(split_h)

	# --- PANEL IZQUIERDO: Mochila / Ropa & Equipo / Bestiario ---
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(392, 410)
	left_col.add_theme_constant_override("separation", 6)
	split_h.add_child(left_col)

	var ltabs := HBoxContainer.new()
	ltabs.add_theme_constant_override("separation", 5)
	left_col.add_child(ltabs)
	var lcats: Array = [
		["bag", "Mochila"],
		["equip", "Ropa / Equipo"],
		["bestiary", "Bestiario"]
	]
	for lc_raw in lcats:
		var lc_pair: Array = lc_raw
		var lck: String = str(lc_pair[0])
		var ltb := Button.new()
		ltb.text = str(lc_pair[1])
		ltb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ltb.custom_minimum_size = Vector2(0, 32)
		ltb.add_theme_font_size_override("font_size", 12)
		ltb.pressed.connect(func() -> void:
			inv_left_tab = lck
			_populate_left_panel()
		)
		ltabs.add_child(ltb)
		inv_left_tab_btns[lck] = ltb

	var lsc := ScrollContainer.new()
	lsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lsc.custom_minimum_size = Vector2(390, 365)
	lsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_col.add_child(lsc)
	inv_left_list = VBoxContainer.new()
	inv_left_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_left_list.add_theme_constant_override("separation", 6)
	lsc.add_child(inv_left_list)

	# --- PANEL DERECHO: Mesa de Crafteo con filtro y búsqueda ---
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 6)
	split_h.add_child(right_col)

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 4)
	right_col.add_child(tabs)
	var cats: Array = [
		["blocks", "Bloques"],
		["tools", "Armas/Herr."],
		["survival", "Armad./Sup."],
		["furniture", "Muebles"]
	]
	for c_raw in cats:
		var c_pair: Array = c_raw
		var ck: String = str(c_pair[0])
		var tb := Button.new()
		tb.text = str(c_pair[1])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 32)
		tb.add_theme_font_size_override("font_size", 12)
		tb.pressed.connect(func() -> void:
			craft_cat = ck
			_populate_craft()
		)
		tabs.add_child(tb)
		craft_tab_btns[ck] = tb

	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 6)
	right_col.add_child(filter_row)

	craft_filter_btn = Button.new()
	craft_filter_btn.text = "Solo crafteables: ON"
	craft_filter_btn.custom_minimum_size = Vector2(165, 30)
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
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size = Vector2(420, 330)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_col.add_child(sc)
	craft_list = VBoxContainer.new()
	craft_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_list.add_theme_constant_override("separation", 6)
	sc.add_child(craft_list)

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

	# 4. Panel Cofre Unificado Estilo Hytale (27 slots de Cofre arriba + Mochila/Hotbar abajo con 1 toque)
	chest_panel = PanelContainer.new()
	chest_panel.z_index = 42
	chest_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chest_panel.offset_left = 44; chest_panel.offset_right = -44
	chest_panel.offset_top = 14; chest_panel.offset_bottom = -14
	chest_panel.visible = false
	var ch_bg := StyleBoxFlat.new()
	ch_bg.bg_color = Color(0.068, 0.104, 0.156, 0.98)
	ch_bg.border_color = Color("#E5C267")
	ch_bg.set_border_width_all(2)
	ch_bg.set_corner_radius_all(8)
	ch_bg.set_content_margin_all(10)
	chest_panel.add_theme_stylebox_override("panel", ch_bg)
	root.add_child(chest_panel)

	var chv := VBoxContainer.new()
	chv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chv.add_theme_constant_override("separation", 6)
	chest_panel.add_child(chv)

	var ch_hdr := PanelContainer.new()
	var ch_hsb := StyleBoxFlat.new()
	ch_hsb.bg_color = Color(0.118, 0.176, 0.255, 0.98)
	ch_hsb.border_color = Color(0.22, 0.30, 0.40, 0.90)
	ch_hsb.set_border_width_all(1)
	ch_hsb.set_corner_radius_all(5)
	ch_hsb.set_content_margin_all(6)
	ch_hdr.add_theme_stylebox_override("panel", ch_hsb)
	chv.add_child(ch_hdr)

	var ch_hdr_h := HBoxContainer.new()
	ch_hdr_h.add_theme_constant_override("separation", 8)
	ch_hdr.add_child(ch_hdr_h)

	var cht := Label.new()
	cht.text = "COFRE DE ALMACENAMIENTO · 27 SLOTS (TOCA PARA TRANSFERIR)"
	cht.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cht.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cht.add_theme_font_size_override("font_size", 13)
	cht.add_theme_color_override("font_color", Color("#E5C267"))
	ch_hdr_h.add_child(cht)

	var b_qst := Button.new()
	b_qst.text = "Apilar rápido"
	b_qst.custom_minimum_size = Vector2(118, 30)
	b_qst.add_theme_font_size_override("font_size", 12)
	var qsb := StyleBoxFlat.new()
	qsb.bg_color = Color(0.18, 0.32, 0.24, 0.96)
	qsb.border_color = Color("#66E88A")
	qsb.set_border_width_all(1)
	qsb.set_corner_radius_all(5)
	b_qst.add_theme_stylebox_override("normal", qsb)
	b_qst.pressed.connect(func() -> void:
		player.quick_stack_to_nearby_chests()
		_populate_chest()
	)
	ch_hdr_h.add_child(b_qst)

	var ch_close := Button.new()
	ch_close.text = "✕"
	ch_close.custom_minimum_size = Vector2(36, 30)
	ch_close.add_theme_font_size_override("font_size", 14)
	var xsb := StyleBoxFlat.new()
	xsb.bg_color = Color("#4E1C24")
	xsb.border_color = Color("#B84A58")
	xsb.set_border_width_all(1)
	xsb.set_corner_radius_all(5)
	ch_close.add_theme_stylebox_override("normal", xsb)
	ch_close.pressed.connect(func() -> void: open_modal(ModalType.NONE))
	ch_hdr_h.add_child(ch_close)

	var ch_scroll := ScrollContainer.new()
	ch_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ch_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chv.add_child(ch_scroll)

	var ch_body := VBoxContainer.new()
	ch_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_body.add_theme_constant_override("separation", 8)
	ch_scroll.add_child(ch_body)

	var ch_top_wrap := CenterContainer.new()
	ch_top_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_body.add_child(ch_top_wrap)
	chest_grid = GridContainer.new()
	chest_grid.columns = 9
	chest_grid.add_theme_constant_override("h_separation", 4)
	chest_grid.add_theme_constant_override("v_separation", 4)
	ch_top_wrap.add_child(chest_grid)

	var inv_sep_lbl := Label.new()
	inv_sep_lbl.text = "TU MOCHILA Y HOTBAR (TOCA UN ÍTEM PARA GUARDARLO EN EL COFRE)"
	inv_sep_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inv_sep_lbl.add_theme_font_size_override("font_size", 11)
	inv_sep_lbl.add_theme_color_override("font_color", Color("#98AEC8"))
	ch_body.add_child(inv_sep_lbl)

	var ch_bot_wrap := CenterContainer.new()
	ch_bot_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_body.add_child(ch_bot_wrap)
	chest_inv_grid = GridContainer.new()
	chest_inv_grid.columns = 9
	chest_inv_grid.add_theme_constant_override("h_separation", 4)
	chest_inv_grid.add_theme_constant_override("v_separation", 4)
	ch_bot_wrap.add_child(chest_inv_grid)

	# 5. Panel Comercio / Trueque con Aldeano
	trade_panel = PanelContainer.new()
	trade_panel.z_index = 20
	trade_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	trade_panel.offset_left = -275; trade_panel.offset_right = 275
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
	trsc.custom_minimum_size = Vector2(510, 235)
	trv.add_child(trsc)
	trade_list = VBoxContainer.new()
	trade_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trade_list.add_theme_constant_override("separation", 5)
	trsc.add_child(trade_list)

	var tr_close := Button.new(); tr_close.text = "Cerrar"
	tr_close.pressed.connect(func() -> void: open_modal(ModalType.NONE))
	trv.add_child(tr_close)

	# 6. Selector Creativo v2.8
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
		var crt := Label.new(); crt.text = "INVENTARIO CREATIVO v2.8.4"; crt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
			147, 148, 149, 150, 151, 152, 153, 154, 155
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
	if hytale_inv_ui != null:
		hytale_inv_ui.visible = false
		hytale_inv_ui.set_viewport_active(false)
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
		ModalType.INVENTORY, ModalType.CRAFTING:
			if hytale_inv_ui != null:
				hytale_inv_ui.visible = true
				hytale_inv_ui.set_viewport_active(true)
				hytale_inv_ui.refresh_all()
			elif craft_panel != null:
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

func _populate_left_panel() -> void:
	if inv_left_list == null or player == null:
		return
	for c in inv_left_list.get_children():
		c.queue_free()

	for lk in inv_left_tab_btns.keys():
		var ltb: Button = inv_left_tab_btns[lk]
		ltb.modulate = Color("#F4B942") if str(lk) == inv_left_tab else Color.WHITE

	if inv_left_tab == "bag":
		var qol_row := HBoxContainer.new()
		qol_row.add_theme_constant_override("separation", 6)
		inv_left_list.add_child(qol_row)

		var b_sort := Button.new()
		b_sort.text = "⇅ Ordenar"
		b_sort.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_sort.modulate = Color("#72D8FF")
		b_sort.pressed.connect(func() -> void:
			player.sort_inventory()
			_populate_left_panel()
		)
		qol_row.add_child(b_sort)

		var b_qstack := Button.new()
		b_qstack.text = "📦 Guardar rápido"
		b_qstack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_qstack.modulate = Color("#7CE070")
		b_qstack.pressed.connect(func() -> void:
			player.quick_stack_to_nearby_chests()
			_populate_left_panel()
			_populate_craft()
		)
		qol_row.add_child(b_qstack)

		var hint_l := Label.new()
		hint_l.text = "Toca un ítem: mueve a Hotbar (armadura/acc. se equipan en 1 toque)"
		hint_l.add_theme_font_size_override("font_size", 10)
		hint_l.add_theme_color_override("font_color", Color("#C8D4E4"))
		inv_left_list.add_child(hint_l)

		var grid := GridContainer.new()
		grid.columns = 6
		grid.add_theme_constant_override("h_separation", 5)
		grid.add_theme_constant_override("v_separation", 5)
		inv_left_list.add_child(grid)

		for i in range(player.inventory.size()):
			var it: Dictionary = player.inventory[i]
			var iid: int = int(it.get("id", 0))
			var icnt: int = int(it.get("count", 0))
			var sb := StyleBoxFlat.new()
			var is_hb: bool = (i < 7)
			sb.bg_color = Color(0.11, 0.15, 0.24, 0.90) if is_hb else Color(0.08, 0.11, 0.18, 0.85)
			sb.border_color = Color("#F4B942") if i == player.selected_slot else (Color("#4D7FA8") if is_hb else Color(0.85, 0.88, 0.95, 0.22))
			sb.set_border_width_all(2 if i == player.selected_slot else 1)
			sb.set_corner_radius_all(8)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(58, 54)
			btn.add_theme_stylebox_override("normal", sb)
			btn.add_theme_stylebox_override("hover", sb)
			btn.add_theme_stylebox_override("pressed", sb)
			if iid > 0 and icnt > 0:
				btn.tooltip_text = TexFactory.get_item_name(iid)
				var ic := TextureRect.new()
				ic.texture = TexFactory.get_item_icon(iid)
				ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				ic.offset_left = 8; ic.offset_right = -8; ic.offset_top = 5; ic.offset_bottom = -11
				ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				btn.add_child(ic)

				var cl := Label.new()
				cl.text = str(icnt)
				cl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
				cl.offset_left = -26; cl.offset_right = -4; cl.offset_top = -16; cl.offset_bottom = -2
				cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				cl.add_theme_font_size_override("font_size", 11)
				cl.add_theme_color_override("font_color", Color.WHITE)
				cl.add_theme_color_override("font_shadow_color", Color.BLACK)
				cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				btn.add_child(cl)
			var slot_i: int = i
			btn.pressed.connect(func() -> void:
				if slot_i < 7:
					player.select_slot(slot_i)
				else:
					var item_id_c: int = int(player.inventory[slot_i].get("id", 0))
					if player.is_armor_item(item_id_c):
						player.equip_armor_from_slot(slot_i)
					elif player.is_accessory_item(item_id_c):
						player.equip_accessory_from_slot(slot_i)
					else:
						player.swap_slots(player.selected_slot, slot_i)
				_populate_left_panel()
			)
			grid.add_child(btn)
		return

	if inv_left_tab == "equip":
		var def_pct: int = player.get_armor_defense_pct()
		var spd_bonus: int = 25 if player.has_accessory(149) else 0
		var mine_bonus: int = int(roundf((player.get_rpg_mine_mult() - 1.0) * 100.0))
		var stats_box := PanelContainer.new()
		var sbs := StyleBoxFlat.new()
		sbs.bg_color = Color(0.09, 0.14, 0.22, 0.92)
		sbs.border_color = Color("#2EC4B6")
		sbs.set_border_width_all(1)
		sbs.set_corner_radius_all(8)
		sbs.set_content_margin_all(7)
		stats_box.add_theme_stylebox_override("panel", sbs)
		inv_left_list.add_child(stats_box)

		var st_lbl := Label.new()
		st_lbl.text = "Defensa: %d%%   ·   Vel.: +%d%%   ·   Minado: +%d%%   ·   Nv.%d" % [def_pct, spd_bonus, mine_bonus, player.rpg_level]
		st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st_lbl.add_theme_font_size_override("font_size", 11)
		st_lbl.add_theme_color_override("font_color", Color("#78FFF6"))
		stats_box.add_child(st_lbl)

		var arm_hdr := Label.new()
		arm_hdr.text = "ARMADURA EQUIPADA (Toca para retirar):"
		arm_hdr.add_theme_font_size_override("font_size", 11)
		arm_hdr.add_theme_color_override("font_color", Color("#F4B942"))
		inv_left_list.add_child(arm_hdr)

		var armor_defs: Array = [
			["head", "Casco"],
			["chest", "Pecho"],
			["legs", "Piernas"],
			["feet", "Botas"]
		]
		var arm_grid := GridContainer.new()
		arm_grid.columns = 2
		arm_grid.add_theme_constant_override("h_separation", 6)
		arm_grid.add_theme_constant_override("v_separation", 6)
		inv_left_list.add_child(arm_grid)

		for ad_raw in armor_defs:
			var ad: Array = ad_raw
			var skey: String = str(ad[0])
			var sname: String = str(ad[1])
			var aid: int = int(player.equipped_armor.get(skey, 0))
			var ab := Button.new()
			ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ab.custom_minimum_size = Vector2(180, 42)
			if aid > 0:
				ab.text = TexFactory.get_item_name(aid)
				ab.icon = TexFactory.get_item_icon(aid)
				ab.modulate = Color("#F4B942")
				ab.pressed.connect(func() -> void:
					player.unequip_armor_slot(skey)
					_populate_left_panel()
				)
			else:
				ab.text = "%s (Vacío)" % sname
				ab.disabled = true
			arm_grid.add_child(ab)

		var acc_hdr := Label.new()
		acc_hdr.text = "ACCESORIOS EQUIPADOS (3 Ranuras):"
		acc_hdr.add_theme_font_size_override("font_size", 11)
		acc_hdr.add_theme_color_override("font_color", Color("#78FFF6"))
		inv_left_list.add_child(acc_hdr)

		var acc_row := HBoxContainer.new()
		acc_row.add_theme_constant_override("separation", 5)
		inv_left_list.add_child(acc_row)
		for ai in range(player.accessories.size()):
			var acc_id: int = player.accessories[ai]
			var acc_idx: int = ai
			var acb := Button.new()
			acb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			acb.custom_minimum_size = Vector2(0, 38)
			acb.add_theme_font_size_override("font_size", 11)
			if acc_id > 0:
				acb.text = TexFactory.get_item_name(acc_id).substr(0, 12)
				acb.icon = TexFactory.get_item_icon(acc_id)
				acb.modulate = Color("#78FFF6")
				acb.pressed.connect(func() -> void:
					player.unequip_accessory(acc_idx)
					_populate_left_panel()
				)
			else:
				acb.text = "Acc. %d" % (ai + 1)
				acb.disabled = true
			acc_row.add_child(acb)

		var eq_hdr := Label.new()
		eq_hdr.text = "EQUIPABLES EN TU INVENTARIO:"
		eq_hdr.add_theme_font_size_override("font_size", 11)
		eq_hdr.add_theme_color_override("font_color", Color("#D8E2F0"))
		inv_left_list.add_child(eq_hdr)

		var found_eq: bool = false
		for i in range(player.inventory.size()):
			var it: Dictionary = player.inventory[i]
			var iid: int = int(it.get("id", 0))
			var icnt: int = int(it.get("count", 0))
			if icnt <= 0:
				continue
			if player.is_armor_item(iid) or player.is_accessory_item(iid):
				found_eq = true
				var slot_i: int = i
				var eb := Button.new()
				eb.text = "Equipar: %s" % TexFactory.get_item_name(iid)
				eb.icon = TexFactory.get_item_icon(iid)
				eb.custom_minimum_size = Vector2(0, 34)
				eb.modulate = Color("#7CE070")
				eb.pressed.connect(func() -> void:
					if player.is_armor_item(iid):
						player.equip_armor_from_slot(slot_i)
					else:
						player.equip_accessory_from_slot(slot_i)
					_populate_left_panel()
				)
				inv_left_list.add_child(eb)
		if not found_eq:
			var no_eq := Label.new()
			no_eq.text = "Craftea armadura o accesorios en el panel derecho."
			no_eq.add_theme_font_size_override("font_size", 11)
			no_eq.add_theme_color_override("font_color", Color("#9EB0C8"))
			inv_left_list.add_child(no_eq)
		return

	# Pestaña PROGRESIÓN / BESTIARIO ("La Fractura del Prisma")
	var prog_box := PanelContainer.new()
	var pbs := StyleBoxFlat.new()
	pbs.bg_color = Color(0.10, 0.08, 0.20, 0.92)
	pbs.border_color = Color("#B068FF")
	pbs.set_border_width_all(1)
	pbs.set_corner_radius_all(8)
	pbs.set_content_margin_all(7)
	prog_box.add_theme_stylebox_override("panel", pbs)
	inv_left_list.add_child(prog_box)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 3)
	prog_box.add_child(pv)

	var p_t := Label.new()
	p_t.text = "RUTA RPG · DÍA %d %s" % [GameState.day_count, "(★ NOCHE DE RESONANCIA)" if GameState.is_resonance_night() else ""]
	p_t.add_theme_font_size_override("font_size", 11)
	p_t.add_theme_color_override("font_color", Color("#D89CFF"))
	pv.add_child(p_t)

	var p_r := Label.new()
	p_r.text = "1. Bronce  →  2. Tvelkron  →  3. Acero / Prisma  →  4. Guardián Profundo"
	p_r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p_r.add_theme_font_size_override("font_size", 11)
	p_r.add_theme_color_override("font_color", Color("#FFF2D4"))
	pv.add_child(p_r)

	for b_raw in GameState.BESTIARY_DB:
		var be: Dictionary = b_raw
		var bid: String = str(be["id"])
		var kills: int = int(GameState.bestiary_kills.get(bid, 0))
		var unlocked: bool = kills > 0 or GameState.creative_mode

		var card := PanelContainer.new()
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.08, 0.12, 0.20, 0.90) if unlocked else Color(0.06, 0.08, 0.13, 0.72)
		csb.border_color = Color("#46FFF4") if unlocked else Color(0.45, 0.50, 0.60, 0.35)
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(8)
		csb.set_content_margin_all(6)
		card.add_theme_stylebox_override("panel", csb)
		inv_left_list.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		card.add_child(cv)

		var h_lbl := Label.new()
		h_lbl.text = "%s · %s (Derrotados: %d)" % [str(be["name"]), str(be["role"]), kills] if unlocked else "??? · %s (Sin descubrir)" % str(be["role"])
		h_lbl.add_theme_font_size_override("font_size", 11)
		h_lbl.add_theme_color_override("font_color", Color("#F4B942") if unlocked else Color("#8A98B0"))
		cv.add_child(h_lbl)

		var l_lbl := Label.new()
		l_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l_lbl.add_theme_font_size_override("font_size", 10)
		if unlocked:
			l_lbl.text = "%s\nBotín: %s" % [str(be["lore"]), str(be["drops"])]
			l_lbl.add_theme_color_override("font_color", Color("#D8E4F2"))
		else:
			l_lbl.text = "Derrota a esta criatura para registrar su lore y botín."
			l_lbl.add_theme_color_override("font_color", Color("#728098"))
		cv.add_child(l_lbl)

func _populate_craft() -> void:
	if craft_list == null or player == null:
		return
	for c in craft_list.get_children():
		c.queue_free()

	# Resaltar pestaña de crafteo activa
	for k in craft_tab_btns.keys():
		var tb: Button = craft_tab_btns[k]
		tb.modulate = Color("#F4B942") if str(k) == craft_cat else Color.WHITE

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
		row.add_theme_constant_override("separation", 6)
		craft_list.add_child(row)

		var ic := TextureRect.new()
		ic.texture = TexFactory.get_item_icon(int(rec["out"]))
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(32, 32)
		row.add_child(ic)

		var info_col := VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.add_theme_constant_override("separation", 1)
		row.add_child(info_col)

		var name_l := Label.new()
		name_l.text = str(rec["label"])
		name_l.add_theme_font_size_override("font_size", 12)
		name_l.add_theme_color_override("font_color", Color("#FFF6E5") if can else Color("#A5B0C2"))
		info_col.add_child(name_l)

		var req_row := HBoxContainer.new()
		req_row.add_theme_constant_override("separation", 6)
		info_col.add_child(req_row)

		for pair_raw in cost_list:
			var pair: Array = pair_raw
			var req_id: int = int(pair[0])
			var req_qty: int = int(pair[1])
			var have: int = player.count_item(req_id)
			var sym: String = ElementsDB.get_symbol_for_item(req_id)
			var tag: String = sym if sym != "" else TexFactory.get_item_name(req_id).substr(0, 9)
			var rl := Label.new()
			rl.text = "%s:%d/%d" % [tag, have, req_qty]
			rl.add_theme_font_size_override("font_size", 10)
			rl.add_theme_color_override("font_color", Color("#6CE67A") if have >= req_qty else Color("#F26C6C"))
			req_row.add_child(rl)

		var b := Button.new()
		b.custom_minimum_size = Vector2(82, 32)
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
			_populate_left_panel()
			_populate_craft()
		)
		row.add_child(b)
	if shown_cnt == 0:
		var no_rec := Label.new()
		no_rec.text = "Sin recetas crafteables aquí · Desactiva 'Solo crafteables'."
		no_rec.add_theme_font_size_override("font_size", 11)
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
		b.custom_minimum_size = Vector2(250, 44)
		b.add_theme_font_size_override("font_size", 14)
		b.text = "🔥 Fundir: " + str(rec["label"])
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

func _deposit_slot_into_chest(inv_idx: int) -> void:
	if player == null or player.world == null or inv_idx < 0 or inv_idx >= player.inventory.size():
		return
	var it: Dictionary = player.inventory[inv_idx]
	var iid: int = int(it.get("id", 0))
	var icnt: int = int(it.get("count", 0))
	if iid <= 0 or icnt <= 0:
		return
	var arr: Array = player.world.get_chest_items(_active_chest_cell)
	var stacked: bool = false
	for entry_raw in arr:
		if entry_raw is Dictionary:
			var entry: Dictionary = entry_raw
			if int(entry.get("id", 0)) == iid:
				entry["count"] = int(entry.get("count", 0)) + icnt
				stacked = true
				break
	if not stacked:
		if arr.size() >= 27:
			_show_notice("Cofre lleno (27/27 slots)")
			return
		arr.append({ "id": iid, "count": icnt })
	if not GameState.creative_mode:
		player.inventory[inv_idx] = { "id": 0, "count": 0 }
		player.emit_signal("inventory_changed")
	GameState.play_sfx("pop")
	_populate_chest()

func _make_hytale_chest_slot(iid: int, icnt: int, highlight_gold: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(54, 48)
	b.clip_contents = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.118, 0.168, 0.235, 0.96) if iid > 0 else Color(0.058, 0.090, 0.137, 0.94)
	sb.border_color = Color("#E5C267") if highlight_gold else (Color(0.24, 0.34, 0.46, 0.92) if iid > 0 else Color(0.14, 0.20, 0.28, 0.72))
	sb.set_border_width_all(2 if highlight_gold else 1)
	sb.set_corner_radius_all(4)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	if iid > 0 and icnt > 0:
		var ic := TextureRect.new()
		ic.texture = TexFactory.get_item_icon(iid)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ic.offset_left = 7; ic.offset_right = -7; ic.offset_top = 5; ic.offset_bottom = -8
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
		if icnt > 1 or GameState.creative_mode:
			var cl := Label.new()
			cl.text = str(icnt)
			cl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			cl.offset_left = -30; cl.offset_right = -3; cl.offset_top = -17; cl.offset_bottom = -1
			cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			cl.add_theme_font_size_override("font_size", 11)
			cl.add_theme_color_override("font_color", Color.WHITE)
			cl.add_theme_color_override("font_outline_color", Color.BLACK)
			cl.add_theme_constant_override("outline_size", 3)
			cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(cl)
	return b

func _populate_chest() -> void:
	if chest_grid == null or player == null or player.world == null:
		return
	for c in chest_grid.get_children():
		c.queue_free()
	var arr: Array = player.world.get_chest_items(_active_chest_cell)
	for slot_i in range(27):
		var iid: int = 0
		var icnt: int = 0
		if slot_i < arr.size() and arr[slot_i] is Dictionary:
			var entry: Dictionary = arr[slot_i]
			iid = int(entry.get("id", 0))
			icnt = int(entry.get("count", 0))
		var b: Button = _make_hytale_chest_slot(iid, icnt, false)
		if iid > 0 and icnt > 0:
			var cap_i: int = slot_i
			var cap_id: int = iid
			var cap_cnt: int = icnt
			b.pressed.connect(func() -> void:
				if cap_i < arr.size():
					player.add_item(cap_id, cap_cnt)
					arr.remove_at(cap_i)
					GameState.play_sfx("pop")
					_populate_chest()
			)
		chest_grid.add_child(b)
	if chest_inv_grid == null:
		return
	for c2 in chest_inv_grid.get_children():
		c2.queue_free()
	# Mostrar mochila (9..35) arriba y hotbar (0..8) abajo para transferencia en 1 toque
	var inv_order: Array[int] = []
	for bi in range(PlayerController.HOTBAR_SIZE, player.inventory.size()):
		inv_order.append(bi)
	for hi in range(PlayerController.HOTBAR_SIZE):
		inv_order.append(hi)
	for idx: int in inv_order:
		var it: Dictionary = player.inventory[idx]
		var p_id: int = int(it.get("id", 0))
		var p_cnt: int = int(it.get("count", 0))
		var is_hb_sel: bool = (idx == player.selected_slot)
		var pb: Button = _make_hytale_chest_slot(p_id, p_cnt, is_hb_sel)
		if p_id > 0 and p_cnt > 0:
			var cap_slot: int = idx
			pb.pressed.connect(func() -> void:
				_deposit_slot_into_chest(cap_slot)
			)
		chest_inv_grid.add_child(pb)

func _open_trade() -> void:
	if trade_list == null or player == null:
		return
	for c in trade_list.get_children():
		c.queue_free()
	for t_raw in TRADES:
		var tr: Dictionary = t_raw
		var gid: int = int(tr["give_id"])
		var gq: int = int(tr["give_qty"])
		var rid: int = int(tr["get_id"])
		var rq: int = int(tr["get_qty"])
		var have: int = player.count_item(gid)
		var can: bool = have >= gq

		var card := PanelContainer.new()
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.09, 0.14, 0.22, 0.92) if can else Color(0.07, 0.09, 0.14, 0.72)
		csb.border_color = Color("#2EC4B6") if can else Color(0.45, 0.50, 0.58, 0.35)
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(10)
		csb.set_content_margin_all(6)
		card.add_theme_stylebox_override("panel", csb)
		trade_list.add_child(card)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var ic_g := TextureRect.new()
		ic_g.texture = TexFactory.get_item_icon(gid)
		ic_g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic_g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic_g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic_g.custom_minimum_size = Vector2(30, 30)
		row.add_child(ic_g)

		var lbl_g := Label.new()
		lbl_g.text = "x%d %s (%d)" % [gq, TexFactory.get_item_name(gid).substr(0, 10), have]
		lbl_g.add_theme_font_size_override("font_size", 11)
		lbl_g.add_theme_color_override("font_color", Color("#7CE070") if can else Color("#F26C6C"))
		row.add_child(lbl_g)

		var arr := Label.new()
		arr.text = "➜"
		arr.add_theme_font_size_override("font_size", 16)
		arr.add_theme_color_override("font_color", Color("#F4B942"))
		row.add_child(arr)

		var ic_r := TextureRect.new()
		ic_r.texture = TexFactory.get_item_icon(rid)
		ic_r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic_r.custom_minimum_size = Vector2(30, 30)
		row.add_child(ic_r)

		var lbl_r := Label.new()
		lbl_r.text = "x%d %s" % [rq, TexFactory.get_item_name(rid).substr(0, 11)]
		lbl_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_r.add_theme_font_size_override("font_size", 11)
		lbl_r.add_theme_color_override("font_color", Color("#FFF6E5"))
		row.add_child(lbl_r)

		var b := Button.new()
		b.custom_minimum_size = Vector2(96, 32)
		b.text = "Intercambiar"
		b.disabled = not can
		b.modulate = Color("#7CE070") if can else Color(0.7, 0.7, 0.75)
		b.pressed.connect(func() -> void:
			player.consume_item(gid, gq)
			player.add_item(rid, rq)
			GameState.play_sfx("craft")
			_show_notice("Trueque: " + str(tr["label"]))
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

func _on_mission(_txt: String) -> void:
	if mission_lbl == null or player == null:
		return
	if player.mission_step >= 3 or GameState.creative_mode:
		mission_lbl.visible = false
		if mission_pill != null: mission_pill.visible = false
		return
	mission_lbl.visible = true
	if mission_pill != null: mission_pill.visible = true
	match player.mission_step:
		0: mission_lbl.text = "Obj: Tala madera"
		1: mission_lbl.text = "Obj: Crea Horno o Fogata"
		2: mission_lbl.text = "Obj: Funde Hierro o cocina"
		_:
			mission_lbl.visible = false
			if mission_pill != null: mission_pill.visible = false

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

func _on_player_damaged(_amt: float) -> void:
	_dmg_flash_a = 0.42
	if damage_flash != null:
		damage_flash.visible = true
		damage_flash.color = Color(0.88, 0.12, 0.12, _dmg_flash_a)
	# Si el jugador está en Inventario/Crafteo/Horno/Cofre/Trueque, cerrar modal al instante para defenderse
	if active_modal == ModalType.INVENTORY or active_modal == ModalType.CRAFTING or active_modal == ModalType.FURNACE or active_modal == ModalType.CHEST or active_modal == ModalType.TRADE:
		open_modal(ModalType.NONE)
		_show_notice("¡Bajo ataque! Modal cerrado para defenderte")

func show_zone_banner(title_txt: String, sub_txt: String, accent_col: Color = Color("#F4B942")) -> void:
	if zone_banner_panel == null or zone_title_lbl == null or zone_sub_lbl == null:
		return
	zone_title_lbl.text = title_txt
	zone_title_lbl.add_theme_color_override("font_color", accent_col)
	zone_sub_lbl.text = sub_txt
	var sb_cur: StyleBox = zone_banner_panel.get_theme_stylebox("panel")
	if sb_cur is StyleBoxFlat:
		var sbf := sb_cur as StyleBoxFlat
		sbf.border_color = accent_col
	_zone_banner_t = 4.0
	zone_banner_panel.modulate.a = 0.0
	zone_banner_panel.visible = true

func _on_structure_banner(_center: Vector3, struct_type: String) -> void:
	if struct_type == "watchtower":
		show_zone_banner("TORRE DE VIGÍA EN RUINAS", "Escala la torre y reclama el cofre de la cima", Color("#F4B942"))
	elif struct_type == "prism_crypt":
		show_zone_banner("CRIPTA DEL PRISMA", "Resonantes custodian el cofre raro subterráneo", Color("#6CF4FF"))
	elif struct_type == "tvelkron_sanctuary":
		show_zone_banner("SANTUARIO DE TVELKRON", "Arena circular del Guardián Antiguo", Color("#FF7A38"))
