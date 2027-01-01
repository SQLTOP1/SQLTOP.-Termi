extends Node3D

var _world: VoxelWorld = null
var _sky: SkyController = null
var _cam_pivot: Node3D = null
var _cam: Camera3D = null
var _hero_pivot: Node3D = null
var _hero_base_y: float = 0.0

var _play_panel: PanelContainer = null
var _worlds_list_vb: VBoxContainer = null
var _new_world_creative: bool = false
var _opts_panel: PanelContainer = null
var _guide_panel: PanelContainer = null
var _fallback_bg: ColorRect = null
var _left_col: Control = null
var _left_scrim: TextureRect = null
var _title_lbl: Label = null
var _splash_lbl: Label = null
var _menu_bars: Dictionary = {} # String -> ColorRect
var _menu_btns: Dictionary = {} # String -> Button
var _active_menu_key: String = "mundos"

var _bg_faded: bool = false
var _diorama_spawned: bool = false
var _anim_t: float = 0.0

const COL_GOLD := Color("#D4AF37")
const COL_TEXT_IDLE := Color("#DCE6F2")
const COL_SLATE_BG := Color(0.068, 0.104, 0.156, 0.94)
const COL_SLATE_BORDER := Color(0.22, 0.30, 0.42, 0.90)

func _ready() -> void:
	# 1. Construir la UI estilo Hytale inmediatamente (0 congelamiento)
	_build_menu_ui()
	# 2. Cargar el diorama 3D vivo en segundo plano
	call_deferred("_setup_3d_background")

func _setup_3d_background() -> void:
	_sky = SkyController.new()
	add_child(_sky)

	_cam_pivot = Node3D.new()
	_cam_pivot.position = Vector3(8.5, 31.0, 8.5)
	add_child(_cam_pivot)

	_cam = Camera3D.new()
	# Desplazado ligeramente a la izquierda para que el aventurero + Tomate queden centrados a la derecha
	_cam.position = Vector3(-1.35, 2.05, 5.45)
	_cam.fov = 48.0
	_cam.far = 115.0
	_cam_pivot.add_child(_cam)
	_cam.look_at(Vector3(-0.65, 1.15, 0.0), Vector3.UP)
	_cam.current = true
	_sky.follow_target = _cam_pivot

	_world = VoxelWorld.new()
	_world.enable_collision = false
	_world.view_radius_override = 1
	_world.max_chunks_per_frame = 1
	add_child(_world)
	_world.focus_target = _cam_pivot

