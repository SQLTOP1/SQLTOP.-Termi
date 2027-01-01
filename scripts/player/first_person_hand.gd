extends Node3D
class_name FirstPersonHand

var pivot: Node3D = null
var pickaxe_mesh: Node3D = null
var sword_mesh: Node3D = null
var torch_mesh: Node3D = null
var block_mesh: MeshInstance3D = null
var block_mat: StandardMaterial3D = null
var hand_light: OmniLight3D = null
var torch_particles: CPUParticles3D = null

var bob_phase: float = 0.0
var swing_t: float = 0.0
var active_light_range: float = 0.0
var _base_pos := Vector3(0.42, -0.34, -0.58)
var _time: float = 0.0

func _ready() -> void:
	pivot = Node3D.new()
	pivot.position = _base_pos
	add_child(pivot)

	# 1. Pico 3D
	pickaxe_mesh = Node3D.new()
	_add_box(pickaxe_mesh, Vector3(0.05, 0.42, 0.05), Vector3(0.0, 0.05, 0.0), Color("#7A462B"))
	_add_box(pickaxe_mesh, Vector3(0.32, 0.06, 0.06), Vector3(0.0, 0.24, 0.0), Color("#8C9AB0"))
	_add_box(pickaxe_mesh, Vector3(0.06, 0.10, 0.06), Vector3(-0.15, 0.20, 0.0), Color("#6E7B8E"))
	_add_box(pickaxe_mesh, Vector3(0.06, 0.10, 0.06), Vector3(0.15, 0.20, 0.0), Color("#6E7B8E"))
	pickaxe_mesh.rotation_degrees = Vector3(-18.0, -22.0, 8.0)
	pivot.add_child(pickaxe_mesh)

	# 2. Espada 3D
	sword_mesh = Node3D.new()
	_add_box(sword_mesh, Vector3(0.045, 0.16, 0.045), Vector3(0.0, -0.06, 0.0), Color("#6A4024"))
	_add_box(sword_mesh, Vector3(0.18, 0.04, 0.05), Vector3(0.0, 0.03, 0.0), Color("#F4B942"))
	_add_box(sword_mesh, Vector3(0.07, 0.42, 0.03), Vector3(0.0, 0.26, 0.0), Color("#A8B6CC"))
	sword_mesh.rotation_degrees = Vector3(-22.0, -18.0, 10.0)
	pivot.add_child(sword_mesh)

	# 3. Antorcha / Linterna 3D + Partículas + OmniLight3D real
	torch_mesh = Node3D.new()
	_add_box(torch_mesh, Vector3(0.065, 0.36, 0.065), Vector3(0.0, 0.02, 0.0), Color("#7A462B"))
	var flame: MeshInstance3D = _add_box(torch_mesh, Vector3(0.085, 0.10, 0.085), Vector3(0.0, 0.23, 0.0), Color("#F4B942"), true)
	flame.name = "FlameMesh"
	torch_mesh.rotation_degrees = Vector3(-12.0, -10.0, 10.0)
	pivot.add_child(torch_mesh)

	torch_particles = CPUParticles3D.new()
	torch_particles.position = Vector3(0.0, 0.28, 0.0)
	torch_particles.amount = 10
	torch_particles.lifetime = 0.55
	torch_particles.direction = Vector3(0.0, 1.0, 0.0)
	torch_particles.spread = 22.0
	torch_particles.initial_velocity_min = 0.35
	torch_particles.initial_velocity_max = 0.7
	torch_particles.gravity = Vector3(0.0, 0.2, 0.0)
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3(0.025, 0.025, 0.025)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color("#FFD466")
	pmesh.material = pmat
	torch_particles.mesh = pmesh
	torch_mesh.add_child(torch_particles)

	hand_light = OmniLight3D.new()
	hand_light.position = Vector3(0.0, 0.3, -0.1)
	hand_light.shadow_enabled = false
	hand_light.omni_attenuation = 1.35
	pivot.add_child(hand_light)

	# 4. Bloque / Ítem 3D en mano texturizado
	block_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.22, 0.22, 0.22)
	block_mesh.mesh = bm
	block_mat = StandardMaterial3D.new()
	block_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	block_mat.roughness = 0.85
	block_mesh.material_override = block_mat
	block_mesh.rotation_degrees = Vector3(12.0, 28.0, -8.0)
	pivot.add_child(block_mesh)

	set_held_item("pickaxe", 20)

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, col: Color, unshaded: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func set_held_item(kind: String, item_id: int) -> void:
	if pickaxe_mesh == null:
		return
	pickaxe_mesh.visible = (kind == "pickaxe")
	sword_mesh.visible = (kind == "sword")
	torch_mesh.visible = (kind == "torch" or kind == "lantern")
	block_mesh.visible = (kind == "block" or kind == "food" or kind == "prism" or kind == "item")

	if kind == "torch":
		hand_light.visible = true
		hand_light.light_color = Color("#FFAE42")
		hand_light.omni_range = 13.0
		hand_light.light_energy = 2.1
		active_light_range = 13.0
		torch_particles.emitting = true
	elif kind == "lantern" or kind == "prism":
		hand_light.visible = true
		hand_light.light_color = Color("#34E2D8")
		hand_light.omni_range = 15.0 if kind == "lantern" else 11.0
		hand_light.light_energy = 2.2 if kind == "lantern" else 1.7
		active_light_range = hand_light.omni_range
		torch_particles.emitting = (kind == "lantern")
	else:
		hand_light.visible = false
		active_light_range = 0.0
		torch_particles.emitting = false

	if block_mesh.visible:
		block_mat.albedo_texture = TexFactory.get_item_icon(item_id)
		block_mat.albedo_color = Color.WHITE
		if kind == "food" or kind == "item":
			block_mesh.scale = Vector3(0.85, 0.85, 0.25)
			block_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			block_mat.alpha_scissor_threshold = 0.4
		else:
			block_mesh.scale = Vector3.ONE
			block_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED

func trigger_swing() -> void:
	swing_t = 1.0

func update_hand(delta: float, move_speed: float, on_floor: bool) -> void:
	if pivot == null:
		return
	_time += delta
	if on_floor and move_speed > 0.3:
		bob_phase += delta * move_speed * 2.1
	swing_t = maxf(0.0, swing_t - delta * 5.2)

	var bob_x: float = cos(bob_phase) * 0.025
	var bob_y: float = absf(sin(bob_phase)) * 0.032
	var swing_sin: float = sin(swing_t * PI)

	pivot.position = _base_pos + Vector3(bob_x, -bob_y - swing_sin * 0.08, -swing_sin * 0.14)
	pivot.rotation_degrees = Vector3(-swing_sin * 42.0, swing_sin * 16.0, 0.0)

	if hand_light != null and hand_light.visible and active_light_range < 14.0:
		hand_light.light_energy = 2.0 + sin(_time * 11.0) * 0.14 + cos(_time * 17.0) * 0.06
