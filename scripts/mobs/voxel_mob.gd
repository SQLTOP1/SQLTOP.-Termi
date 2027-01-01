extends CharacterBody3D
class_name VoxelMob

enum FSM { IDLE, PATROL, ALERT, CHASE, ATTACK, FLEE, DEAD }

@export var mob_type: String = "deer" # deer, sheep, bird, fox, orange_cat, villager, ashstalker, sylvarok_boss
var world_ref: VoxelWorld = null
var sky_ref: SkyController = null
var player_ref: PlayerController = null
var herd_anchor: Vector3 = Vector3.ZERO
var decorative_mode: bool = false

var hp: float = 50.0
var max_hp: float = 50.0
var move_speed: float = 2.4
var is_hostile: bool = false
var is_ally: bool = false
var is_villager: bool = false

var state: FSM = FSM.IDLE
var _timer: float = 2.0
var _walk_phase: float = 0.0
var _breath_t: float = 0.0
var _hurt_t: float = 0.0
var _aggro_t: float = 0.0
var _atk_cd: float = 0.0
var _atk_anim: float = 0.0
var _blink_t: float = 3.0
var _wander_angle: float = 0.0
var _death_t: float = 0.0
var _cat_alert_cd: float = 0.0

var visual_root: Node3D = null
var head_node: Node3D = null
var tail_node: Node3D = null
var eye_nodes: Array[Node3D] = []
var limbs: Array[Node3D] = []
var body_mats: Array[StandardMaterial3D] = []
var base_colors: Array[Color] = []

var hp_bar_root: Node3D = null
var hp_bar_fill: MeshInstance3D = null
var _hp_bar_hide_t: float = 0.0
var name_tag_lbl: Label3D = null

const GRAVITY := 24.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 2

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	if mob_type == "sylvarok_boss":
		cap.radius = 0.72; cap.height = 3.2
		max_hp = 260.0; move_speed = 2.8; is_hostile = true
		add_to_group("hostile_mob")
	elif mob_type == "ashstalker":
		cap.radius = 0.36; cap.height = 1.85
		max_hp = 90.0; move_speed = 3.6; is_hostile = true
		add_to_group("hostile_mob")
	elif mob_type == "orange_cat":
		cap.radius = 0.28; cap.height = 0.72
		max_hp = 90.0; move_speed = 4.4; is_ally = true
		add_to_group("companion_cat")
	elif mob_type == "villager":
		cap.radius = 0.34; cap.height = 1.82
		max_hp = 100.0; move_speed = 2.0; is_ally = true; is_villager = true
		add_to_group("villager")
	elif mob_type == "bird":
		cap.radius = 0.22; cap.height = 0.55
		max_hp = 24.0; move_speed = 2.2
	elif mob_type == "fox":
		cap.radius = 0.30; cap.height = 0.75
		max_hp = 40.0; move_speed = 3.8
	elif mob_type == "sheep":
		cap.radius = 0.40; cap.height = 1.05
		max_hp = 48.0; move_speed = 1.9
	else:
		cap.radius = 0.42; cap.height = 1.35
		max_hp = 55.0; move_speed = 2.6

	hp = max_hp
	_breath_t = randf_range(0.0, TAU)
	col.shape = cap
	col.position = Vector3(0.0, cap.height * 0.5, 0.0)
	add_child(col)

	visual_root = Node3D.new()
	add_child(visual_root)

	# Sombra de contacto suave bajo el mob
	var shadow := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = cap.radius * 1.1
	cyl.bottom_radius = cap.radius * 1.1
	cyl.height = 0.02
	shadow.mesh = cyl
	shadow.position = Vector3(0.0, 0.02, 0.0)
	var smat := StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.05, 0.06, 0.1, 0.38)
	shadow.material_override = smat
	add_child(shadow)

	_build_hp_bar(cap.height + 0.45)
	if mob_type == "orange_cat":
		_build_name_tag("Tomate", 0.94)

	var glb_path: String = "res://assets/models/%s.glb" % mob_type
	if ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed != null:
			visual_root.add_child(packed.instantiate())
			return

	_build_articulated_voxel_rig()