func _mk_hero_box(sz: Vector3, col: Color, rough: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mi.material_override = mat
	return mi

func _spawn_stylized_adventurer(pos: Vector3) -> void:
	_hero_pivot = Node3D.new()
	_hero_pivot.position = pos
	_hero_base_y = pos.y
	# Mirando ligeramente hacia la cámara en la zona centro-derecha
	_hero_pivot.rotation_degrees = Vector3(0.0, -14.0, 0.0)
	add_child(_hero_pivot)

	# Piernas + rodilleras + botas altas de aventurero Hytale
	var leg_l: MeshInstance3D = _mk_hero_box(Vector3(0.20, 0.56, 0.22), Color("#3A3846"), 0.82)
	leg_l.position = Vector3(-0.125, 0.42, 0.0)
	_hero_pivot.add_child(leg_l)
	var leg_r: MeshInstance3D = _mk_hero_box(Vector3(0.20, 0.56, 0.22), Color("#3A3846"), 0.82)
	leg_r.position = Vector3(0.125, 0.42, 0.0)
	_hero_pivot.add_child(leg_r)

	var knee_l: MeshInstance3D = _mk_hero_box(Vector3(0.23, 0.12, 0.25), Color("#8B5C2E"), 0.65)
	knee_l.position = Vector3(-0.125, 0.46, 0.01)
	_hero_pivot.add_child(knee_l)
	var knee_r: MeshInstance3D = _mk_hero_box(Vector3(0.23, 0.12, 0.25), Color("#8B5C2E"), 0.65)
	knee_r.position = Vector3(0.125, 0.46, 0.01)
	_hero_pivot.add_child(knee_r)

	var boot_l: MeshInstance3D = _mk_hero_box(Vector3(0.23, 0.30, 0.27), Color("#7D5026"), 0.68)
	boot_l.position = Vector3(-0.125, 0.18, 0.02)
	_hero_pivot.add_child(boot_l)
	var boot_r: MeshInstance3D = _mk_hero_box(Vector3(0.23, 0.30, 0.27), Color("#7D5026"), 0.68)
	boot_r.position = Vector3(0.125, 0.18, 0.02)
	_hero_pivot.add_child(boot_r)

	var cuff_l: MeshInstance3D = _mk_hero_box(Vector3(0.25, 0.07, 0.29), Color("#C99642"), 0.48)
	cuff_l.position = Vector3(-0.125, 0.33, 0.02)
	_hero_pivot.add_child(cuff_l)
	var cuff_r: MeshInstance3D = _mk_hero_box(Vector3(0.25, 0.07, 0.29), Color("#C99642"), 0.48)
	cuff_r.position = Vector3(0.125, 0.33, 0.02)
	_hero_pivot.add_child(cuff_r)

	var sole_l: MeshInstance3D = _mk_hero_box(Vector3(0.24, 0.06, 0.29), Color("#2B1F16"), 0.85)
	sole_l.position = Vector3(-0.125, 0.03, 0.02)
	_hero_pivot.add_child(sole_l)
	var sole_r: MeshInstance3D = _mk_hero_box(Vector3(0.24, 0.06, 0.29), Color("#2B1F16"), 0.85)
	sole_r.position = Vector3(0.125, 0.03, 0.02)
	_hero_pivot.add_child(sole_r)

	# Torso: túnica burdeos + camisa crema + cinturón dorado
	var torso: MeshInstance3D = _mk_hero_box(Vector3(0.46, 0.62, 0.26), Color("#6E2A32"), 0.78)
	torso.position = Vector3(0.0, 1.00, 0.0)
	_hero_pivot.add_child(torso)

	var shirt_v: MeshInstance3D = _mk_hero_box(Vector3(0.16, 0.36, 0.275), Color("#DFCBB4"), 0.82)
	shirt_v.position = Vector3(0.0, 1.11, 0.005)
	_hero_pivot.add_child(shirt_v)

	var belt: MeshInstance3D = _mk_hero_box(Vector3(0.49, 0.09, 0.29), Color("#4A2D18"), 0.65)
	belt.position = Vector3(0.0, 0.74, 0.0)
	_hero_pivot.add_child(belt)

	var buckle: MeshInstance3D = _mk_hero_box(Vector3(0.11, 0.09, 0.31), Color("#D4AF37"), 0.30)
	buckle.position = Vector3(0.0, 0.74, 0.01)
	_hero_pivot.add_child(buckle)

	# Brazos + brazales de cuero + manos
	var arm_l: MeshInstance3D = _mk_hero_box(Vector3(0.18, 0.56, 0.20), Color("#6E2A32"), 0.80)
	arm_l.position = Vector3(-0.34, 0.99, 0.0)
	arm_l.rotation_degrees = Vector3(0.0, 0.0, -7.0)
	_hero_pivot.add_child(arm_l)
	var arm_r: MeshInstance3D = _mk_hero_box(Vector3(0.18, 0.56, 0.20), Color("#6E2A32"), 0.80)
	arm_r.position = Vector3(0.34, 0.99, 0.0)
	arm_r.rotation_degrees = Vector3(0.0, 0.0, 7.0)
	_hero_pivot.add_child(arm_r)

	var bracer_l: MeshInstance3D = _mk_hero_box(Vector3(0.21, 0.22, 0.23), Color("#8A5B2E"), 0.55)
	bracer_l.position = Vector3(-0.36, 0.84, 0.0)
	bracer_l.rotation_degrees = Vector3(0.0, 0.0, -7.0)
	_hero_pivot.add_child(bracer_l)
	var bracer_r: MeshInstance3D = _mk_hero_box(Vector3(0.21, 0.22, 0.23), Color("#8A5B2E"), 0.55)
	bracer_r.position = Vector3(0.36, 0.84, 0.0)
	bracer_r.rotation_degrees = Vector3(0.0, 0.0, 7.0)
	_hero_pivot.add_child(bracer_r)

	var hand_l: MeshInstance3D = _mk_hero_box(Vector3(0.16, 0.14, 0.18), Color("#EAC09A"), 0.82)
	hand_l.position = Vector3(-0.38, 0.70, 0.0)
	_hero_pivot.add_child(hand_l)
	var hand_r: MeshInstance3D = _mk_hero_box(Vector3(0.16, 0.14, 0.18), Color("#EAC09A"), 0.82)
	hand_r.position = Vector3(0.38, 0.70, 0.0)
	_hero_pivot.add_child(hand_r)

	# Cabeza expresiva estilo Hytale + cabello con flequillo
	var head_m: MeshInstance3D = _mk_hero_box(Vector3(0.54, 0.50, 0.50), Color("#F0C5A0"), 0.82)
	head_m.position = Vector3(0.0, 1.58, 0.0)
	_hero_pivot.add_child(head_m)

	var scl_l: MeshInstance3D = _mk_hero_box(Vector3(0.12, 0.10, 0.03), Color("#F8FAFC"), 0.30)
	scl_l.position = Vector3(-0.12, 1.56, 0.25)
	_hero_pivot.add_child(scl_l)
	var scl_r: MeshInstance3D = _mk_hero_box(Vector3(0.12, 0.10, 0.03), Color("#F8FAFC"), 0.30)
	scl_r.position = Vector3(0.12, 1.56, 0.25)
	_hero_pivot.add_child(scl_r)

	var pup_l: MeshInstance3D = _mk_hero_box(Vector3(0.07, 0.08, 0.035), Color("#2B1C14"), 0.25)
	pup_l.position = Vector3(-0.11, 1.56, 0.258)
	_hero_pivot.add_child(pup_l)
	var pup_r: MeshInstance3D = _mk_hero_box(Vector3(0.07, 0.08, 0.035), Color("#2B1C14"), 0.25)
	pup_r.position = Vector3(0.11, 1.56, 0.258)
	_hero_pivot.add_child(pup_r)

	var brow_l: MeshInstance3D = _mk_hero_box(Vector3(0.13, 0.03, 0.035), Color("#4E2F1A"), 0.70)
	brow_l.position = Vector3(-0.12, 1.63, 0.255)
	_hero_pivot.add_child(brow_l)
	var brow_r: MeshInstance3D = _mk_hero_box(Vector3(0.13, 0.03, 0.035), Color("#4E2F1A"), 0.70)
	brow_r.position = Vector3(0.12, 1.63, 0.255)
	_hero_pivot.add_child(brow_r)

	var mouth: MeshInstance3D = _mk_hero_box(Vector3(0.08, 0.025, 0.03), Color("#C28A6C"), 0.80)
	mouth.position = Vector3(0.0, 1.44, 0.25)
	_hero_pivot.add_child(mouth)

	var hair_top: MeshInstance3D = _mk_hero_box(Vector3(0.58, 0.20, 0.54), Color("#6C4222"), 0.80)
	hair_top.position = Vector3(0.0, 1.78, -0.01)
	_hero_pivot.add_child(hair_top)
	var hair_back: MeshInstance3D = _mk_hero_box(Vector3(0.58, 0.44, 0.16), Color("#5E381B"), 0.82)
	hair_back.position = Vector3(0.0, 1.57, -0.22)
	_hero_pivot.add_child(hair_back)
	var hair_side_l: MeshInstance3D = _mk_hero_box(Vector3(0.10, 0.34, 0.32), Color("#6C4222"), 0.80)
	hair_side_l.position = Vector3(-0.27, 1.56, 0.04)
	_hero_pivot.add_child(hair_side_l)
	var hair_side_r: MeshInstance3D = _mk_hero_box(Vector3(0.10, 0.34, 0.32), Color("#6C4222"), 0.80)
	hair_side_r.position = Vector3(0.27, 1.56, 0.04)
	_hero_pivot.add_child(hair_side_r)

func _spawn_menu_diorama() -> void:
	if _world == null:
		return
	var gy: int = int(_world.get_ground_y(8.5, 8.5))
	if gy <= VoxelWorld.WATER_LEVEL + 1:
		gy = VoxelWorld.WATER_LEVEL + 2
	if _cam_pivot != null:
		_cam_pivot.position = Vector3(8.5, float(gy), 8.5)
		if _cam != null:
			_cam.position = Vector3(-1.35, 2.05, 5.45)
			_cam.look_at(_cam_pivot.global_position + Vector3(-0.55, 1.05, 0.0), Vector3.UP)

	# Aventurero 3D estilizado de cuerpo completo mirando al frente en el centro-derecha
	var hero_y: float = _world.get_ground_y(8.7, 8.5)
	_spawn_stylized_adventurer(Vector3(8.7, hero_y, 8.5))

	# Tomate sentado junto al aventurero sobre la hierba
	var tomate := VoxelMob.new()
	tomate.mob_type = "orange_cat"
	tomate.world_ref = _world
	tomate.decorative_mode = true
	tomate.herd_anchor = Vector3(9.85, hero_y, 9.05)
	add_child(tomate)
	var ty: float = _world.get_ground_y(9.85, 9.05)
	tomate.global_position = Vector3(9.85, ty, 9.05)
	tomate.rotation_degrees = Vector3(0.0, -24.0, 0.0)
	tomate.set_sitting(true)

	# Fogata acogedora, farol y mesa de crafteo en el claro del fondo
	_world.place_campfire_fx(Vector3i(11, gy, 7))
	_world.set_voxel(Vector3i(12, gy, 6), VoxelWorld.pack_v(VoxelWorld.B.LOG, 0, VoxelWorld.Shape.FULL), false)
	_world.set_voxel(Vector3i(12, gy + 1, 6), VoxelWorld.pack_v(VoxelWorld.B.LANTERN_BLK, 0, VoxelWorld.Shape.FULL), false)
	_world.set_voxel(Vector3i(6, gy, 6), VoxelWorld.pack_v(VoxelWorld.B.CRAFT_TABLE, 0, VoxelWorld.Shape.FULL), false)

	# Fauna ambiental de fondo en zona segura (nunca sobre la lámpara ni frente a la cámara)
	var bg_mobs: Array = [
		["deer", Vector3(4.2, float(gy), 2.8)],
		["sheep", Vector3(14.8, float(gy), 2.6)]
	]
	for entry_raw in bg_mobs:
		var entry: Array = entry_raw
		var mob := VoxelMob.new()
		mob.mob_type = str(entry[0])
		mob.world_ref = _world
		mob.decorative_mode = true
		var sp: Vector3 = entry[1]
		var mgy: float = _world.get_ground_y(sp.x, sp.z)
		mob.herd_anchor = Vector3(sp.x, mgy, sp.z)
		add_child(mob)
		mob.global_position = Vector3(sp.x, mgy, sp.z)

func _process(delta: float) -> void:
	_anim_t += delta
	# Paneo cinematográfico suave manteniendo al aventurero y a Tomate siempre de frente
	if _cam != null and _cam_pivot != null:
		var sway_x: float = sin(_anim_t * 0.35) * 0.42
		var sway_y: float = cos(_anim_t * 0.28) * 0.12
		_cam.position = Vector3(-1.35 + sway_x, 2.02 + sway_y, 5.45)
		_cam.look_at(_cam_pivot.global_position + Vector3(-0.55, 1.05, 0.0), Vector3.UP)

	# Respiración sutil del aventurero 3D
	if _hero_pivot != null:
		_hero_pivot.position.y = _hero_base_y + sin(_anim_t * 2.1) * 0.018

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

	# Degradado horizontal oscuro suave en el tercio izquierdo (azul-pizarra oscuro translúcido -> transparente)
	var grad := Gradient.new()
	grad.set_offset(0, 0.0)
	grad.set_color(0, Color(0.032, 0.058, 0.106, 0.90))
	grad.set_offset(1, 1.0)
	grad.set_color(1, Color(0.032, 0.058, 0.106, 0.0))
	grad.add_point(0.62, Color(0.032, 0.058, 0.106, 0.64))
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_LINEAR
	gtex.fill_from = Vector2(0.0, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	gtex.width = 256
	gtex.height = 8

	_left_scrim = TextureRect.new()
	_left_scrim.anchor_left = 0.0; _left_scrim.anchor_right = 0.44
	_left_scrim.anchor_top = 0.0; _left_scrim.anchor_bottom = 1.0
	_left_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_left_scrim.stretch_mode = TextureRect.STRETCH_SCALE
	_left_scrim.texture = gtex
	_left_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_left_scrim)

	# Columna izquierda limpia estilo Hytale (logo arriba-izquierda + lista vertical minimalista)
	_left_col = Control.new()
	_left_col.anchor_left = 0.0; _left_col.anchor_right = 0.42
	_left_col.anchor_top = 0.0; _left_col.anchor_bottom = 1.0
	_left_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_left_col)

	var left_vb := VBoxContainer.new()
	left_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	left_vb.offset_left = 48
	left_vb.offset_top = 34
	left_vb.offset_right = -16
	left_vb.offset_bottom = -34
	left_vb.add_theme_constant_override("separation", 4)
	_left_col.add_child(left_vb)

	# Logo biselado TERRALUM alineado arriba-izquierda
	_title_lbl = Label.new()
	_title_lbl.text = "TERRALUM"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title_lbl.add_theme_font_size_override("font_size", 50)
	_title_lbl.add_theme_color_override("font_color", Color("#F6CE58"))
	_title_lbl.add_theme_color_override("font_outline_color", Color("#25190A"))
	_title_lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.09, 0.96))
	_title_lbl.add_theme_constant_override("outline_size", 8)
	_title_lbl.add_theme_constant_override("shadow_offset_x", 3)
	_title_lbl.add_theme_constant_override("shadow_offset_y", 5)
	left_vb.add_child(_title_lbl)

	# Subtítulo compacto "¡Con Tomate!" alineado arriba-izquierda
	_splash_lbl = Label.new()
	_splash_lbl.text = "¡Con Tomate!"
	_splash_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_splash_lbl.add_theme_font_size_override("font_size", 15)
	_splash_lbl.add_theme_color_override("font_color", Color("#D4AF37"))
	_splash_lbl.add_theme_color_override("font_outline_color", Color("#18120A"))
	_splash_lbl.add_theme_constant_override("outline_size", 4)
	left_vb.add_child(_splash_lbl)

	# Separador vertical sutil entre logo y opciones
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_vb.add_child(spacer)

	# Lista vertical minimalista de solo texto en mayúsculas (MUNDOS, GUÍA ELEMENTOS, OPCIONES, SALIR)
	var nav_vb := VBoxContainer.new()
	nav_vb.add_theme_constant_override("separation", 10)
	left_vb.add_child(nav_vb)

	_add_hytale_menu_item(nav_vb, "mundos", "MUNDOS", func() -> void:
		GameState.play_sfx("pop")
		_open_modal_panel(_play_panel)
		_refresh_worlds_list()
	)
	_add_hytale_menu_item(nav_vb, "guia", "GUÍA ELEMENTOS", func() -> void:
		GameState.play_sfx("pop")
		_open_modal_panel(_guide_panel)
	)
	_add_hytale_menu_item(nav_vb, "opciones", "OPCIONES", func() -> void:
		GameState.play_sfx("pop")
		_open_modal_panel(_opts_panel)
	)
	_add_hytale_menu_item(nav_vb, "salir", "SALIR", func() -> void:
		GameState.play_sfx("ui")
		get_tree().quit()
	)
	_set_menu_highlight("mundos")

	# Píldora compacta azul-pizarra con borde dorado fino en esquina superior derecha: icon.png + SQLTOP · v2.8.4
	var badge := PanelContainer.new()
	badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	badge.offset_left = -232; badge.offset_right = -32
	badge.offset_top = 24; badge.offset_bottom = 64
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.068, 0.104, 0.156, 0.88)
	bsb.border_color = COL_GOLD
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(16)
	bsb.set_content_margin_all(5)
	badge.add_theme_stylebox_override("panel", bsb)
	root.add_child(badge)

	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 8)
	badge.add_child(bh)

	var b_ic := TextureRect.new()
	b_ic.custom_minimum_size = Vector2(26, 26)
	b_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var ic_res: Resource = load("res://icon.png")
	if ic_res is Texture2D:
		b_ic.texture = ic_res as Texture2D
	bh.add_child(b_ic)

	var b_lbl := Label.new()
	b_lbl.text = "SQLTOP · v2.8.4"
	b_lbl.add_theme_font_size_override("font_size", 13)
	b_lbl.add_theme_color_override("font_color", Color("#F4ECE0"))
	bh.add_child(b_lbl)

	_build_play_modal(root)
	_build_options_modal(root)
	_build_guide_modal(root)

