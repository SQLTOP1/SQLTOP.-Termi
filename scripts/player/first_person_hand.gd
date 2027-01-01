extends Node3D
class_name FirstPersonHand

var pivot: Node3D = null
var model_root: Node3D = null
var _bob_phase: float = 0.0
var _swing_t: float = 0.0
var _swing_dur: float = 0.26
var _current_item_id: int = -1
var _torch_light: OmniLight3D = null
var active_light_range: float = 0.0

const BASE_POS := Vector3(0.42, -0.34, -0.58)

func _ready() -> void:
	pivot = Node3D.new()
	pivot.position = BASE_POS
	add_child(pivot)

	model_root = Node3D.new()
	pivot.add_child(model_root)

	set_held_item(0)

func trigger_swing() -> void:
	_swing_t = _swing_dur

func update_hand(delta: float, horiz_speed: float, on_floor: bool) -> void:
	if pivot == null:
		return
	var moving: bool = horiz_speed > 0.25 and on_floor
	if moving:
		_bob_phase += delta * clampf(horiz_speed * 2.1, 4.5, 11.0)
	else:
		_bob_phase += delta * 1.45

	# Balanceo orgánico al caminar + respiración sutil en reposo
	var bob_x: float = cos(_bob_phase) * (0.032 if moving else 0.005)
	var bob_y: float = absf(sin(_bob_phase)) * (-0.028 if moving else -0.005)
	var bob_roll: float = cos(_bob_phase) * (0.045 if moving else 0.008)

	# Golpeo / minado con peso real (retroceso breve -> impacto seco -> recuperación)
	var swing_pitch: float = 0.0
	var swing_yaw: float = 0.0
	var swing_roll: float = 0.0
	var swing_z: float = 0.0
	var swing_y: float = 0.0
	if _swing_t > 0.0:
		_swing_t = maxf(0.0, _swing_t - delta)
		var p: float = 1.0 - (_swing_t / _swing_dur)
		var curve: float = sin(p * PI)
		var impact: float = pow(curve, 1.35)
		var windup: float = sin(clampf(p * 3.5, 0.0, 1.0) * PI) * 0.25 if p < 0.28 else 0.0
		swing_pitch = windup - impact * 1.28
		swing_yaw = impact * 0.42
		swing_roll = -impact * 0.34
		swing_z = -impact * 0.19
		swing_y = -impact * 0.09

	var target_pos: Vector3 = BASE_POS + Vector3(bob_x, bob_y + swing_y, swing_z)
	pivot.position = pivot.position.lerp(target_pos, minf(1.0, delta * 22.0))
	pivot.rotation.x = lerpf(pivot.rotation.x, swing_pitch, minf(1.0, delta * 26.0))
	pivot.rotation.y = lerpf(pivot.rotation.y, swing_yaw, minf(1.0, delta * 26.0))
	pivot.rotation.z = lerpf(pivot.rotation.z, bob_roll + swing_roll, minf(1.0, delta * 22.0))

func set_held_item(item_id: int) -> void:
	if item_id == _current_item_id and model_root != null and model_root.get_child_count() > 0:
		return
	_current_item_id = item_id
	if model_root == null:
		return
	for ch in model_root.get_children():
		ch.queue_free()
	_torch_light = null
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
	elif item_id == 147:
		_build_prism_core()
	elif item_id == 148:
		_build_prism_staff()
	elif item_id >= 1 and item_id <= 22 or item_id >= 90 and item_id <= 109:
		_build_block_in_hand(item_id)
	else:
		_build_item_slab(TexFactory.get_item_color(item_id))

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
	mat.roughness = 0.32 if metallic > 0.3 else 0.72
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
	var met: float = 0.65 if tier >= 2 else 0.08
	# Empuñadura envuelta en cuero + pomo dorado
	_add_box(Vector3(0.044, 0.15, 0.044), Vector3(0.0, -0.14, 0.0), Color("#5E3A20"), Vector3(-14, -18, 8))
	_add_box(Vector3(0.064, 0.048, 0.064), Vector3(0.0, -0.22, 0.02), Color("#E8B93C"), Vector3(-14, -18, 8), false, 0.55)
	# Guarda cruzada esculpida
	_add_box(Vector3(0.20, 0.044, 0.056), Vector3(0.0, -0.05, -0.02), col.darkened(0.22), Vector3(-14, -18, 8), is_prism, met)
	_add_box(Vector3(0.058, 0.058, 0.064), Vector3(0.0, -0.05, -0.02), Color("#F6C945"), Vector3(-14, -18, 8), is_prism, 0.6)
	# Hoja biselada con nervio central
	_add_box(Vector3(0.078, 0.42, 0.024), Vector3(0.0, 0.18, -0.07), col, Vector3(-14, -18, 8), is_prism, met)
	_add_box(Vector3(0.030, 0.38, 0.032), Vector3(0.0, 0.17, -0.07), col.lightened(0.22), Vector3(-14, -18, 8), is_prism, met)
	_add_box(Vector3(0.048, 0.09, 0.020), Vector3(0.0, 0.42, -0.13), col.lightened(0.18), Vector3(-14, -18, 8), is_prism, met)