func _build_hp_bar(y_height: float) -> void:
	hp_bar_root = Node3D.new()
	hp_bar_root.position = Vector3(0.0, y_height, 0.0)
	hp_bar_root.visible = false
	add_child(hp_bar_root)

	var bg := MeshInstance3D.new()
	var bgm := BoxMesh.new()
	bgm.size = Vector3(1.06, 0.12, 0.03)
	bg.mesh = bgm
	var bgmat := StandardMaterial3D.new()
	bgmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bgmat.albedo_color = Color(0.08, 0.09, 0.14, 0.85)
	bgmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg.material_override = bgmat
	hp_bar_root.add_child(bg)

	hp_bar_fill = MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.0, 0.08, 0.04)
	hp_bar_fill.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color("#E84A4A") if is_hostile else Color("#52C46A")
	fmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hp_bar_fill.material_override = fmat
	hp_bar_root.add_child(hp_bar_fill)

func _build_name_tag(txt: String, y_height: float) -> void:
	name_tag_lbl = Label3D.new()
	name_tag_lbl.text = txt
	name_tag_lbl.position = Vector3(0.0, y_height, 0.0)
	name_tag_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_tag_lbl.font_size = 26
	name_tag_lbl.pixel_size = 0.0042
	name_tag_lbl.outline_size = 6
	name_tag_lbl.outline_modulate = Color(0.08, 0.06, 0.04, 0.78)
	name_tag_lbl.modulate = Color(1.0, 0.95, 0.85, 0.72)
	name_tag_lbl.no_depth_test = false
	add_child(name_tag_lbl)

func _part_tex(parent: Node3D, sz: Vector3, pos: Vector3, tex_key: String, top_pivot: bool = false, tint: Color = Color.WHITE, emit_col: Color = Color.BLACK) -> Node3D:
	var piv := Node3D.new()
	piv.position = pos + (Vector3(0.0, sz.y * 0.5, 0.0) if top_pivot else Vector3.ZERO)
	parent.add_child(piv)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = Vector3(0.0, -sz.y * 0.5, 0.0) if top_pivot else Vector3.ZERO
	var mat: StandardMaterial3D = TexFactory.make_mob_mat(tex_key, tint, emit_col != Color.BLACK, emit_col)
	mi.material_override = mat
	piv.add_child(mi)
	body_mats.append(mat)
	base_colors.append(tint)
	return piv

func _eye(parent: Node3D, pos: Vector3, col: Color, emissive: bool = false, cat_slit: bool = false) -> Node3D:
	var e := Node3D.new()
	e.position = pos
	parent.add_child(e)
	# Esclerótica blanca detrás del iris para ojos expresivos
	if not emissive or cat_slit:
		var sc := MeshInstance3D.new()
		var scm := BoxMesh.new()
		scm.size = Vector3(0.095, 0.078, 0.024)
		sc.mesh = scm
		sc.position = Vector3(0.0, 0.0, -0.006)
		var scmat := StandardMaterial3D.new()
		scmat.albedo_color = Color("#F8F6F0")
		sc.material_override = scmat
		e.add_child(sc)

	# Iris principal
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.064, 0.064, 0.036)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	if emissive:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	e.add_child(mi)

	# Pupila oscura + brillo blanco especular (glint) para dar vida y "flow"
	if not emissive or cat_slit:
		var pup := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.022 if cat_slit else 0.034, 0.052 if cat_slit else 0.034, 0.016)
		pup.mesh = pm
		pup.position = Vector3(0.0, 0.0, 0.015)
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color("#0C0E14")
		pup.material_override = pmat
		e.add_child(pup)

		var glint := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.018, 0.018, 0.014)
		glint.mesh = gm
		glint.position = Vector3(0.016, 0.016, 0.020)
		var gmat := StandardMaterial3D.new()
		gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gmat.albedo_color = Color("#FFFFFF")
		glint.material_override = gmat
		e.add_child(glint)

	eye_nodes.append(e)
	return e