func _add_hytale_menu_item(parent: VBoxContainer, key: String, label_txt: String, on_press: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size = Vector2(280, 44)
	parent.add_child(row)

	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(4, 30)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.color = Color(0.83, 0.69, 0.22, 0.0)
	row.add_child(bar)

	var b := Button.new()
	b.text = label_txt
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(240, 44)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", COL_TEXT_IDLE)
	b.add_theme_color_override("font_hover_color", COL_GOLD)
	b.add_theme_color_override("font_focus_color", COL_GOLD)
	b.add_theme_color_override("font_pressed_color", Color("#FFE892"))
	b.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.09, 0.92))
	b.add_theme_constant_override("outline_size", 5)

	var empty_sb := StyleBoxEmpty.new()
	b.add_theme_stylebox_override("normal", empty_sb)
	b.add_theme_stylebox_override("hover", empty_sb)
	b.add_theme_stylebox_override("pressed", empty_sb)
	b.add_theme_stylebox_override("focus", empty_sb)

	b.mouse_entered.connect(func() -> void: _set_menu_highlight(key))
	b.focus_entered.connect(func() -> void: _set_menu_highlight(key))
	b.button_down.connect(func() -> void: _set_menu_highlight(key))
	b.pressed.connect(on_press)
	row.add_child(b)

	_menu_bars[key] = bar
	_menu_btns[key] = b

