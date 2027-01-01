extends Node3D
class_name FirstPersonHand

static var _extruded_cache: Dictionary = {}

var pivot: Node3D = null
var model_root: Node3D = null
var _bob_phase: float = 0.0
var _swing_t: float = 0.0
var _swing_dur: float = 0.26
var _combo_step: int = 0
var _is_blocking: bool = false
var _current_item_id: int = -1
var _torch_light: OmniLight3D = null
var _base_light_energy: float = 0.0
var _flicker_t: float = 0.0
var active_light_range: float = 0.0

const BASE_POS := Vector3(0.34, -0.34, -0.52)
var _equip_t: float = 0.0

func _ready() -> void:
	pivot = Node3D.new()
	pivot.position = BASE_POS
	add_child(pivot)

	model_root = Node3D.new()
	model_root.scale = Vector3(1.12, 1.12, 1.12)
	pivot.add_child(model_root)

	set_held_item(0)

func trigger_swing(combo_idx: int = 0) -> void:
	_combo_step = combo_idx
	_swing_dur = 0.30 if combo_idx == 3 else 0.24
	_swing_t = _swing_dur

func set_blocking(val: bool) -> void:
	_is_blocking = val

func update_hand(delta: float, horiz_speed: float, on_floor: bool) -> void:
	if pivot == null:
		return
	var moving: bool = horiz_speed > 0.25 and on_floor
	if moving:
		_bob_phase += delta * clampf(horiz_speed * 2.1, 4.5, 11.0)
	else:
		_bob_phase += delta * 1.45

	# Parpadeo cálido y sutil de la luz en mano (antorcha, fogata, farol, prisma)
	if _torch_light != null and is_instance_valid(_torch_light):
		_flicker_t += delta * 7.5
		_torch_light.light_energy = _base_light_energy * (0.94 + sin(_flicker_t) * 0.04 + cos(_flicker_t * 1.7) * 0.02)

	# Balanceo orgánico al caminar + respiración sutil en reposo
	var bob_x: float = cos(_bob_phase) * (0.032 if moving else 0.005)
	var bob_y: float = absf(sin(_bob_phase)) * (-0.028 if moving else -0.005)
	var bob_roll: float = cos(_bob_phase) * (0.045 if moving else 0.008)

	# Combo de 3 golpes estilo Hytale (1: Tajo Izq, 2: Tajo Der, 3: Golpe Descendente Crítico) + Bloqueo
	var swing_pitch: float = 0.0
	var swing_yaw: float = 0.0
	var swing_roll: float = 0.0
	var swing_x: float = 0.0
	var swing_z: float = 0.0
	var swing_y: float = 0.0
	if _swing_t > 0.0:
		_swing_t = maxf(0.0, _swing_t - delta)
		var p: float = 1.0 - (_swing_t / _swing_dur)
		var curve: float = sin(p * PI)
		var impact: float = pow(curve, 1.35)
		var windup: float = sin(clampf(p * 3.5, 0.0, 1.0) * PI) * 0.25 if p < 0.28 else 0.0
		if _combo_step == 1:
			# Tajo horizontal derecha -> izquierda
			var sweep: float = lerpf(-0.55, 0.95, clampf(p * 1.4, 0.0, 1.0))
			swing_pitch = -impact * 0.52
			swing_yaw = sweep * curve * 1.15
			swing_roll = impact * 0.78
			swing_x = -impact * 0.28
			swing_z = -impact * 0.22
			swing_y = -impact * 0.04
		elif _combo_step == 2:
			# Tajo inverso izquierda -> derecha
			var sweep2: float = lerpf(0.85, -0.75, clampf(p * 1.4, 0.0, 1.0))
			swing_pitch = -impact * 0.48
			swing_yaw = sweep2 * curve * 1.15
			swing_roll = -impact * 0.82
			swing_x = impact * 0.14
			swing_z = -impact * 0.22
			swing_y = -impact * 0.05
		elif _combo_step == 3:
			# Golpe descendente crítico pesado (overhead cleave)
			var over_w: float = sin(clampf(p * 3.2, 0.0, 1.0) * PI) * 0.52 if p < 0.32 else 0.0
			swing_pitch = over_w - impact * 1.65
			swing_yaw = impact * 0.12
			swing_roll = -impact * 0.18
			swing_x = -impact * 0.14
			swing_z = -impact * 0.30
			swing_y = over_w * 0.24 - impact * 0.18
		else:
			swing_pitch = windup - impact * 1.28
			swing_yaw = impact * 0.42
			swing_roll = -impact * 0.34
			swing_z = -impact * 0.19
			swing_y = -impact * 0.09

	var blk_off := Vector3(-0.24, 0.09, 0.06) if _is_blocking else Vector3.ZERO
	var blk_pitch: float = 0.22 if _is_blocking else 0.0
	var blk_yaw: float = 0.58 if _is_blocking else 0.0
	var blk_roll: float = 0.24 if _is_blocking else 0.0

	var equip_dip: float = 0.0
	if _equip_t > 0.0:
		_equip_t = maxf(0.0, _equip_t - delta)
		equip_dip = -(_equip_t / 0.18) * 0.22
	var target_pos: Vector3 = BASE_POS + blk_off + Vector3(bob_x + swing_x, bob_y + swing_y + equip_dip, swing_z)
	pivot.position = pivot.position.lerp(target_pos, minf(1.0, delta * 22.0))
	pivot.rotation.x = lerpf(pivot.rotation.x, swing_pitch + blk_pitch, minf(1.0, delta * 26.0))
	pivot.rotation.y = lerpf(pivot.rotation.y, swing_yaw + blk_yaw, minf(1.0, delta * 26.0))
	pivot.rotation.z = lerpf(pivot.rotation.z, bob_roll + swing_roll + blk_roll, minf(1.0, delta * 22.0))