func _build_articulated_voxel_rig() -> void:
	match mob_type:
		"deer":
			_part_tex(visual_root, Vector3(0.56, 0.48, 0.94), Vector3(0.0, 0.74, 0.0), "deer_fur")
			_part_tex(visual_root, Vector3(0.28, 0.34, 0.24), Vector3(0.0, 0.98, 0.36), "deer_fur")
			head_node = _part_tex(visual_root, Vector3(0.36, 0.34, 0.44), Vector3(0.0, 1.12, 0.50), "deer_fur")
			_part_tex(head_node, Vector3(0.22, 0.16, 0.20), Vector3(0.0, -0.05, 0.24), "cat_cream")
			_part_tex(head_node, Vector3(0.08, 0.06, 0.06), Vector3(0.0, -0.02, 0.34), "deer_dark")
			_part_tex(head_node, Vector3(0.08, 0.18, 0.06), Vector3(-0.18, 0.16, -0.06), "deer_fur")
			_part_tex(head_node, Vector3(0.08, 0.18, 0.06), Vector3(0.18, 0.16, -0.06), "deer_fur")
			_eye(head_node, Vector3(-0.15, 0.05, 0.21), Color("#1A1C2A"))
			_eye(head_node, Vector3(0.15, 0.05, 0.21), Color("#1A1C2A"))
			_part_tex(head_node, Vector3(0.06, 0.30, 0.06), Vector3(-0.11, 0.28, -0.02), "sheep_wool")
			_part_tex(head_node, Vector3(0.06, 0.30, 0.06), Vector3(0.11, 0.28, -0.02), "sheep_wool")
			tail_node = _part_tex(visual_root, Vector3(0.14, 0.14, 0.22), Vector3(0.0, 0.86, -0.52), "sheep_wool")
			for lx: float in [-0.18, 0.18]:
				for lz: float in [0.30, -0.30]:
					var leg: Node3D = _part_tex(visual_root, Vector3(0.14, 0.56, 0.14), Vector3(lx, 0.28, lz), "deer_fur", true)
					_part_tex(leg, Vector3(0.15, 0.12, 0.15), Vector3(0.0, -0.52, 0.0), "deer_dark") # Pezuña
					limbs.append(leg)
		"sheep":
			_part_tex(visual_root, Vector3(0.72, 0.58, 0.90), Vector3(0.0, 0.58, 0.0), "sheep_wool")
			head_node = _part_tex(visual_root, Vector3(0.36, 0.34, 0.40), Vector3(0.0, 0.78, 0.48), "sheep_face")
			_part_tex(head_node, Vector3(0.40, 0.15, 0.36), Vector3(0.0, 0.18, -0.02), "sheep_wool")
			_part_tex(head_node, Vector3(0.12, 0.10, 0.06), Vector3(-0.21, 0.05, -0.02), "sheep_face")
			_part_tex(head_node, Vector3(0.12, 0.10, 0.06), Vector3(0.21, 0.05, -0.02), "sheep_face")
			_eye(head_node, Vector3(-0.12, 0.03, 0.20), Color("#181A24"))
			_eye(head_node, Vector3(0.12, 0.03, 0.20), Color("#181A24"))
			tail_node = _part_tex(visual_root, Vector3(0.18, 0.16, 0.18), Vector3(0.0, 0.62, -0.49), "sheep_wool")
			for lx: float in [-0.20, 0.20]:
				for lz: float in [0.26, -0.26]:
					var leg: Node3D = _part_tex(visual_root, Vector3(0.15, 0.36, 0.15), Vector3(lx, 0.18, lz), "sheep_face", true)
					_part_tex(leg, Vector3(0.16, 0.09, 0.16), Vector3(0.0, -0.33, 0.0), "deer_dark") # Pezuña
					limbs.append(leg)
		"bird":
			_part_tex(visual_root, Vector3(0.34, 0.28, 0.46), Vector3(0.0, 0.30, 0.0), "bird_feather")
			head_node = _part_tex(visual_root, Vector3(0.24, 0.24, 0.24), Vector3(0.0, 0.48, 0.22), "bird_feather")
			_part_tex(head_node, Vector3(0.10, 0.07, 0.14), Vector3(0.0, -0.02, 0.16), "cat_orange")
			_eye(head_node, Vector3(-0.10, 0.04, 0.11), Color("#14182E"))
			_eye(head_node, Vector3(0.10, 0.04, 0.11), Color("#14182E"))
			tail_node = _part_tex(visual_root, Vector3(0.16, 0.08, 0.24), Vector3(0.0, 0.34, -0.29), "bird_feather")
			limbs.append(_part_tex(visual_root, Vector3(0.06, 0.20, 0.28), Vector3(-0.20, 0.32, 0.0), "bird_feather", true))
			limbs.append(_part_tex(visual_root, Vector3(0.06, 0.20, 0.28), Vector3(0.20, 0.32, 0.0), "bird_feather", true))
			limbs.append(_part_tex(visual_root, Vector3(0.06, 0.18, 0.06), Vector3(-0.08, 0.09, 0.0), "cat_orange", true))
			limbs.append(_part_tex(visual_root, Vector3(0.06, 0.18, 0.06), Vector3(0.08, 0.09, 0.0), "cat_orange", true))
		"fox":
			_part_tex(visual_root, Vector3(0.42, 0.34, 0.74), Vector3(0.0, 0.40, 0.0), "fox_fur")
			head_node = _part_tex(visual_root, Vector3(0.36, 0.28, 0.34), Vector3(0.0, 0.50, 0.42), "fox_fur")
			_part_tex(head_node, Vector3(0.18, 0.12, 0.20), Vector3(0.0, -0.06, 0.22), "fox_cream")
			_part_tex(head_node, Vector3(0.06, 0.05, 0.05), Vector3(0.0, -0.03, 0.32), "deer_dark")
			_part_tex(head_node, Vector3(0.08, 0.16, 0.06), Vector3(-0.13, 0.18, -0.04), "deer_dark")
			_part_tex(head_node, Vector3(0.08, 0.16, 0.06), Vector3(0.13, 0.18, -0.04), "deer_dark")
			_eye(head_node, Vector3(-0.11, 0.03, 0.17), Color("#1A1A22"))
			_eye(head_node, Vector3(0.11, 0.03, 0.17), Color("#1A1A22"))
			tail_node = _part_tex(visual_root, Vector3(0.22, 0.18, 0.48), Vector3(0.0, 0.38, -0.52), "fox_fur")
			_part_tex(tail_node, Vector3(0.20, 0.16, 0.18), Vector3(0.0, 0.0, -0.26), "fox_cream")
			limbs.append(_part_tex(visual_root, Vector3(0.10, 0.28, 0.10), Vector3(-0.13, 0.14, 0.24), "deer_dark", true))
			limbs.append(_part_tex(visual_root, Vector3(0.10, 0.28, 0.10), Vector3(0.13, 0.14, 0.24), "deer_dark", true))
			limbs.append(_part_tex(visual_root, Vector3(0.10, 0.28, 0.10), Vector3(-0.13, 0.14, -0.24), "deer_dark", true))
			limbs.append(_part_tex(visual_root, Vector3(0.10, 0.28, 0.10), Vector3(0.13, 0.14, -0.24), "deer_dark", true))
		"orange_cat":
			_part_tex(visual_root, Vector3(0.36, 0.28, 0.64), Vector3(0.0, 0.34, 0.0), "cat_orange")
			_part_tex(visual_root, Vector3(0.28, 0.16, 0.18), Vector3(0.0, 0.30, 0.28), "cat_cream") # Pecho crema
			head_node = _part_tex(visual_root, Vector3(0.34, 0.28, 0.32), Vector3(0.0, 0.47, 0.37), "cat_orange")
			_part_tex(head_node, Vector3(0.18, 0.11, 0.10), Vector3(0.0, -0.05, 0.17), "cat_cream") # Hocico crema
			_part_tex(head_node, Vector3(0.06, 0.04, 0.04), Vector3(0.0, -0.025, 0.225), "cat_pink") # Nariz rosada
			_part_tex(head_node, Vector3(0.09, 0.13, 0.06), Vector3(-0.12, 0.18, 0.0), "cat_orange")
			_part_tex(head_node, Vector3(0.05, 0.08, 0.03), Vector3(-0.12, 0.17, 0.025), "cat_pink") # Oreja interna
			_part_tex(head_node, Vector3(0.09, 0.13, 0.06), Vector3(0.12, 0.18, 0.0), "cat_orange")
			_part_tex(head_node, Vector3(0.05, 0.08, 0.03), Vector3(0.12, 0.17, 0.025), "cat_pink") # Oreja interna
			_eye(head_node, Vector3(-0.09, 0.035, 0.16), Color("#46C97E"), true, true)
			_eye(head_node, Vector3(0.09, 0.035, 0.16), Color("#46C97E"), true, true)
			tail_node = _part_tex(visual_root, Vector3(0.08, 0.38, 0.08), Vector3(0.0, 0.49, -0.34), "cat_orange")
			tail_node.rotation_degrees.x = -18.0
			_part_tex(tail_node, Vector3(0.085, 0.11, 0.085), Vector3(0.0, 0.17, 0.0), "cat_cream") # Punta blanca cola
			for cx: float in [-0.12, 0.12]:
				for cz: float in [0.22, -0.22]:
					var paw_leg: Node3D = _part_tex(visual_root, Vector3(0.10, 0.24, 0.10), Vector3(cx, 0.12, cz), "cat_orange", true)
					_part_tex(paw_leg, Vector3(0.105, 0.08, 0.115), Vector3(0.0, -0.21, 0.01), "cat_cream") # Patita blanca
					limbs.append(paw_leg)
		"villager":
			# Aldeano pixel-art con túnica, sombrero de paja y nariz
			_part_tex(visual_root, Vector3(0.52, 0.78, 0.34), Vector3(0.0, 0.98, 0.0), "villager_robe")
			head_node = _part_tex(visual_root, Vector3(0.40, 0.44, 0.40), Vector3(0.0, 1.58, 0.0), "villager_skin")
			_part_tex(head_node, Vector3(0.10, 0.14, 0.12), Vector3(0.0, -0.04, 0.23), "villager_skin")
			_part_tex(head_node, Vector3(0.62, 0.08, 0.62), Vector3(0.0, 0.24, 0.0), "villager_hat")
			_part_tex(head_node, Vector3(0.42, 0.14, 0.42), Vector3(0.0, 0.32, 0.0), "villager_hat")
			_eye(head_node, Vector3(-0.10, 0.04, 0.21), Color("#1E4E3D"))
			_eye(head_node, Vector3(0.10, 0.04, 0.21), Color("#1E4E3D"))
			limbs.append(_part_tex(visual_root, Vector3(0.20, 0.60, 0.22), Vector3(-0.14, 0.30, 0.0), "villager_robe", true))
			limbs.append(_part_tex(visual_root, Vector3(0.20, 0.60, 0.22), Vector3(0.14, 0.30, 0.0), "villager_robe", true))
			limbs.append(_part_tex(visual_root, Vector3(0.16, 0.56, 0.18), Vector3(-0.34, 1.02, 0.08), "villager_robe", true))
			limbs.append(_part_tex(visual_root, Vector3(0.16, 0.56, 0.18), Vector3(0.34, 1.02, 0.08), "villager_robe", true))
		"sylvarok_boss":
			_part_tex(visual_root, Vector3(1.25, 1.35, 0.85), Vector3(0.0, 1.75, 0.0), "boss_bark")
			_part_tex(visual_root, Vector3(1.35, 0.34, 0.92), Vector3(0.0, 2.48, 0.0), "boss_moss")
			head_node = _part_tex(visual_root, Vector3(0.74, 0.66, 0.72), Vector3(0.0, 2.86, 0.12), "boss_bark")
			_eye(head_node, Vector3(-0.18, 0.06, 0.37), Color("#FFE055"), true)
			_eye(head_node, Vector3(0.18, 0.06, 0.37), Color("#FFE055"), true)
			limbs.append(_part_tex(visual_root, Vector3(0.36, 1.20, 0.38), Vector3(-0.36, 0.60, 0.0), "boss_bark", true))
			limbs.append(_part_tex(visual_root, Vector3(0.36, 1.20, 0.38), Vector3(0.36, 0.60, 0.0), "boss_bark", true))
			limbs.append(_part_tex(visual_root, Vector3(0.34, 1.35, 0.34), Vector3(-0.82, 1.72, 0.0), "boss_bark", true))
			limbs.append(_part_tex(visual_root, Vector3(0.34, 1.35, 0.34), Vector3(0.82, 1.72, 0.0), "boss_bark", true))
		_: # ashstalker
			_part_tex(visual_root, Vector3(0.56, 0.70, 0.36), Vector3(0.0, 1.08, 0.0), "ash_armor")
			head_node = _part_tex(visual_root, Vector3(0.42, 0.42, 0.42), Vector3(0.0, 1.64, 0.04), "ash_face")
			_eye(head_node, Vector3(-0.11, 0.04, 0.22), Color("#FFB833"), true)
			_eye(head_node, Vector3(0.11, 0.04, 0.22), Color("#FFB833"), true)
			limbs.append(_part_tex(visual_root, Vector3(0.20, 0.74, 0.22), Vector3(-0.16, 0.37, 0.0), "ash_armor", true))
			limbs.append(_part_tex(visual_root, Vector3(0.20, 0.74, 0.22), Vector3(0.16, 0.37, 0.0), "ash_armor", true))
			limbs.append(_part_tex(visual_root, Vector3(0.18, 0.74, 0.18), Vector3(-0.38, 1.04, 0.0), "ash_armor", true))
			limbs.append(_part_tex(visual_root, Vector3(0.18, 0.74, 0.18), Vector3(0.38, 1.04, 0.0), "ash_armor", true))