func _build_pickaxe(tier: int) -> void:
	var col: Color = TexFactory.get_tier_color(tier)
	var is_prism: bool = (tier >= 8)
	var met: float = 0.65 if tier >= 2 else 0.08
	# Mango de madera reforzado + cuello de unión
	_add_box(Vector3(0.044, 0.48, 0.044), Vector3(0.0, 0.02, 0.0), Color("#7D5230"), Vector3(-18, -22, 10))
	_add_box(Vector3(0.064, 0.072, 0.064), Vector3(0.0, 0.22, -0.06), Color("#463222"), Vector3(-18, -22, 10))
	# Cabeza arqueada de doble punta
	_add_box(Vector3(0.052, 0.072, 0.24), Vector3(0.0, 0.24, -0.07), col, Vector3(-18, -22, 10), is_prism, met)
	_add_box(Vector3(0.042, 0.058, 0.13), Vector3(0.02, 0.20, -0.21), col.lightened(0.14), Vector3(12, -22, 10), is_prism, met)
	_add_box(Vector3(0.042, 0.058, 0.13), Vector3(-0.02, 0.21, 0.08), col.darkened(0.12), Vector3(-42, -22, 10), is_prism, met)

func _build_axe(tier: int) -> void:
	var col: Color = TexFactory.get_tier_color(tier)
	var is_prism: bool = (tier >= 8)
	var met: float = 0.65 if tier >= 2 else 0.08
	_add_box(Vector3(0.044, 0.46, 0.044), Vector3(0.0, 0.02, 0.0), Color("#7D5230"), Vector3(-18, -22, 10))
	_add_box(Vector3(0.062, 0.07, 0.062), Vector3(0.0, 0.20, -0.05), Color("#463222"), Vector3(-18, -22, 10))
	_add_box(Vector3(0.048, 0.16, 0.14), Vector3(0.0, 0.21, -0.14), col, Vector3(-18, -22, 10), is_prism, met)
	_add_box(Vector3(0.028, 0.20, 0.06), Vector3(0.0, 0.21, -0.22), col.lightened(0.20), Vector3(-18, -22, 10), is_prism, met)

func _build_shovel(tier: int) -> void:
	var col: Color = TexFactory.get_tier_color(tier)
	var met: float = 0.60 if tier >= 2 else 0.08
	_add_box(Vector3(0.042, 0.46, 0.042), Vector3(0.0, -0.02, 0.0), Color("#7D5230"), Vector3(-18, -20, 8))
	_add_box(Vector3(0.13, 0.16, 0.028), Vector3(0.0, 0.25, -0.08), col, Vector3(-18, -20, 8), false, met)
	_add_box(Vector3(0.09, 0.06, 0.024), Vector3(0.0, 0.34, -0.11), col.lightened(0.16), Vector3(-18, -20, 8), false, met)

func _build_bow() -> void:
	_add_box(Vector3(0.042, 0.32, 0.048), Vector3(0.0, 0.05, -0.05), Color("#8A562C"), Vector3(-10, -25, 0))
	_add_box(Vector3(0.036, 0.16, 0.042), Vector3(0.0, 0.24, -0.01), Color("#6E4220"), Vector3(24, -25, 0))
	_add_box(Vector3(0.036, 0.16, 0.042), Vector3(0.0, -0.14, -0.01), Color("#6E4220"), Vector3(-44, -25, 0))
	_add_box(Vector3(0.012, 0.50, 0.012), Vector3(0.0, 0.05, 0.06), Color("#E6E0D4"), Vector3(-10, -25, 0))

func _build_shield() -> void:
	_add_box(Vector3(0.28, 0.36, 0.042), Vector3(-0.04, 0.0, -0.02), Color("#7A5230"), Vector3(-8, -32, 5))
	_add_box(Vector3(0.31, 0.042, 0.052), Vector3(-0.04, 0.16, -0.02), Color("#C4CEDB"), Vector3(-8, -32, 5), false, 0.55)
	_add_box(Vector3(0.31, 0.042, 0.052), Vector3(-0.04, -0.16, -0.02), Color("#C4CEDB"), Vector3(-8, -32, 5), false, 0.55)
	_add_box(Vector3(0.10, 0.10, 0.064), Vector3(-0.04, 0.0, -0.03), Color("#F2C244"), Vector3(-8, -32, 5), false, 0.65)