func set_held_item(item_id: int) -> void:
	if item_id == _current_item_id and model_root != null and model_root.get_child_count() > 0:
		return
	_current_item_id = item_id
	_equip_t = 0.18
	if model_root == null:
		return
	for ch in model_root.get_children():
		ch.queue_free()
	_torch_light = null
	_base_light_energy = 0.0
	active_light_range = 0.0

	if item_id <= 0:
		_build_bare_hand()
	elif item_id >= 60 and item_id <= 68:
		_build_sword(item_id - 60)
	elif item_id >= 70 and item_id <= 78:
		_build_pickaxe(item_id - 70)
	elif item_id >= 80 and item_id <= 89 and item_id != 88:
		var axe_tier: int = 8 if item_id == 89 else (item_id - 80)
		_build_axe(axe_tier)
	elif item_id >= 110 and item_id <= 115:
		var sh_tiers: Array[int] = [0, 1, 3, 4, 5, 6]
		_build_shovel(sh_tiers[item_id - 110])
	elif item_id == 126:
		_build_bow()
	elif item_id == 88:
		_build_shield()
	elif item_id == 55 or item_id == 56 or item_id == 94:
		_build_torch(item_id == 56, item_id == 94)
	elif item_id == 11 or item_id == 29:
		_build_campfire_in_hand()
	elif item_id == 147:
		_build_prism_core()
	elif item_id == 148:
		_build_prism_staff()
	elif item_id >= 1 and item_id <= 22 or item_id >= 90 and item_id <= 109:
		_build_block_in_hand(item_id)
	else:
		_build_extruded_item_sprite(item_id)

func _attach_hand_light(col: Color, energy: float, rng: float, pos: Vector3) -> void:
	_torch_light = OmniLight3D.new()
	_torch_light.light_color = col
	_torch_light.light_energy = energy
	_torch_light.omni_range = rng
	_torch_light.shadow_enabled = false
	_torch_light.position = pos
	model_root.add_child(_torch_light)
	_base_light_energy = energy
	active_light_range = rng