func take_damage(amt: float, push_dir: Vector3) -> void:
	if state == FSM.DEAD or decorative_mode:
		return
	hp = maxf(0.0, hp - amt)
	_hurt_t = 0.28
	_aggro_t = 12.0
	velocity.x = push_dir.x * 7.6
	velocity.z = push_dir.z * 7.6
	velocity.y = 5.0
	GameState.play_sfx("hit")

	if hp_bar_root != null and hp_bar_fill != null:
		hp_bar_root.visible = true
		_hp_bar_hide_t = 4.5
		var ratio: float = clampf(hp / max_hp, 0.01, 1.0)
		hp_bar_fill.scale.x = ratio

	if not is_hostile and not is_ally:
		state = FSM.FLEE
		_timer = 5.5

	if hp <= 0.0:
		state = FSM.DEAD
		_death_t = 0.65
		collision_layer = 0
		_spawn_death_drops()

func _spawn_death_drops() -> void:
	if world_ref == null:
		return
	var pos: Vector3 = global_position + Vector3(0.0, 0.6, 0.0)
	world_ref.spawn_block_particles(pos, Color(0.82, 0.84, 0.88), 14)
	if mob_type == "sheep":
		world_ref.spawn_drop(23, 2, pos, player_ref) # Carne Cruda
		world_ref.spawn_drop(27, 2, pos + Vector3(0.3, 0.0, 0.0), player_ref) # Lana
	elif mob_type == "deer" or mob_type == "fox":
		world_ref.spawn_drop(23, 2, pos, player_ref) # Carne Cruda
		world_ref.spawn_drop(28, 1, pos + Vector3(-0.3, 0.0, 0.2), player_ref) # Cuero
	elif mob_type == "bird":
		world_ref.spawn_drop(23, 1, pos, player_ref)
	elif mob_type == "ashstalker":
		world_ref.spawn_drop(VoxelWorld.B.PRISM, 2, pos, player_ref)
		world_ref.spawn_drop(30, 2, pos + Vector3(0.25, 0.0, 0.0), player_ref) # Carbón
	elif mob_type == "sylvarok_boss":
		world_ref.spawn_drop(56, 1, pos, player_ref) # Linterna Prisma
		world_ref.spawn_drop(VoxelWorld.B.PRISM, 4, pos + Vector3(0.4, 0.0, 0.0), player_ref)
		world_ref.spawn_drop(48, 2, pos + Vector3(-0.4, 0.0, 0.0), player_ref) # Lingotes Ti
		if player_ref != null and is_instance_valid(player_ref):
			player_ref.emit_signal("notify_corner", "¡Sylvarok derrotado! Recoge tu recompensa")