func _set_menu_highlight(key: String) -> void:
	_active_menu_key = key
	for k_raw in _menu_bars.keys():
		var k: String = str(k_raw)
		var bar: ColorRect = _menu_bars[k]
		var btn: Button = _menu_btns[k]
		var is_act: bool = (k == key)
		bar.color = COL_GOLD if is_act else Color(0.83, 0.69, 0.22, 0.0)
		btn.add_theme_color_override("font_color", COL_GOLD if is_act else COL_TEXT_IDLE)

func _open_modal_panel(panel: PanelContainer) -> void:
	_close_all_modals()
	if panel != null:
		panel.visible = true
	if _left_col != null:
		_left_col.visible = false
	if _left_scrim != null:
		_left_scrim.visible = false

func _close_all_modals() -> void:
	if _play_panel != null: _play_panel.visible = false
	if _opts_panel != null: _opts_panel.visible = false
	if _guide_panel != null: _guide_panel.visible = false
	if _left_col != null: _left_col.visible = true
	if _left_scrim != null: _left_scrim.visible = true

func _style_modal(p: PanelContainer, border_col: Color) -> void:
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.064, 0.098, 0.148, 0.96)
	psb.border_color = border_col
	psb.set_border_width_all(2)
	psb.border_width_bottom = 4
	psb.set_corner_radius_all(12)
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
	sb.set_corner_radius_all(8)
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
	_play_panel.anchor_top = 0.10; _play_panel.anchor_bottom = 0.92
	_play_panel.offset_left = -335; _play_panel.offset_right = 335
	_play_panel.offset_top = 0; _play_panel.offset_bottom = 0
	_play_panel.visible = false
	_style_modal(_play_panel, COL_GOLD)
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
	h.add_theme_color_override("font_color", COL_GOLD)
	top_bar.add_child(h)

	var close_b := _make_small_btn("✕", Color("#5B3942"), Vector2(44, 36), 15)
	close_b.pressed.connect(func() -> void:
		GameState.play_sfx("ui")
		_close_all_modals()
	)
	top_bar.add_child(close_b)

	# --- CREAR NUEVO MUNDO ---
	var create_box := PanelContainer.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.082, 0.125, 0.188, 0.96)
	csb.border_color = Color(0.84, 0.72, 0.36, 0.55)
	csb.set_border_width_all(1)
	csb.set_corner_radius_all(10)
	csb.set_content_margin_all(12)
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
	name_edit.custom_minimum_size = Vector2(0, 40)
	name_edit.add_theme_font_size_override("font_size", 14)
	inputs_row.add_child(name_edit)

	var seed_edit := LineEdit.new()
	seed_edit.placeholder_text = "Semilla (vacío = aleatoria)"
	seed_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_edit.custom_minimum_size = Vector2(0, 40)
	seed_edit.add_theme_font_size_override("font_size", 14)
	inputs_row.add_child(seed_edit)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	cvb.add_child(mode_row)

	var surv_btn := _make_small_btn("Supervivencia", Color("#2EC4B6"), Vector2(0, 38), 14)
	surv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var crea_btn := _make_small_btn("Creativo (Vuelo)", Color("#2D3A4E"), Vector2(0, 38), 14)
	crea_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var sync_mode_visual: Callable = func() -> void:
		var sb_on := StyleBoxFlat.new()
		sb_on.bg_color = Color("#2EC4B6")
		sb_on.set_corner_radius_all(8)
		var sb_off := StyleBoxFlat.new()
		sb_off.bg_color = Color("#2D3A4E")
		sb_off.set_corner_radius_all(8)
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

	var create_go_btn := _make_small_btn("CREAR Y JUGAR", Color("#C89B2E"), Vector2(0, 42), 15)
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
		rsb.bg_color = Color(0.086, 0.130, 0.194, 0.96)
		rsb.border_color = Color(0.84, 0.72, 0.36, 0.48)
		rsb.set_border_width_all(1)
		rsb.set_corner_radius_all(8)
		rsb.set_content_margin_all(9)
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
	_opts_panel.offset_left = -225; _opts_panel.offset_right = 225
	_opts_panel.offset_top = -205; _opts_panel.offset_bottom = 205
	_opts_panel.visible = false
	_style_modal(_opts_panel, COL_GOLD)
	root.add_child(_opts_panel)

	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 10)
	_opts_panel.add_child(ov)

	var oh := Label.new()
	oh.text = "OPCIONES DE RENDIMIENTO Y CONTROL"
	oh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	oh.add_theme_color_override("font_color", COL_GOLD)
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

	var close_b := _make_small_btn("Cerrar", Color("#2D3A4E"), Vector2(140, 36), 14)
	close_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_b.pressed.connect(func() -> void:
		GameState.play_sfx("ui")
		_close_all_modals()
	)
	ov.add_child(close_b)