func _build_torch(is_prism: bool, is_lantern: bool = false) -> void:
	if is_lantern:
		_add_box(Vector3(0.16, 0.03, 0.16), Vector3(0.0, 0.22, -0.04), Color("#3A404C"), Vector3(-10, -18, 4), false, 0.5)
		_add_box(Vector3(0.16, 0.03, 0.16), Vector3(0.0, 0.00, -0.04), Color("#3A404C"), Vector3(-10, -18, 4), false, 0.5)
		_add_box(Vector3(0.12, 0.19, 0.12), Vector3(0.0, 0.11, -0.04), Color("#FFE278"), Vector3(-10, -18, 4), true)
	else:
		_add_box(Vector3(0.058, 0.34, 0.058), Vector3(0.0, 0.02, 0.0), Color("#7A4F2C"), Vector3(-12, -16, 6))
		var flame_col: Color = Color("#46FFF5") if is_prism else Color("#FFCC44")
		var tip_col: Color = Color("#D8FFFF") if is_prism else Color("#FFF4AA")
		_add_box(Vector3(0.082, 0.10, 0.082), Vector3(0.0, 0.21, -0.03), flame_col, Vector3(-12, -16, 6), true)
		_add_box(Vector3(0.052, 0.07, 0.052), Vector3(0.0, 0.28, -0.04), tip_col, Vector3(-12, -16, 6), true)
	_torch_light = OmniLight3D.new()
	_torch_light.light_color = Color("#48F8EC") if is_prism else Color("#FFBD58")
	_torch_light.light_energy = 2.6 if is_prism else 2.2
	_torch_light.omni_range = 13.0 if is_prism else 10.5
	_torch_light.shadow_enabled = false
	_torch_light.position = Vector3(0.0, 0.26, -0.08)
	model_root.add_child(_torch_light)
	active_light_range = _torch_light.omni_range

func _build_prism_core() -> void:
	_add_box(Vector3(0.16, 0.16, 0.16), Vector3(0.0, 0.06, -0.02), Color("#46FFF4"), Vector3(32, 42, 18), true)
	_add_box(Vector3(0.20, 0.06, 0.20), Vector3(0.0, 0.06, -0.02), Color("#9A4DFF"), Vector3(32, 42, 18), true)
	_torch_light = OmniLight3D.new()
	_torch_light.light_color = Color("#48F8EC")
	_torch_light.light_energy = 2.4
	_torch_light.omni_range = 11.0
	_torch_light.shadow_enabled = false
	_torch_light.position = Vector3(0.0, 0.08, -0.05)
	model_root.add_child(_torch_light)
	active_light_range = _torch_light.omni_range

func _build_prism_staff() -> void:
	_add_box(Vector3(0.042, 0.56, 0.042), Vector3(0.0, 0.0, 0.0), Color("#4E3220"), Vector3(-16, -20, 8))
	_add_box(Vector3(0.088, 0.048, 0.088), Vector3(0.0, 0.24, -0.07), Color("#F4C442"), Vector3(-16, -20, 8), false, 0.72)
	_add_box(Vector3(0.12, 0.14, 0.12), Vector3(0.0, 0.34, -0.10), Color("#46FFF4"), Vector3(24, 38, 18), true)
	_add_box(Vector3(0.15, 0.055, 0.15), Vector3(0.0, 0.34, -0.10), Color("#9A4DFF"), Vector3(24, 38, 18), true)
	_torch_light = OmniLight3D.new()
	_torch_light.light_color = Color("#58F6FF")
	_torch_light.light_energy = 2.6
	_torch_light.omni_range = 12.0
	_torch_light.shadow_enabled = false
	_torch_light.position = Vector3(0.0, 0.36, -0.12)
	model_root.add_child(_torch_light)
	active_light_range = _torch_light.omni_range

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
		_add_box(Vector3(0.21, 0.21, 0.21), Vector3(0.0, 0.0, 0.0), TexFactory.get_item_color(item_id), Vector3(14, -34, 6))

func _build_item_slab(col: Color) -> void:
	_add_box(Vector3(0.18, 0.14, 0.05), Vector3(0.0, 0.02, 0.0), col, Vector3(10, -28, 6))