func _physics_process(delta: float) -> void:
	if state == FSM.DEAD:
		_death_t -= delta
		if visual_root != null:
			visual_root.rotation.z = lerpf(visual_root.rotation.z, PI * 0.5, minf(1.0, delta * 9.0))
		if _death_t <= 0.0:
			queue_free()
		return

	_hurt_t = maxf(0.0, _hurt_t - delta)
	_aggro_t = maxf(0.0, _aggro_t - delta)
	_atk_cd = maxf(0.0, _atk_cd - delta)
	_atk_anim = maxf(0.0, _atk_anim - delta)
	_cat_alert_cd = maxf(0.0, _cat_alert_cd - delta)
	_timer -= delta

	if _hp_bar_hide_t > 0.0:
		_hp_bar_hide_t -= delta
		if _hp_bar_hide_t <= 0.0 and hp_bar_root != null:
			hp_bar_root.visible = false

	# Parpadeo de ojos natural
	_blink_t -= delta
	var blinking: bool = (_blink_t < 0.14)
	if _blink_t <= 0.0:
		_blink_t = randf_range(2.6, 5.4)
	for en: Node3D in eye_nodes:
		en.scale.y = 0.15 if blinking else 1.0

	# Destello rojo al recibir daño
	for i in range(body_mats.size()):
		body_mats[i].albedo_color = Color("#FF4A4A") if _hurt_t > 0.0 else base_colors[i]

	var wish_dir := Vector3.ZERO
	var spd: float = 0.0

	if decorative_mode:
		_tick_wander()
		if state == FSM.PATROL:
			wish_dir = Vector3(sin(_wander_angle), 0.0, cos(_wander_angle))
			spd = move_speed * 0.65
		if herd_anchor != Vector3.ZERO and global_position.distance_to(herd_anchor) > 6.5:
			var back: Vector3 = herd_anchor - global_position
			back.y = 0.0
			wish_dir = back.normalized()
			spd = move_speed * 0.7
	else:
		if player_ref == null or not is_instance_valid(player_ref):
			player_ref = get_tree().get_first_node_in_group("player") as PlayerController
			if player_ref == null:
				return

		var to_p: Vector3 = player_ref.global_position - global_position
		var flat_to_p := Vector3(to_p.x, 0.0, to_p.z)
		var dist: float = flat_to_p.length() + 0.0001
		var is_night: bool = sky_ref.is_night() if sky_ref != null else false
		var light_r: float = player_ref.get_hand_light_range()

		if mob_type == "orange_cat":
			# Sigue al jugador y maúlla si hay un enemigo nocturno cercano
			if dist > 3.2 and dist < 34.0:
				state = FSM.CHASE
				wish_dir = flat_to_p / dist
				spd = minf(move_speed, dist * 1.05)
			elif dist >= 34.0:
				global_position = player_ref.global_position + Vector3(2.2, 0.5, 2.2)
			else:
				state = FSM.IDLE

			if _cat_alert_cd <= 0.0:
				for h_node in get_tree().get_nodes_in_group("hostile_mob"):
					if h_node is VoxelMob:
						var hm := h_node as VoxelMob
						if hm.state != FSM.DEAD and hm.global_position.distance_to(player_ref.global_position) < 15.0:
							_cat_alert_cd = 12.0
							GameState.play_sfx("meow")
							player_ref.emit_signal("notify_corner", "¡Miau! Tomate detectó un enemigo cerca")
							break
		elif is_villager:
			# Aldeano pacífico: camina alrededor de la plaza y mira al jugador si se acerca
			if dist < 4.5:
				state = FSM.IDLE
				var look_yaw: float = atan2(flat_to_p.x, flat_to_p.z)
				visual_root.rotation.y = lerp_angle(visual_root.rotation.y, look_yaw, minf(1.0, delta * 5.0))
			else:
				_tick_wander()
				if state == FSM.PATROL:
					wish_dir = Vector3(sin(_wander_angle), 0.0, cos(_wander_angle))
					spd = move_speed * 0.72
					if herd_anchor != Vector3.ZERO and global_position.distance_to(herd_anchor) > 14.0:
						var back_v: Vector3 = herd_anchor - global_position
						back_v.y = 0.0
						wish_dir = back_v.normalized()
		elif is_hostile and not GameState.creative_mode:
			var feared_by_light: bool = (mob_type == "ashstalker" and light_r > 1.0 and dist < light_r * 0.75)
			var atk_r: float = 3.0 if mob_type == "sylvarok_boss" else 2.2
			var active_aggro: bool = is_night or mob_type == "sylvarok_boss" or _aggro_t > 0.0
			if feared_by_light:
				state = FSM.FLEE
				wish_dir = -flat_to_p / dist
				spd = move_speed * 1.15
			elif dist <= atk_r and active_aggro:
				state = FSM.ATTACK
				if _atk_cd <= 0.0:
					_atk_cd = 1.35
					_atk_anim = 0.35
					player_ref.take_player_damage(18.0 if mob_type == "sylvarok_boss" else 11.0, flat_to_p / dist)
			elif dist < 22.0 and active_aggro:
				state = FSM.CHASE
				wish_dir = flat_to_p / dist
				spd = move_speed
			else:
				_tick_wander()
				if state == FSM.PATROL:
					wish_dir = Vector3(sin(_wander_angle), 0.0, cos(_wander_angle))
					spd = move_speed * 0.55
		else:
			if state == FSM.FLEE:
				wish_dir = -flat_to_p / dist
				spd = move_speed * 1.55
				if _timer <= 0.0:
					state = FSM.IDLE
					_timer = 2.5
			else:
				_tick_wander()
				if state == FSM.PATROL:
					wish_dir = Vector3(sin(_wander_angle), 0.0, cos(_wander_angle))
					spd = move_speed * 0.72
					if herd_anchor != Vector3.ZERO and global_position.distance_to(herd_anchor) > 12.0:
						var to_herd: Vector3 = herd_anchor - global_position
						to_herd.y = 0.0
						wish_dir = (wish_dir + to_herd.normalized()).normalized()

	if decorative_mode:
		global_position.x += wish_dir.x * spd * delta
		global_position.z += wish_dir.z * spd * delta
		if world_ref != null:
			global_position.y = lerpf(global_position.y, world_ref.get_ground_y(global_position.x, global_position.z), minf(1.0, delta * 10.0))
	else:
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		# Flotación en agua
		if global_position.y < float(VoxelWorld.WATER_LEVEL) + 0.35:
			velocity.y = lerpf(velocity.y, 2.2, minf(1.0, delta * 5.0))
		velocity.x = lerpf(velocity.x, wish_dir.x * spd, minf(1.0, 9.0 * delta))
		velocity.z = lerpf(velocity.z, wish_dir.z * spd, minf(1.0, 9.0 * delta))
		move_and_slide()
		if is_on_floor() and is_on_wall() and wish_dir.length() > 0.2:
			velocity.y = 7.4
			_wander_angle += 1.2

	_breath_t += delta * (2.6 if mob_type == "orange_cat" else 2.1)
	var hspd: float = (wish_dir * spd).length() if decorative_mode else Vector2(velocity.x, velocity.z).length()
	var is_moving: bool = hspd > 0.18
	if is_moving:
		_walk_phase += delta * hspd * 3.3
		var target_yaw: float = atan2(wish_dir.x if decorative_mode else velocity.x, wish_dir.z if decorative_mode else velocity.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, minf(1.0, delta * 7.5))

	# Respiración sutil en reposo + rebote y balanceo orgánico al caminar
	var breath: float = sin(_breath_t) * 0.022
	visual_root.scale = Vector3(1.0 - breath * 0.45, 1.0 + breath, 1.0 - breath * 0.45)
	var target_bob_y: float = absf(sin(_walk_phase)) * (0.045 if mob_type != "bird" else 0.075) if is_moving else 0.0
	var target_roll: float = sin(_walk_phase) * 0.042 if is_moving else 0.0
	visual_root.position.y = lerpf(visual_root.position.y, target_bob_y, minf(1.0, delta * 14.0))
	visual_root.rotation.z = lerpf(visual_root.rotation.z, target_roll, minf(1.0, delta * 10.0))

	# Ciclo de caminata fluido (paso diagonal natural en cuadrúpedos)
	var swing_amp: float = 0.62 if is_moving else 0.0
	var target_swing: float = sin(_walk_phase) * swing_amp
	for i in range(limbs.size()):
		var sign_f: float = 1.0 if (i % 2 == 0) else -1.0
		if mob_type == "fox" and (i == 0 or i == 3):
			sign_f = 1.0
		elif mob_type == "fox":
			sign_f = -1.0
		var atk_boost: float = -sin(_atk_anim * PI * 2.8) * 1.1 if (_atk_anim > 0.0 and i >= 2) else 0.0
		if mob_type == "bird" and i < 2:
			# Aleteo suave de alas
			var wing_flap: float = absf(sin(_walk_phase * 1.6)) * 0.48 if is_moving else sin(_breath_t) * 0.06
			limbs[i].rotation.z = lerpf(limbs[i].rotation.z, wing_flap * (1.0 if i == 0 else -1.0), minf(1.0, delta * 12.0))
		else:
			limbs[i].rotation.x = lerpf(limbs[i].rotation.x, target_swing * sign_f + atk_boost, minf(1.0, delta * 14.0))

	if name_tag_lbl != null:
		if decorative_mode:
			name_tag_lbl.visible = true
			name_tag_lbl.modulate.a = 0.74
			name_tag_lbl.position.y = 0.94 + sin(_breath_t * 0.9) * 0.025
		elif player_ref != null and is_instance_valid(player_ref):
			var d_tag: float = global_position.distance_to(player_ref.global_position)
			var alpha: float = clampf((9.5 - d_tag) / 3.0, 0.0, 1.0) * 0.74
			name_tag_lbl.visible = alpha > 0.02
			name_tag_lbl.modulate.a = alpha
			name_tag_lbl.position.y = 0.94 + sin(_breath_t * 0.9) * 0.02

	if tail_node != null:
		var tail_phase: float = _walk_phase * 1.35 + _breath_t * 1.1 + float(get_instance_id() % 10)
		if mob_type == "orange_cat":
			tail_node.rotation.z = sin(tail_phase) * 0.28
			tail_node.rotation.x = -0.32 + cos(tail_phase * 0.7) * 0.10
		else:
			tail_node.rotation.y = sin(tail_phase) * 0.34

	if head_node != null:
		var walk_bob_p: float = sin(_walk_phase * 2.0) * 0.07 if is_moving else 0.0
		var graze_pitch: float = 0.26 if (state == FSM.IDLE and not is_hostile and not is_villager and mob_type != "orange_cat") else 0.0
		head_node.rotation.x = lerpf(head_node.rotation.x, graze_pitch + walk_bob_p, minf(1.0, delta * 6.0))
		var target_hy: float = sin(_breath_t * 0.65) * 0.26 if state == FSM.IDLE else 0.0
		var target_hz: float = sin(_breath_t * 0.45) * 0.09 if (state == FSM.IDLE and mob_type == "orange_cat") else 0.0
		head_node.rotation.y = lerpf(head_node.rotation.y, target_hy, minf(1.0, delta * 5.0))
		head_node.rotation.z = lerpf(head_node.rotation.z, target_hz, minf(1.0, delta * 5.0))

func _tick_wander() -> void:
	if _timer <= 0.0:
		state = FSM.PATROL if state == FSM.IDLE else FSM.IDLE
		_timer = randf_range(2.2, 4.8)
		_wander_angle = randf_range(0.0, TAU)