func _build_guide_modal(root: Control) -> void:
	_guide_panel = PanelContainer.new()
	_guide_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_guide_panel.offset_left = -280; _guide_panel.offset_right = 280
	_guide_panel.offset_top = -175; _guide_panel.offset_bottom = 175
	_guide_panel.visible = false
	_style_modal(_guide_panel, COL_GOLD)
	root.add_child(_guide_panel)

	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 8)
	_guide_panel.add_child(gv)

	var gt := Label.new()
	gt.text = "GUÍA RÁPIDA · TABLA PERIÓDICA Y CONTROLES"
	gt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gt.add_theme_font_size_override("font_size", 16)
	gt.add_theme_color_override("font_color", COL_GOLD)
	gv.add_child(gt)

	var lines: Array[String] = [
		"• Aleaciones en el Horno (usa Carbón C o Madera):",
		"  Cu + Sn = Bronce  |  Fe + C = Acero  |  Ti + Al = Titanio",
		"  Si + C = Cristal Reforzado  |  S + C = Pólvora",
		"• Progresión de armas/herramientas: Madera → Piedra → Cobre → Bronce → Hierro → Acero → Titanio.",
		"• Bloques funcionales (pulsa Usar): Horno, Mesa de Crafteo, Fogata (cocina carne), Cofre (27 slots), Cama (respawn).",
		"• Tu gato Tomate es inmortal, te sigue, recoge ítems cercanos y avisa con '!' si hay enemigos.",
		"• Explora más allá de 125 bloques para descubrir aldeas raras y hacer trueque."
	]
	for line_txt: String in lines:
		var l := Label.new()
		l.text = line_txt
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_color", Color("#E4EEF6"))
		gv.add_child(l)

	var g_close := _make_small_btn("Cerrar", Color("#2D3A4E"), Vector2(140, 36), 14)
	g_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g_close.pressed.connect(func() -> void:
		GameState.play_sfx("ui")
		_close_all_modals()
	)
	gv.add_child(g_close)