func _add_box(sz: Vector3, pos: Vector3, col: Color, rot_deg: Vector3 = Vector3.ZERO, emissive: bool = false, metallic: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metallic
	mat.roughness = 0.28 if metallic > 0.3 else 0.72
	if emissive:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	model_root.add_child(mi)
	return mi

func _build_bare_hand() -> void:
	_add_box(Vector3(0.11, 0.11, 0.32), Vector3(0.02, -0.02, 0.05), Color("#E0AF88"), Vector3(-16, -24, 12))
	_add_box(Vector3(0.125, 0.125, 0.12), Vector3(0.05, -0.04, 0.21), Color("#2D6886"), Vector3(-16, -24, 12))

func _build_sword(tier: int) -> void:
	var col: Color = TexFactory.get_tier_color(tier)
	var is_prism: bool = (tier >= 8)
	var met: float = 0.68 if tier >= 2 else 0.10
	var r := Vector3(-16, -20, 8)
	var sw_root := Node3D.new()
	sw_root.scale = Vector3(0.74, 0.74, 0.74)
	sw_root.position = Vector3(0.03, 0.02, 0.02)
	model_root.add_child(sw_root)
	var old_mr: Node3D = model_root
	model_root = sw_root
	# Empuñadura con bandas de cuero + pomo escalonado
	_add_box(Vector3(0.040, 0.15, 0.040), Vector3(0.0, -0.14, 0.0), Color("#5A361D"), r)
	_add_box(Vector3(0.048, 0.028, 0.048), Vector3(0.0, -0.11, -0.008), Color("#3D2414"), r)
	_add_box(Vector3(0.048, 0.028, 0.048), Vector3(0.0, -0.17, 0.008), Color("#3D2414"), r)
	_add_box(Vector3(0.068, 0.046, 0.068), Vector3(0.0, -0.23, 0.022), Color("#E8B93C"), r, false, 0.62)
	# Guarda cruzada con extremos biselados y gema central
	_add_box(Vector3(0.21, 0.042, 0.056), Vector3(0.0, -0.05, -0.02), col.darkened(0.25), r, is_prism, met)
	_add_box(Vector3(0.042, 0.064, 0.044), Vector3(-0.095, -0.042, -0.02), col.darkened(0.18), r, is_prism, met)
	_add_box(Vector3(0.042, 0.064, 0.044), Vector3(0.095, -0.042, -0.02), col.darkened(0.18), r, is_prism, met)
	_add_box(Vector3(0.058, 0.058, 0.066), Vector3(0.0, -0.05, -0.02), Color("#46FFF4") if is_prism else Color("#F6C945"), r, is_prism, 0.65)
	# Hoja 3D escalonada con filo brillante, núcleo y punta biselada
	_add_box(Vector3(0.088, 0.36, 0.018), Vector3(0.0, 0.15, -0.062), col.lightened(0.12), r, is_prism, met)
	_add_box(Vector3(0.056, 0.38, 0.030), Vector3(0.0, 0.16, -0.064), col, r, is_prism, met)
	_add_box(Vector3(0.024, 0.36, 0.038), Vector3(0.0, 0.16, -0.064), col.lightened(0.26), r, is_prism, met)
	_add_box(Vector3(0.062, 0.072, 0.022), Vector3(0.0, 0.37, -0.114), col.lightened(0.18), r, is_prism, met)
	_add_box(Vector3(0.034, 0.072, 0.018), Vector3(0.0, 0.43, -0.128), col.lightened(0.30), r, is_prism, met)
	model_root = old_mr

func _build_pickaxe(tier: int) -> void:
	var col: Color = TexFactory.get_tier_color(tier)
	var is_prism: bool = (tier >= 8)
	var met: float = 0.68 if tier >= 2 else 0.10
	var r := Vector3(-18, -22, 10)
	# Mango de madera + agarre inferior + collar metálico reforzado
	_add_box(Vector3(0.042, 0.48, 0.042), Vector3(0.0, 0.02, 0.0), Color("#7D5230"), r)
	_add_box(Vector3(0.050, 0.10, 0.050), Vector3(0.0, -0.15, 0.05), Color("#4E321E"), r)
	_add_box(Vector3(0.068, 0.076, 0.072), Vector3(0.0, 0.22, -0.06), Color("#3D3228"), r, false, 0.35)
	# Cabeza escalonada de doble punta con micro-bisel
	_add_box(Vector3(0.054, 0.074, 0.22), Vector3(0.0, 0.24, -0.07), col, r, is_prism, met)
	_add_box(Vector3(0.044, 0.062, 0.11), Vector3(0.018, 0.21, -0.19), col.lightened(0.12), Vector3(8, -22, 10), is_prism, met)
	_add_box(Vector3(0.030, 0.044, 0.09), Vector3(0.030, 0.16, -0.27), col.lightened(0.24), Vector3(24, -22, 10), is_prism, met)
	_add_box(Vector3(0.044, 0.062, 0.11), Vector3(-0.018, 0.21, 0.06), col.darkened(0.10), Vector3(-38, -22, 10), is_prism, met)
	_add_box(Vector3(0.030, 0.044, 0.08), Vector3(-0.030, 0.15, 0.13), col.darkened(0.18), Vector3(-52, -22, 10), is_prism, met)

func _build_axe(tier: int) -> void:
	var col: Color = TexFactory.get_tier_color(tier)
	var is_prism: bool = (tier >= 8)
	var met: float = 0.68 if tier >= 2 else 0.10
	var r := Vector3(-18, -22, 10)
	_add_box(Vector3(0.042, 0.46, 0.042), Vector3(0.0, 0.02, 0.0), Color("#7D5230"), r)
	_add_box(Vector3(0.050, 0.10, 0.050), Vector3(0.0, -0.14, 0.05), Color("#4E321E"), r)
	_add_box(Vector3(0.064, 0.074, 0.068), Vector3(0.0, 0.20, -0.05), Color("#3D3228"), r, false, 0.35)
	# Hoja de hacha escalonada con filo biselado y contrapeso trasero
	_add_box(Vector3(0.050, 0.14, 0.12), Vector3(0.0, 0.21, -0.13), col.darkened(0.12), r, is_prism, met)
	_add_box(Vector3(0.036, 0.19, 0.08), Vector3(0.0, 0.21, -0.19), col, r, is_prism, met)
	_add_box(Vector3(0.022, 0.22, 0.046), Vector3(0.0, 0.21, -0.24), col.lightened(0.24), r, is_prism, met)
	_add_box(Vector3(0.042, 0.07, 0.055), Vector3(0.0, 0.21, 0.01), col.darkened(0.20), r, is_prism, met)

func _build_shovel(tier: int) -> void:
	var col: Color = TexFactory.get_tier_color(tier)
	var met: float = 0.62 if tier >= 2 else 0.10
	var r := Vector3(-18, -20, 8)
	_add_box(Vector3(0.040, 0.46, 0.040), Vector3(0.0, -0.02, 0.0), Color("#7D5230"), r)
	_add_box(Vector3(0.058, 0.064, 0.058), Vector3(0.0, 0.17, -0.05), Color("#463222"), r)
	_add_box(Vector3(0.135, 0.15, 0.028), Vector3(0.0, 0.25, -0.08), col, r, false, met)
	_add_box(Vector3(0.098, 0.06, 0.022), Vector3(0.0, 0.34, -0.11), col.lightened(0.18), r, false, met)
	_add_box(Vector3(0.054, 0.04, 0.018), Vector3(0.0, 0.38, -0.125), col.lightened(0.26), r, false, met)

func _build_bow() -> void:
	_add_box(Vector3(0.044, 0.28, 0.048), Vector3(0.0, 0.05, -0.05), Color("#8A562C"), Vector3(-10, -25, 0))
	_add_box(Vector3(0.050, 0.08, 0.054), Vector3(0.0, 0.05, -0.05), Color("#4E301B"), Vector3(-10, -25, 0))
	_add_box(Vector3(0.036, 0.16, 0.042), Vector3(0.0, 0.23, -0.01), Color("#6E4220"), Vector3(24, -25, 0))
	_add_box(Vector3(0.036, 0.16, 0.042), Vector3(0.0, -0.13, -0.01), Color("#6E4220"), Vector3(-44, -25, 0))
	_add_box(Vector3(0.012, 0.50, 0.012), Vector3(0.0, 0.05, 0.06), Color("#E6E0D4"), Vector3(-10, -25, 0))

func _build_shield() -> void:
	var r := Vector3(-8, -32, 5)
	_add_box(Vector3(0.28, 0.36, 0.040), Vector3(-0.04, 0.0, -0.02), Color("#7A5230"), r)
	_add_box(Vector3(0.31, 0.042, 0.052), Vector3(-0.04, 0.16, -0.02), Color("#C4CEDB"), r, false, 0.58)
	_add_box(Vector3(0.31, 0.042, 0.052), Vector3(-0.04, -0.16, -0.02), Color("#C4CEDB"), r, false, 0.58)
	_add_box(Vector3(0.042, 0.32, 0.050), Vector3(-0.18, 0.0, -0.02), Color("#B8C4D4"), r, false, 0.58)
	_add_box(Vector3(0.042, 0.32, 0.050), Vector3(0.10, 0.0, -0.02), Color("#B8C4D4"), r, false, 0.58)
	_add_box(Vector3(0.10, 0.10, 0.064), Vector3(-0.04, 0.0, -0.03), Color("#F2C244"), r, false, 0.68)

func _build_torch(is_prism: bool, is_lantern: bool = false) -> void:
	if is_lantern:
		_add_box(Vector3(0.16, 0.032, 0.16), Vector3(0.0, 0.22, -0.04), Color("#3A404C"), Vector3(-10, -18, 4), false, 0.55)
		_add_box(Vector3(0.16, 0.032, 0.16), Vector3(0.0, 0.00, -0.04), Color("#3A404C"), Vector3(-10, -18, 4), false, 0.55)
		_add_box(Vector3(0.12, 0.19, 0.12), Vector3(0.0, 0.11, -0.04), Color("#FFE278"), Vector3(-10, -18, 4), true)
	else:
		_add_box(Vector3(0.056, 0.34, 0.056), Vector3(0.0, 0.02, 0.0), Color("#7A4F2C"), Vector3(-12, -16, 6))
		_add_box(Vector3(0.066, 0.042, 0.066), Vector3(0.0, 0.16, -0.024), Color("#3B281B"), Vector3(-12, -16, 6))
		var flame_col: Color = Color("#46FFF5") if is_prism else Color("#FFCC44")
		var tip_col: Color = Color("#D8FFFF") if is_prism else Color("#FFF4AA")
		_add_box(Vector3(0.082, 0.10, 0.082), Vector3(0.0, 0.21, -0.03), flame_col, Vector3(-12, -16, 6), true)
		_add_box(Vector3(0.050, 0.07, 0.050), Vector3(0.0, 0.28, -0.04), tip_col, Vector3(-12, -16, 6), true)
	var lcol: Color = Color("#48F8EC") if is_prism else Color("#FFBD58")
	var lenergy: float = 2.8 if is_prism else 2.4
	var lrange: float = 13.5 if is_prism else 11.5
	_attach_hand_light(lcol, lenergy, lrange, Vector3(0.0, 0.26, -0.08))

func _build_campfire_in_hand() -> void:
	# Escala compacta de bloque/antorcha en mano + luz cálida suave (sin lavar la pantalla en naranja)
	_add_box(Vector3(0.145, 0.036, 0.036), Vector3(0.04, -0.06, -0.02), Color("#6C4426"), Vector3(10, -24, 6))
	_add_box(Vector3(0.036, 0.036, 0.145), Vector3(0.04, -0.06, -0.02), Color("#5A361E"), Vector3(10, -24, 6))
	_add_box(Vector3(0.068, 0.078, 0.068), Vector3(0.04, 0.005, -0.025), Color("#FF9436"), Vector3(10, -24, 6), true)
	_add_box(Vector3(0.040, 0.052, 0.040), Vector3(0.04, 0.052, -0.03), Color("#FFE88A"), Vector3(10, -24, 6), true)
	_attach_hand_light(Color("#FFBE78"), 1.05, 8.5, Vector3(0.04, 0.09, -0.06))

func _build_prism_core() -> void:
	_add_box(Vector3(0.16, 0.16, 0.16), Vector3(0.0, 0.06, -0.02), Color("#46FFF4"), Vector3(32, 42, 18), true)
	_add_box(Vector3(0.20, 0.06, 0.20), Vector3(0.0, 0.06, -0.02), Color("#9A4DFF"), Vector3(32, 42, 18), true)
	_attach_hand_light(Color("#48F8EC"), 2.5, 11.5, Vector3(0.0, 0.08, -0.05))

func _build_prism_staff() -> void:
	_add_box(Vector3(0.042, 0.56, 0.042), Vector3(0.0, 0.0, 0.0), Color("#4E3220"), Vector3(-16, -20, 8))
	_add_box(Vector3(0.088, 0.048, 0.088), Vector3(0.0, 0.24, -0.07), Color("#F4C442"), Vector3(-16, -20, 8), false, 0.72)
	_add_box(Vector3(0.12, 0.14, 0.12), Vector3(0.0, 0.34, -0.10), Color("#46FFF4"), Vector3(24, 38, 18), true)
	_add_box(Vector3(0.15, 0.055, 0.15), Vector3(0.0, 0.34, -0.10), Color("#9A4DFF"), Vector3(24, 38, 18), true)
	_attach_hand_light(Color("#58F6FF"), 2.7, 12.5, Vector3(0.0, 0.36, -0.12))

func _build_block_in_hand(item_id: int) -> void:
	var blk_id: int = item_id
	if item_id >= 90 and item_id <= 96:
		blk_id = VoxelWorld.B.CRAFT_TABLE + (item_id - 90)
	elif item_id == 109:
		blk_id = VoxelWorld.B.BOOKSHELF
	if VoxelWorld.BLOCK_INFO.has(blk_id):
		var mi := MeshInstance3D.new()
		mi.mesh = TexFactory.get_drop_block_mesh(blk_id)
		mi.material_override = TexFactory.get_shared_atlas_material()
		mi.scale = Vector3(0.92, 0.92, 0.92)
		mi.position = Vector3(0.0, 0.0, 0.0)
		mi.rotation_degrees = Vector3(14, -34, 6)
		model_root.add_child(mi)
	else:
		_build_extruded_item_sprite(item_id)

static func _get_extruded_item_mesh(item_id: int) -> ArrayMesh:
	if _extruded_cache.has(item_id):
		return _extruded_cache[item_id] as ArrayMesh
	var tex: ImageTexture = TexFactory.get_item_icon(item_id)
	var img: Image = tex.get_image()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pw: float = 0.0175
	var depth: float = 0.022
	var half_z: float = depth * 0.5
	for y in range(16):
		for x in range(16):
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var x0: float = (float(x) - 8.0) * pw
			var x1: float = x0 + pw
			var y1: float = (8.0 - float(y)) * pw
			var y0: float = y1 - pw
			# Frente (+Z) y Dorso (-Z)
			var cf: Color = c
			var cb: Color = c.darkened(0.14)
			var cs: Color = c.darkened(0.24)
			# Front
			st.set_normal(Vector3.BACK); st.set_color(cf)
			st.add_vertex(Vector3(x0, y0, half_z)); st.add_vertex(Vector3(x1, y1, half_z)); st.add_vertex(Vector3(x1, y0, half_z))
			st.add_vertex(Vector3(x0, y0, half_z)); st.add_vertex(Vector3(x0, y1, half_z)); st.add_vertex(Vector3(x1, y1, half_z))
			# Back
			st.set_normal(Vector3.FORWARD); st.set_color(cb)
			st.add_vertex(Vector3(x1, y0, -half_z)); st.add_vertex(Vector3(x0, y1, -half_z)); st.add_vertex(Vector3(x0, y0, -half_z))
			st.add_vertex(Vector3(x1, y0, -half_z)); st.add_vertex(Vector3(x1, y1, -half_z)); st.add_vertex(Vector3(x0, y1, -half_z))
			# Bordes extruidos solo donde el píxel vecino es transparente
			if x == 0 or img.get_pixel(x - 1, y).a < 0.5:
				st.set_normal(Vector3.LEFT); st.set_color(cs)
				st.add_vertex(Vector3(x0, y0, -half_z)); st.add_vertex(Vector3(x0, y1, half_z)); st.add_vertex(Vector3(x0, y0, half_z))
				st.add_vertex(Vector3(x0, y0, -half_z)); st.add_vertex(Vector3(x0, y1, -half_z)); st.add_vertex(Vector3(x0, y1, half_z))
			if x == 15 or img.get_pixel(x + 1, y).a < 0.5:
				st.set_normal(Vector3.RIGHT); st.set_color(cs)
				st.add_vertex(Vector3(x1, y0, half_z)); st.add_vertex(Vector3(x1, y1, -half_z)); st.add_vertex(Vector3(x1, y0, -half_z))
				st.add_vertex(Vector3(x1, y0, half_z)); st.add_vertex(Vector3(x1, y1, half_z)); st.add_vertex(Vector3(x1, y1, -half_z))
			if y == 0 or img.get_pixel(x, y - 1).a < 0.5:
				st.set_normal(Vector3.UP); st.set_color(c.lightened(0.10))
				st.add_vertex(Vector3(x0, y1, half_z)); st.add_vertex(Vector3(x1, y1, -half_z)); st.add_vertex(Vector3(x1, y1, half_z))
				st.add_vertex(Vector3(x0, y1, half_z)); st.add_vertex(Vector3(x0, y1, -half_z)); st.add_vertex(Vector3(x1, y1, -half_z))
			if y == 15 or img.get_pixel(x, y + 1).a < 0.5:
				st.set_normal(Vector3.DOWN); st.set_color(cs)
				st.add_vertex(Vector3(x0, y0, -half_z)); st.add_vertex(Vector3(x1, y0, half_z)); st.add_vertex(Vector3(x1, y0, -half_z))
				st.add_vertex(Vector3(x0, y0, -half_z)); st.add_vertex(Vector3(x0, y0, half_z)); st.add_vertex(Vector3(x1, y0, half_z))
	var am: ArrayMesh = st.commit()
	_extruded_cache[item_id] = am
	return am

func _build_extruded_item_sprite(item_id: int) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _get_extruded_item_mesh(item_id)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.58
	mi.material_override = mat
	mi.position = Vector3(0.0, 0.03, -0.02)
	mi.rotation_degrees = Vector3(8, -28, 6)
	model_root.add_child(mi)
