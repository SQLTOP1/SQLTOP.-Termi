extends CharacterBody3D
class_name VoxelMob

enum FSM { IDLE, PATROL, ALERT, CHASE, ATTACK, FLEE, DEAD }

@export var mob_type: String = "deer" # deer, sheep, cow, pig, chicken, bird, fox, orange_cat, villager, ashstalker, skeleton, sylvarok_boss
var world_ref: VoxelWorld = null
var sky_ref: SkyController = null
var player_ref: PlayerController = null
var herd_anchor: Vector3 = Vector3.ZERO
var decorative_mode: bool = false

var hp: float = 50.0
var max_hp: float = 50.0
var move_speed: float = 2.4
var is_hostile: bool = false
var is_territorial: bool = false
var is_ally: bool = false
var is_villager: bool = false
var _ore_variant: String = "cu"
var _quartz_orbit: Node3D = null
var _cat_gift_cd: float = 105.0
var _cat_forage_t: float = 0.0
var _cat_forage_dir: Vector3 = Vector3.ZERO
var _cat_gift_ready: bool = false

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
var _cat_ore_cd: float = 0.0
var _cat_pickup_t: float = 0.0
var is_sitting: bool = false
var alert_lbl: Label3D = null
var _alert_hide_t: float = 0.0
var _telegraph_t: float = 0.0
var _core_mats: Array[StandardMaterial3D] = []
var boss_phase: int = 1
var _proj_cd: float = 2.8

func is_tvelkron() -> bool:
	return mob_type == "tvelkron_boss" or mob_type == "sylvarok_boss"

var visual_root: Node3D = null
var head_node: Node3D = null
var tail_node: Node3D = null
var eye_nodes: Array[Node3D] = []
var ear_nodes: Array[Node3D] = []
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
	if mob_type == "prism_guardian":
		cap.radius = 0.82; cap.height = 3.5
		max_hp = 360.0; move_speed = 3.1; is_hostile = true
		add_to_group("hostile_mob")
		add_to_group("boss_mob")
	elif mob_type == "tvelkron_boss" or mob_type == "sylvarok_boss":
		cap.radius = 0.74; cap.height = 3.25
		max_hp = 280.0; move_speed = 2.85; is_hostile = true
		add_to_group("hostile_mob")
		add_to_group("boss_mob")
	elif mob_type == "sporeling":
		cap.radius = 0.38; cap.height = 0.92
		max_hp = 48.0; move_speed = 3.0; is_hostile = true; is_territorial = true
		add_to_group("hostile_mob")
	elif mob_type == "oreback":
		cap.radius = 0.48; cap.height = 0.86
		max_hp = 78.0; move_speed = 2.5; is_hostile = true; is_territorial = true
		_ore_variant = "fe" if randf() < 0.45 else "cu"
		add_to_group("hostile_mob")
	elif mob_type == "umbrax":
		cap.radius = 0.35; cap.height = 2.02
		max_hp = 88.0; move_speed = 3.9; is_hostile = true
		add_to_group("hostile_mob")
	elif mob_type == "quartz_sentinel":
		cap.radius = 0.42; cap.height = 1.85
		max_hp = 76.0; move_speed = 3.2; is_hostile = true
		add_to_group("hostile_mob")
	elif mob_type == "cinderkin":
		cap.radius = 0.62; cap.height = 2.35
		max_hp = 165.0; move_speed = 2.15; is_hostile = true
		add_to_group("hostile_mob")
	elif mob_type == "orange_cat":
		cap.radius = 0.28; cap.height = 0.72
		max_hp = 90.0; move_speed = 4.4; is_ally = true
		add_to_group("companion_cat")
	elif mob_type == "villager":
		cap.radius = 0.34; cap.height = 1.82
		max_hp = 100.0; move_speed = 2.0; is_ally = true; is_villager = true
		add_to_group("villager")
	elif mob_type == "chicken" or mob_type == "bird":
		cap.radius = 0.24; cap.height = 0.62
		max_hp = 24.0; move_speed = 2.3
		add_to_group("passive_mob")
	elif mob_type == "pig":
		cap.radius = 0.36; cap.height = 0.90
		max_hp = 44.0; move_speed = 2.2
		add_to_group("passive_mob")
	elif mob_type == "cow":
		cap.radius = 0.46; cap.height = 1.38
		max_hp = 60.0; move_speed = 2.0
		add_to_group("passive_mob")
	elif mob_type == "fox":
		cap.radius = 0.30; cap.height = 0.75
		max_hp = 40.0; move_speed = 3.8
		add_to_group("passive_mob")
	elif mob_type == "sheep":
		cap.radius = 0.40; cap.height = 1.05
		max_hp = 48.0; move_speed = 1.9
		add_to_group("passive_mob")
	else: # deer
		cap.radius = 0.42; cap.height = 1.35
		max_hp = 55.0; move_speed = 2.6
		add_to_group("passive_mob")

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
		_cat_gift_cd = randf_range(90.0, 150.0)
		if not decorative_mode:
			_build_name_tag("Tomate", 0.66)
			_build_alert_lbl(0.88)

	var glb_path: String = "res://assets/models/%s.glb" % mob_type
	if ResourceLoader.exists(glb_path):
		var packed: PackedScene = load(glb_path) as PackedScene
		if packed != null:
			visual_root.add_child(packed.instantiate())
			return

	_build_articulated_voxel_rig()

func _build_hp_bar(y_height: float) -> void:
	hp_bar_root = Node3D.new()
	hp_bar_root.position = Vector3(0.0, y_height, 0.0)
	hp_bar_root.visible = is_hostile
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
	name_tag_lbl.font_size = 24
	name_tag_lbl.pixel_size = 0.0028
	name_tag_lbl.outline_size = 6
	name_tag_lbl.outline_modulate = Color(0.08, 0.06, 0.04, 0.78)
	name_tag_lbl.modulate = Color(1.0, 0.95, 0.85, 0.76)
	name_tag_lbl.no_depth_test = false
	add_child(name_tag_lbl)

func _build_alert_lbl(y_height: float) -> void:
	alert_lbl = Label3D.new()
	alert_lbl.text = "!"
	alert_lbl.position = Vector3(0.0, y_height, 0.0)
	alert_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	alert_lbl.font_size = 34
	alert_lbl.pixel_size = 0.0034
	alert_lbl.outline_size = 8
	alert_lbl.outline_modulate = Color(0.06, 0.06, 0.10, 0.95)
	alert_lbl.visible = false
	add_child(alert_lbl)

func show_cat_alert(sym: String, col: Color, dur: float = 3.2) -> void:
	if alert_lbl == null:
		return
	alert_lbl.text = sym
	alert_lbl.modulate = col
	alert_lbl.visible = true
	_alert_hide_t = dur

func toggle_sit() -> bool:
	is_sitting = not is_sitting
	if name_tag_lbl != null:
		name_tag_lbl.text = "Tomate (Sentado)" if is_sitting else "Tomate"
	GameState.play_sfx("meow")
	return is_sitting

func set_sitting(val: bool) -> void:
	is_sitting = val
	if name_tag_lbl != null:
		name_tag_lbl.text = "Tomate (Sentado)" if is_sitting else "Tomate"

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

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.068, 0.064, 0.036)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	if emissive:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	e.add_child(mi)

	if not emissive or cat_slit:
		var pup := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.024 if cat_slit else 0.034, 0.052 if cat_slit else 0.034, 0.016)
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
					_part_tex(leg, Vector3(0.15, 0.12, 0.15), Vector3(0.0, -0.52, 0.0), "deer_dark")
					limbs.append(leg)
		"cow":
			_part_tex(visual_root, Vector3(0.74, 0.62, 1.06), Vector3(0.0, 0.78, 0.0), "cow_hide")
			_part_tex(visual_root, Vector3(0.28, 0.16, 0.30), Vector3(0.0, 0.44, -0.14), "cat_pink") # Ubre
			head_node = _part_tex(visual_root, Vector3(0.46, 0.42, 0.42), Vector3(0.0, 0.96, 0.62), "cow_face")
			_part_tex(head_node, Vector3(0.38, 0.20, 0.16), Vector3(0.0, -0.09, 0.22), "cow_snout")
			_part_tex(head_node, Vector3(0.08, 0.16, 0.08), Vector3(-0.22, 0.22, -0.04), "sheep_wool") # Cuerno izq
			_part_tex(head_node, Vector3(0.08, 0.16, 0.08), Vector3(0.22, 0.22, -0.04), "sheep_wool") # Cuerno der
			_eye(head_node, Vector3(-0.16, 0.06, 0.21), Color("#1A1A22"))
			_eye(head_node, Vector3(0.16, 0.06, 0.21), Color("#1A1A22"))
			tail_node = _part_tex(visual_root, Vector3(0.08, 0.38, 0.08), Vector3(0.0, 0.74, -0.56), "deer_dark")
			for lx: float in [-0.24, 0.24]:
				for lz: float in [0.34, -0.34]:
					var cleg: Node3D = _part_tex(visual_root, Vector3(0.18, 0.52, 0.18), Vector3(lx, 0.26, lz), "cow_hide", true)
					_part_tex(cleg, Vector3(0.19, 0.10, 0.19), Vector3(0.0, -0.48, 0.0), "deer_dark")
					limbs.append(cleg)
		"pig":
			_part_tex(visual_root, Vector3(0.58, 0.46, 0.84), Vector3(0.0, 0.50, 0.0), "pig_skin")
			head_node = _part_tex(visual_root, Vector3(0.42, 0.38, 0.40), Vector3(0.0, 0.60, 0.48), "pig_skin")
			_part_tex(head_node, Vector3(0.24, 0.16, 0.12), Vector3(0.0, -0.05, 0.23), "pig_snout")
			_part_tex(head_node, Vector3(0.10, 0.12, 0.06), Vector3(-0.18, 0.16, 0.0), "pig_skin")
			_part_tex(head_node, Vector3(0.10, 0.12, 0.06), Vector3(0.18, 0.16, 0.0), "pig_skin")
			_eye(head_node, Vector3(-0.13, 0.04, 0.20), Color("#181A22"))
			_eye(head_node, Vector3(0.13, 0.04, 0.20), Color("#181A22"))
			tail_node = _part_tex(visual_root, Vector3(0.10, 0.10, 0.14), Vector3(0.0, 0.56, -0.46), "pig_snout")
			for lx: float in [-0.18, 0.18]:
				for lz: float in [0.26, -0.26]:
					limbs.append(_part_tex(visual_root, Vector3(0.16, 0.30, 0.16), Vector3(lx, 0.15, lz), "pig_skin", true))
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
					_part_tex(leg, Vector3(0.16, 0.09, 0.16), Vector3(0.0, -0.33, 0.0), "deer_dark")
					limbs.append(leg)
		"chicken":
			_part_tex(visual_root, Vector3(0.36, 0.30, 0.48), Vector3(0.0, 0.34, 0.0), "chicken_feather")
			head_node = _part_tex(visual_root, Vector3(0.24, 0.26, 0.24), Vector3(0.0, 0.54, 0.24), "chicken_feather")
			_part_tex(head_node, Vector3(0.06, 0.10, 0.14), Vector3(0.0, 0.16, 0.02), "chicken_comb") # Cresta roja
			_part_tex(head_node, Vector3(0.08, 0.08, 0.06), Vector3(0.0, -0.09, 0.13), "chicken_comb") # Barbilla
			_part_tex(head_node, Vector3(0.10, 0.07, 0.14), Vector3(0.0, -0.01, 0.16), "cat_orange") # Pico
			_eye(head_node, Vector3(-0.10, 0.04, 0.11), Color("#14182E"))
			_eye(head_node, Vector3(0.10, 0.04, 0.11), Color("#14182E"))
			tail_node = _part_tex(visual_root, Vector3(0.16, 0.16, 0.18), Vector3(0.0, 0.44, -0.28), "chicken_feather")
			limbs.append(_part_tex(visual_root, Vector3(0.06, 0.22, 0.30), Vector3(-0.21, 0.36, 0.0), "chicken_feather", true))
			limbs.append(_part_tex(visual_root, Vector3(0.06, 0.22, 0.30), Vector3(0.21, 0.36, 0.0), "chicken_feather", true))
			limbs.append(_part_tex(visual_root, Vector3(0.06, 0.20, 0.06), Vector3(-0.09, 0.10, 0.0), "cat_orange", true))
			limbs.append(_part_tex(visual_root, Vector3(0.06, 0.20, 0.06), Vector3(0.09, 0.10, 0.0), "cat_orange", true))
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
			# Tomate: piel naranja atigrada cálida limpia sin tinte azulado ni deformaciones UV
			var warm_emit := Color(0.20, 0.11, 0.04)
			var cream_emit := Color(0.16, 0.14, 0.11)
			_part_tex(visual_root, Vector3(0.36, 0.28, 0.62), Vector3(0.0, 0.34, 0.0), "cat_orange", false, Color.WHITE, warm_emit)
			_part_tex(visual_root, Vector3(0.28, 0.18, 0.20), Vector3(0.0, 0.29, 0.26), "cat_cream", false, Color.WHITE, cream_emit)
			head_node = _part_tex(visual_root, Vector3(0.36, 0.30, 0.34), Vector3(0.0, 0.48, 0.38), "cat_head", false, Color.WHITE, warm_emit)
			_part_tex(head_node, Vector3(0.20, 0.11, 0.11), Vector3(0.0, -0.06, 0.18), "cat_cream", false, Color.WHITE, cream_emit)
			_part_tex(head_node, Vector3(0.06, 0.045, 0.045), Vector3(0.0, -0.025, 0.235), "cat_pink", false, Color.WHITE, cream_emit)
			var ear_l: Node3D = _part_tex(head_node, Vector3(0.095, 0.13, 0.07), Vector3(-0.125, 0.19, 0.0), "cat_orange", false, Color.WHITE, warm_emit)
			_part_tex(ear_l, Vector3(0.055, 0.08, 0.03), Vector3(0.0, -0.01, 0.028), "cat_pink", false, Color.WHITE, cream_emit)
			ear_nodes.append(ear_l)
			var ear_r: Node3D = _part_tex(head_node, Vector3(0.095, 0.13, 0.07), Vector3(0.125, 0.19, 0.0), "cat_orange", false, Color.WHITE, warm_emit)
			_part_tex(ear_r, Vector3(0.055, 0.08, 0.03), Vector3(0.0, -0.01, 0.028), "cat_pink", false, Color.WHITE, cream_emit)
			ear_nodes.append(ear_r)
			_eye(head_node, Vector3(-0.095, 0.035, 0.172), Color("#F6C945"), true, true)
			_eye(head_node, Vector3(0.095, 0.035, 0.172), Color("#F6C945"), true, true)
			tail_node = _part_tex(visual_root, Vector3(0.085, 0.40, 0.085), Vector3(0.0, 0.49, -0.33), "cat_orange", false, Color.WHITE, warm_emit)
			tail_node.rotation_degrees.x = -18.0
			_part_tex(tail_node, Vector3(0.09, 0.12, 0.09), Vector3(0.0, 0.18, 0.0), "cat_cream", false, Color.WHITE, cream_emit)
			for cx: float in [-0.12, 0.12]:
				for cz: float in [0.21, -0.21]:
					var paw_leg: Node3D = _part_tex(visual_root, Vector3(0.10, 0.24, 0.10), Vector3(cx, 0.12, cz), "cat_orange", true, Color.WHITE, warm_emit)
					_part_tex(paw_leg, Vector3(0.108, 0.085, 0.118), Vector3(0.0, -0.21, 0.01), "cat_cream", false, Color.WHITE, cream_emit)
					limbs.append(paw_leg)
		"villager":
			# Aldeano Mercader/Aventurero RPG estilo Hytale: túnica con cinturón, hebilla dorada, mochila/capa y sombrero con pluma
			_part_tex(visual_root, Vector3(0.50, 0.72, 0.32), Vector3(0.0, 0.96, 0.0), "villager_robe")
			_part_tex(visual_root, Vector3(0.53, 0.11, 0.35), Vector3(0.0, 0.72, 0.0), "deer_dark") # Cinturón de cuero
			_part_tex(visual_root, Vector3(0.13, 0.11, 0.06), Vector3(0.0, 0.72, 0.17), "cat_orange", false, Color("#FFD454")) # Hebilla dorada
			_part_tex(visual_root, Vector3(0.46, 0.18, 0.36), Vector3(0.0, 1.24, 0.0), "villager_hat", false, Color("#4D8C7A")) # Cuello/capa corta
			_part_tex(visual_root, Vector3(0.38, 0.44, 0.20), Vector3(0.0, 1.00, -0.24), "deer_fur") # Mochila de viaje
			_part_tex(visual_root, Vector3(0.40, 0.14, 0.16), Vector3(0.0, 1.24, -0.24), "sheep_wool", false, Color("#E6C68C")) # Petate enrollado
			head_node = _part_tex(visual_root, Vector3(0.38, 0.40, 0.38), Vector3(0.0, 1.54, 0.0), "villager_skin")
			_part_tex(head_node, Vector3(0.09, 0.11, 0.10), Vector3(0.0, -0.04, 0.21), "villager_skin")
			_part_tex(head_node, Vector3(0.64, 0.07, 0.64), Vector3(0.0, 0.22, 0.0), "villager_hat") # Ala del sombrero
			_part_tex(head_node, Vector3(0.42, 0.17, 0.42), Vector3(0.0, 0.32, 0.0), "villager_hat") # Copa
			_part_tex(head_node, Vector3(0.44, 0.06, 0.44), Vector3(0.0, 0.26, 0.0), "chicken_comb", false, Color("#D6483E")) # Cinta roja
			var plume: Node3D = _part_tex(head_node, Vector3(0.06, 0.22, 0.08), Vector3(0.22, 0.38, -0.04), "cat_orange", false, Color("#FFE26A"))
			plume.rotation_degrees = Vector3(-12.0, 0.0, -24.0)
			_eye(head_node, Vector3(-0.095, 0.04, 0.195), Color("#1E4E3D"))
			_eye(head_node, Vector3(0.095, 0.04, 0.195), Color("#1E4E3D"))
			for vlx: float in [-0.14, 0.14]:
				var vleg: Node3D = _part_tex(visual_root, Vector3(0.18, 0.58, 0.20), Vector3(vlx, 0.29, 0.0), "villager_robe", true)
				_part_tex(vleg, Vector3(0.20, 0.16, 0.24), Vector3(0.0, -0.52, 0.02), "deer_dark") # Botas de viaje
				limbs.append(vleg)
			for vax: float in [-0.34, 0.34]:
				var varm: Node3D = _part_tex(visual_root, Vector3(0.15, 0.54, 0.17), Vector3(vax, 1.02, 0.02), "villager_robe", true)
				_part_tex(varm, Vector3(0.14, 0.13, 0.14), Vector3(0.0, -0.50, 0.0), "villager_skin") # Manos
				limbs.append(varm)
		"prism_guardian":
			# Guardián de Prisma: gólem cristalino blindado con núcleo luminoso
			var dark_emit := Color(0.08, 0.12, 0.22)
			var prism_emit := Color(0.28, 0.95, 0.92)
			var vio_emit := Color(0.55, 0.26, 0.95)
			_part_tex(visual_root, Vector3(1.42, 1.48, 0.96), Vector3(0.0, 1.92, 0.0), "ash_armor", false, Color("#242A3C"), dark_emit)
			var core_p: Node3D = _part_tex(visual_root, Vector3(0.62, 0.62, 1.04), Vector3(0.0, 1.98, 0.0), "ash_armor", false, Color("#46FFF4"), prism_emit)
			if not body_mats.is_empty():
				_core_mats.append(body_mats[body_mats.size() - 1])
			_part_tex(visual_root, Vector3(1.56, 0.34, 1.02), Vector3(0.0, 2.72, 0.0), "ash_armor", false, Color("#6C3CE8"), vio_emit)
			head_node = _part_tex(visual_root, Vector3(0.84, 0.78, 0.84), Vector3(0.0, 3.16, 0.08), "ash_armor", false, Color("#283044"), dark_emit)
			_part_tex(head_node, Vector3(0.22, 0.42, 0.22), Vector3(0.0, 0.52, 0.0), "ash_armor", false, Color("#56FFF5"), prism_emit)
			if not body_mats.is_empty():
				_core_mats.append(body_mats[body_mats.size() - 1])
			_eye(head_node, Vector3(-0.22, 0.06, 0.43), Color("#56FFF5"), true)
			_eye(head_node, Vector3(0.22, 0.06, 0.43), Color("#56FFF5"), true)
			limbs.append(_part_tex(visual_root, Vector3(0.42, 1.24, 0.44), Vector3(-0.42, 0.62, 0.0), "ash_armor", true, Color("#242A3C"), dark_emit))
			limbs.append(_part_tex(visual_root, Vector3(0.42, 1.24, 0.44), Vector3(0.42, 0.62, 0.0), "ash_armor", true, Color("#242A3C"), dark_emit))
			limbs.append(_part_tex(visual_root, Vector3(0.40, 1.48, 0.42), Vector3(-0.94, 1.88, 0.0), "ash_armor", true, Color("#343E58"), dark_emit))
			limbs.append(_part_tex(visual_root, Vector3(0.40, 1.48, 0.42), Vector3(0.94, 1.88, 0.0), "ash_armor", true, Color("#343E58"), dark_emit))
		"tvelkron_boss", "sylvarok_boss":
			var boss_emit := Color(0.10, 0.18, 0.12)
			_part_tex(visual_root, Vector3(1.25, 1.35, 0.85), Vector3(0.0, 1.75, 0.0), "boss_bark", false, Color.WHITE, boss_emit)
			if not body_mats.is_empty():
				_core_mats.append(body_mats[body_mats.size() - 1])
			_part_tex(visual_root, Vector3(1.35, 0.34, 0.92), Vector3(0.0, 2.48, 0.0), "boss_moss", false, Color.WHITE, boss_emit)
			head_node = _part_tex(visual_root, Vector3(0.74, 0.66, 0.72), Vector3(0.0, 2.86, 0.12), "boss_bark", false, Color.WHITE, boss_emit)
			_eye(head_node, Vector3(-0.18, 0.06, 0.37), Color("#FFE055"), true)
			_eye(head_node, Vector3(0.18, 0.06, 0.37), Color("#FFE055"), true)
			limbs.append(_part_tex(visual_root, Vector3(0.36, 1.20, 0.38), Vector3(-0.36, 0.60, 0.0), "boss_bark", true, Color.WHITE, boss_emit))
			limbs.append(_part_tex(visual_root, Vector3(0.36, 1.20, 0.38), Vector3(0.36, 0.60, 0.0), "boss_bark", true, Color.WHITE, boss_emit))
			limbs.append(_part_tex(visual_root, Vector3(0.34, 1.35, 0.34), Vector3(-0.82, 1.72, 0.0), "boss_bark", true, Color.WHITE, boss_emit))
			limbs.append(_part_tex(visual_root, Vector3(0.34, 1.35, 0.34), Vector3(0.82, 1.72, 0.0), "boss_bark", true, Color.WHITE, boss_emit))
		"sporeling":
			# 1) Esporín (Sporeling): hongo-slime saltarín de pradera/bosque
			var sp_emit := Color(0.08, 0.18, 0.16)
			_part_tex(visual_root, Vector3(0.56, 0.44, 0.56), Vector3(0.0, 0.24, 0.0), "sporeling_body", false, Color.WHITE, sp_emit)
			head_node = _part_tex(visual_root, Vector3(0.84, 0.34, 0.84), Vector3(0.0, 0.62, 0.0), "sporeling_cap", false, Color.WHITE, Color(0.18, 0.08, 0.20))
			_part_tex(head_node, Vector3(0.54, 0.16, 0.54), Vector3(0.0, 0.22, 0.0), "sporeling_cap", false, Color.WHITE, Color(0.22, 0.10, 0.24))
			_eye(visual_root, Vector3(-0.14, 0.30, 0.29), Color("#262238"))
			_eye(visual_root, Vector3(0.14, 0.30, 0.29), Color("#262238"))
		"oreback":
			# 2) Escarabajo de Mena (Oreback): caparazón mineral de cobre o hierro
			var shell_tex: String = "oreback_shell_fe" if _ore_variant == "fe" else "oreback_shell_cu"
			_part_tex(visual_root, Vector3(0.76, 0.42, 0.96), Vector3(0.0, 0.38, 0.0), shell_tex)
			_part_tex(visual_root, Vector3(0.58, 0.22, 0.72), Vector3(0.0, 0.66, -0.04), shell_tex)
			head_node = _part_tex(visual_root, Vector3(0.42, 0.30, 0.32), Vector3(0.0, 0.30, 0.58), "deer_dark")
			_part_tex(head_node, Vector3(0.08, 0.10, 0.24), Vector3(-0.16, -0.04, 0.22), shell_tex)
			_part_tex(head_node, Vector3(0.08, 0.10, 0.24), Vector3(0.16, -0.04, 0.22), shell_tex)
			_eye(head_node, Vector3(-0.12, 0.04, 0.17), Color("#FFB833"), true)
			_eye(head_node, Vector3(0.12, 0.04, 0.17), Color("#FFB833"), true)
			for ox: float in [-0.40, 0.40]:
				for oz: float in [0.28, -0.28]:
					limbs.append(_part_tex(visual_root, Vector3(0.14, 0.24, 0.14), Vector3(ox, 0.12, oz), "deer_dark", true))
		"quartz_sentinel":
			# 4) Centinela de Cuarzo: núcleo flotante con cristales orbitando
			var q_emit := Color(0.28, 0.85, 0.96)
			head_node = _part_tex(visual_root, Vector3(0.44, 0.68, 0.44), Vector3(0.0, 1.35, 0.0), "quartz_crystal", false, Color.WHITE, q_emit)
			_eye(head_node, Vector3(0.0, 0.04, 0.24), Color("#FF66F4"), true)
			_quartz_orbit = Node3D.new()
			_quartz_orbit.position = Vector3(0.0, 1.32, 0.0)
			visual_root.add_child(_quartz_orbit)
			for qi in range(4):
				var qa: float = float(qi) * PI * 0.5
				var shard: Node3D = _part_tex(_quartz_orbit, Vector3(0.16, 0.46, 0.16), Vector3(cos(qa) * 0.56, 0.0, sin(qa) * 0.56), "quartz_crystal", false, Color("#D8F8FF"), Color(0.46, 0.26, 0.96))
				shard.rotation_degrees = Vector3(14.0, 0.0, 18.0)
		"cinderkin":
			# 5) Gólem de Escoria (Cinderkin): tanque lento de roca volcánica con magma vivo
			var mag_emit := Color(0.55, 0.18, 0.04)
			_part_tex(visual_root, Vector3(1.12, 1.10, 0.78), Vector3(0.0, 1.38, 0.0), "cinderkin_rock", false, Color.WHITE, mag_emit)
			_part_tex(visual_root, Vector3(0.44, 0.44, 0.84), Vector3(0.0, 1.42, 0.0), "cinderkin_rock", false, Color("#FF7C24"), Color(0.95, 0.35, 0.06))
			head_node = _part_tex(visual_root, Vector3(0.60, 0.54, 0.58), Vector3(0.0, 2.18, 0.08), "cinderkin_rock", false, Color.WHITE, mag_emit)
			_eye(head_node, Vector3(-0.15, 0.04, 0.30), Color("#FFE24A"), true)
			_eye(head_node, Vector3(0.15, 0.04, 0.30), Color("#FFE24A"), true)
			limbs.append(_part_tex(visual_root, Vector3(0.32, 0.88, 0.34), Vector3(-0.32, 0.44, 0.0), "cinderkin_rock", true, Color.WHITE, mag_emit))
			limbs.append(_part_tex(visual_root, Vector3(0.32, 0.88, 0.34), Vector3(0.32, 0.44, 0.0), "cinderkin_rock", true, Color.WHITE, mag_emit))
			limbs.append(_part_tex(visual_root, Vector3(0.32, 1.08, 0.34), Vector3(-0.74, 1.36, 0.0), "cinderkin_rock", true, Color.WHITE, mag_emit))
			limbs.append(_part_tex(visual_root, Vector3(0.32, 1.08, 0.34), Vector3(0.74, 1.36, 0.0), "cinderkin_rock", true, Color.WHITE, mag_emit))
		_: # umbrax (3 - Acechador de Obsidiana: figura oscura estilizada con grietas violeta y ojos ámbar)
			var umb_emit := Color(0.28, 0.12, 0.55)
			_part_tex(visual_root, Vector3(0.46, 0.82, 0.30), Vector3(0.0, 1.20, 0.0), "umbrax_body", false, Color.WHITE, umb_emit)
			head_node = _part_tex(visual_root, Vector3(0.38, 0.42, 0.38), Vector3(0.0, 1.80, 0.05), "umbrax_body", false, Color.WHITE, umb_emit)
			_part_tex(head_node, Vector3(0.10, 0.24, 0.10), Vector3(-0.14, 0.26, -0.04), "umbrax_body", false, Color("#9A4CFF"), Color(0.55, 0.22, 0.96))
			_part_tex(head_node, Vector3(0.10, 0.24, 0.10), Vector3(0.14, 0.26, -0.04), "umbrax_body", false, Color("#9A4CFF"), Color(0.55, 0.22, 0.96))
			_eye(head_node, Vector3(-0.10, 0.04, 0.20), Color("#FFAE24"), true)
			_eye(head_node, Vector3(0.10, 0.04, 0.20), Color("#FFAE24"), true)
			limbs.append(_part_tex(visual_root, Vector3(0.14, 0.86, 0.16), Vector3(-0.14, 0.43, 0.0), "umbrax_body", true, Color.WHITE, umb_emit))
			limbs.append(_part_tex(visual_root, Vector3(0.14, 0.86, 0.16), Vector3(0.14, 0.43, 0.0), "umbrax_body", true, Color.WHITE, umb_emit))
			limbs.append(_part_tex(visual_root, Vector3(0.12, 0.88, 0.14), Vector3(-0.32, 1.18, 0.08), "umbrax_body", true, Color.WHITE, umb_emit))
			limbs.append(_part_tex(visual_root, Vector3(0.12, 0.88, 0.14), Vector3(0.32, 1.18, 0.08), "umbrax_body", true, Color.WHITE, umb_emit))

func _spawn_damage_number(amt: float) -> void:
	var parent_n: Node = get_parent()
	if parent_n == null:
		return
	var lbl := Label3D.new()
	lbl.text = "-%d" % maxi(1, int(roundf(amt)))
	lbl.font_size = 56
	lbl.pixel_size = 0.008
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.08, 0.05, 0.05, 0.95)
	lbl.modulate = Color("#FFE055") if amt >= 20.0 else Color("#FF6A58")
	parent_n.add_child(lbl)
	var jx: float = randf_range(-0.35, 0.35)
	var jz: float = randf_range(-0.35, 0.35)
	lbl.global_position = global_position + Vector3(jx, 1.85, jz)
	var tw: Tween = lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y + 1.15, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(lbl.queue_free)

func _fire_boss_orb(dir_v: Vector3, spd_v: float, dmg_v: float) -> void:
	var parent_n: Node = get_parent()
	if parent_n == null or world_ref == null:
		return
	var proj := MagicProjectile.new()
	parent_n.add_child(proj)
	proj.setup("boss_orb", global_position + Vector3(0.0, 2.15, 0.0), dir_v, spd_v, dmg_v, world_ref, false)

func take_damage(amt: float, push_dir: Vector3) -> void:
	if state == FSM.DEAD or decorative_mode or mob_type == "orange_cat":
		return # Tomate es 100% inmortal
	hp = maxf(0.0, hp - amt)
	_hurt_t = 0.12
	_aggro_t = 14.0
	var kb: float = 4.6 if (is_tvelkron() or mob_type == "prism_guardian") else 8.4
	velocity.x = push_dir.x * kb
	velocity.z = push_dir.z * kb
	velocity.y = 3.2 if (is_tvelkron() or mob_type == "prism_guardian") else 5.2
	GameState.play_sfx("hit")
	_spawn_damage_number(amt)
	if world_ref != null:
		world_ref.spawn_block_particles(global_position + Vector3(0.0, 1.1, 0.0), Color("#FF745C"), 7)
	# Transición a Fase 2 de Tvelkron (<= 50% HP)
	if is_tvelkron() and boss_phase == 1 and hp > 0.0 and hp <= max_hp * 0.5:
		boss_phase = 2
		move_speed = 4.05
		GameState.play_sfx("roar")
		for bm in body_mats:
			bm.emission_enabled = true
			bm.emission = Color("#FF6A28")
			bm.emission_energy_multiplier = 0.72
		if world_ref != null:
			world_ref.spawn_block_particles(global_position + Vector3(0.0, 1.8, 0.0), Color("#FF9E32"), 22)
		if player_ref != null and is_instance_valid(player_ref):
			player_ref.emit_signal("notify_corner", "¡TVELKRON ruge y desata su FASE 2!")

	if hp_bar_root != null and hp_bar_fill != null:
		hp_bar_root.visible = true
		_hp_bar_hide_t = 5.0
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
	world_ref.spawn_block_particles(pos, Color(0.82, 0.84, 0.88), 12)
	if mob_type == "sheep":
		world_ref.spawn_drop(23, 2, pos, player_ref) # Carne Cruda
		world_ref.spawn_drop(27, 2, pos + Vector3(0.3, 0.0, 0.0), player_ref) # Lana
	elif mob_type == "cow":
		world_ref.spawn_drop(23, 2, pos, player_ref) # Carne Cruda
		world_ref.spawn_drop(28, 2, pos + Vector3(-0.3, 0.0, 0.2), player_ref) # Cuero
	elif mob_type == "pig":
		world_ref.spawn_drop(23, 2, pos, player_ref) # Carne Cruda
	elif mob_type == "chicken" or mob_type == "bird":
		world_ref.spawn_drop(23, 1, pos, player_ref) # Carne Cruda
		world_ref.spawn_drop(25, 2, pos + Vector3(0.25, 0.0, 0.0), player_ref) # Plumas
	elif mob_type == "deer" or mob_type == "fox":
		world_ref.spawn_drop(23, 2, pos, player_ref)
		world_ref.spawn_drop(28, 1, pos + Vector3(-0.3, 0.0, 0.2), player_ref)
	elif mob_type == "sporeling":
		var dye_r: int = [152, 153, 154][randi() % 3]
		world_ref.spawn_drop(dye_r, randi_range(1, 2), pos, player_ref)
		world_ref.spawn_block_particles(pos, TexFactory.get_item_color(dye_r), 12)
	elif mob_type == "oreback":
		var ore_id: int = 31 if _ore_variant == "fe" else 32
		world_ref.spawn_drop(ore_id, randi_range(2, 4), pos, player_ref)
	elif mob_type == "umbrax":
		var p_mult: int = 2 if (sky_ref != null and sky_ref.is_night() and GameState.is_resonance_night()) else 1
		world_ref.spawn_drop(VoxelWorld.B.PRISM, 1 * p_mult, pos, player_ref)
		world_ref.spawn_drop(30, 2, pos + Vector3(0.25, 0.0, 0.0), player_ref)
	elif mob_type == "quartz_sentinel":
		var q_mult: int = 2 if (sky_ref != null and sky_ref.is_night() and GameState.is_resonance_night()) else 1
		world_ref.spawn_drop(VoxelWorld.B.PRISM, 2 * q_mult, pos, player_ref)
		world_ref.spawn_block_particles(pos, Color("#72E4F8"), 14)
	elif mob_type == "cinderkin":
		world_ref.spawn_drop(41, 1, pos, player_ref) # Lingote Hierro
		world_ref.spawn_drop(37, 2, pos + Vector3(0.3, 0.0, 0.0), player_ref) # Azufre
		world_ref.spawn_drop(30, 3, pos + Vector3(-0.3, 0.0, 0.0), player_ref) # Carbón
	elif is_tvelkron():
		world_ref.spawn_drop(147, 1, pos, player_ref)
		world_ref.spawn_drop(56, 2, pos + Vector3(0.35, 0.0, 0.2), player_ref)
		world_ref.spawn_drop(VoxelWorld.B.PRISM, 4, pos + Vector3(0.4, 0.0, 0.0), player_ref)
		world_ref.spawn_drop(48, 2, pos + Vector3(-0.4, 0.0, 0.0), player_ref)
		if player_ref != null and is_instance_valid(player_ref):
			player_ref.add_xp(100)
			player_ref.emit_signal("notify_corner", "¡TVELKRON derrotado! +100 XP y Núcleo de Prisma")
	elif mob_type == "prism_guardian":
		world_ref.spawn_drop(147, 2, pos, player_ref) # Núcleo de Prisma x2
		world_ref.spawn_drop(52, 4, pos + Vector3(0.5, 0.0, 0.0), player_ref) # Aleación Titanio x4
		world_ref.spawn_drop(VoxelWorld.B.PRISM, 6, pos + Vector3(-0.5, 0.0, 0.2), player_ref)
		world_ref.spawn_block_particles(pos, Color("#46FFF4"), 24)
		if player_ref != null and is_instance_valid(player_ref):
			player_ref.add_xp(120)
			player_ref.emit_signal("notify_corner", "¡Guardián de Prisma derrotado! Recoge Núcleos de Prisma (+120 XP)")
	if is_hostile:
		GameState.record_bestiary_kill(mob_type)
	if mob_type in ["sporeling", "oreback", "umbrax", "quartz_sentinel", "cinderkin"] and player_ref != null and is_instance_valid(player_ref):
		player_ref.add_xp(36 if mob_type == "cinderkin" else (24 if mob_type in ["umbrax", "quartz_sentinel"] else 16))

func _has_line_of_sight_to_player() -> bool:
	if player_ref == null or not is_instance_valid(player_ref):
		return false
	var from_p: Vector3 = global_position + Vector3(0.0, 1.35, 0.0)
	var to_p: Vector3 = player_ref.global_position + Vector3(0.0, 1.15, 0.0)
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from_p, to_p)
	q.collision_mask = 1 # Solo bloques sólidos del terreno
	var hit: Dictionary = space.intersect_ray(q)
	return hit.is_empty()

func _physics_process(delta: float) -> void:
	if state == FSM.DEAD:
		_death_t -= delta
		if visual_root != null:
			visual_root.rotation.z = lerpf(visual_root.rotation.z, PI * 0.5, minf(1.0, delta * 9.0))
		if _death_t <= 0.0:
			queue_free()
		return

	# Nunca caer si el chunk bajo el mob aún no ha construido su colisión
	if not decorative_mode and world_ref != null and not world_ref.is_chunk_ready(global_position):
		velocity = Vector3.ZERO
		return

	_hurt_t = maxf(0.0, _hurt_t - delta)
	_aggro_t = maxf(0.0, _aggro_t - delta)
	_atk_cd = maxf(0.0, _atk_cd - delta)
	_proj_cd = maxf(0.0, _proj_cd - delta)
	_atk_anim = maxf(0.0, _atk_anim - delta)
	_cat_alert_cd = maxf(0.0, _cat_alert_cd - delta)
	_cat_ore_cd = maxf(0.0, _cat_ore_cd - delta)
	_cat_pickup_t = maxf(0.0, _cat_pickup_t - delta)
	if _alert_hide_t > 0.0:
		_alert_hide_t -= delta
		if _alert_hide_t <= 0.0 and alert_lbl != null:
			alert_lbl.visible = false
	_timer -= delta

	if _hp_bar_hide_t > 0.0:
		_hp_bar_hide_t -= delta
		if _hp_bar_hide_t <= 0.0 and hp_bar_root != null and not is_hostile:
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

	var wish_dir: Vector3 = Vector3.ZERO
	var spd: float = 0.0

	if decorative_mode:
		if is_sitting:
			wish_dir = Vector3.ZERO
			spd = 0.0
		else:
			_tick_wander()
			if state == FSM.PATROL:
				wish_dir = Vector3(sin(_wander_angle), 0.0, cos(_wander_angle))
				spd = move_speed * 0.45
			if herd_anchor != Vector3.ZERO and global_position.distance_to(herd_anchor) > 2.2:
				var back: Vector3 = herd_anchor - global_position
				back.y = 0.0
				wish_dir = back.normalized()
				spd = move_speed * 0.55
	else:
		if player_ref == null or not is_instance_valid(player_ref):
			player_ref = get_tree().get_first_node_in_group("player") as PlayerController
			if player_ref == null:
				return

		var to_p: Vector3 = player_ref.global_position - global_position
		var flat_to_p := Vector3(to_p.x, 0.0, to_p.z)
		var dist: float = flat_to_p.length() + 0.0001
		var dy: float = absf(to_p.y)
		var is_night: bool = sky_ref.is_night() if sky_ref != null else false
		var light_r: float = player_ref.get_hand_light_range()

		if is_hostile and hp_bar_root != null:
			hp_bar_root.visible = (dist < 20.0)

		if mob_type == "orange_cat":
			# Tomate: 100% inmortal, NO habla (cero mensajes de texto), solo "!" visual y recolector humilde cada 90-150s
			if not is_sitting:
				_cat_gift_cd -= delta
				if _cat_gift_cd <= 0.0 and _cat_forage_t <= 0.0 and not _cat_gift_ready:
					_cat_forage_t = 5.0
					var fa: float = randf_range(0.0, TAU)
					_cat_forage_dir = Vector3(cos(fa), 0.0, sin(fa))
					_cat_gift_ready = true

			if is_sitting:
				state = FSM.IDLE
				var look_c: float = atan2(flat_to_p.x, flat_to_p.z)
				visual_root.rotation.y = lerp_angle(visual_root.rotation.y, look_c, minf(1.0, delta * 5.0))
			elif _cat_forage_t > 0.0:
				_cat_forage_t -= delta
				state = FSM.PATROL
				wish_dir = _cat_forage_dir
				spd = move_speed * 0.92
			else:
				if _cat_gift_ready and dist <= 3.6:
					_cat_gift_ready = false
					_cat_gift_cd = randf_range(90.0, 150.0)
					GameState.play_sfx("meow")
					if world_ref != null:
						var gpos: Vector3 = global_position + Vector3(0.0, 0.55, 0.0)
						var roll_g: int = randi() % 4
						if roll_g == 0:
							world_ref.spawn_drop(4, randi_range(2, 5), gpos, player_ref) # 2-5 Madera
						elif roll_g == 1:
							var ore_g: int = [32, 31, 34][randi() % 3]
							world_ref.spawn_drop(ore_g, randi_range(3, 6), gpos, player_ref) # 3-6 Cobre/Hierro/Oro
						elif roll_g == 2:
							world_ref.spawn_drop(146, randi_range(1, 3), gpos, player_ref) # 1-3 Comida/Pan
						else:
							world_ref.spawn_drop(30, randi_range(2, 4), gpos, player_ref) # 2-4 Carbón
						world_ref.spawn_block_particles(gpos, Color("#FFE26A"), 10)
				if dist > 3.2 and dist < 34.0:
					state = FSM.CHASE
					wish_dir = flat_to_p / dist
					spd = minf(move_speed, dist * 1.05)
				elif dist >= 34.0:
					global_position = player_ref.global_position + Vector3(2.2, 0.6, 2.2)
				else:
					state = FSM.IDLE

			# Tomate recoge drops cercanos directo al inventario del jugador (sin mensajes)
			if _cat_pickup_t <= 0.0:
				_cat_pickup_t = 0.28
				for d_node in get_tree().get_nodes_in_group("item_drop"):
					if d_node is ItemDrop:
						var idrop := d_node as ItemDrop
						if is_instance_valid(idrop) and idrop.global_position.distance_to(global_position) < 5.0:
							player_ref.add_item(idrop.item_id, idrop.item_qty)
							GameState.play_sfx("pop")
							idrop.queue_free()

			# Alerta visual ÚNICAMENTE con ícono "!" sobre la cabeza si hay un enemigo cerca (CERO texto)
			if _cat_alert_cd <= 0.0:
				for h_node in get_tree().get_nodes_in_group("hostile_mob"):
					if h_node is VoxelMob:
						var hm := h_node as VoxelMob
						if hm.state != FSM.DEAD and hm.global_position.distance_to(player_ref.global_position) < 16.0:
							_cat_alert_cd = 8.0
							show_cat_alert("!", Color("#FFD238") if hm.is_territorial else Color("#FF4646"), 3.5)
							break
		elif is_villager:
			if dist < 2.2:
				# Mantener distancia mínima de 2+ bloques respecto a la cámara del jugador
				state = FSM.PATROL
				wish_dir = -flat_to_p.normalized() if flat_to_p.length() > 0.05 else Vector3(1.0, 0.0, 0.0)
				spd = move_speed * 0.78
			elif is_night:
				# De noche los aldeanos permanecen refugiados cerca/dentro de sus casas
				if herd_anchor != Vector3.ZERO and global_position.distance_to(herd_anchor) > 4.5:
					state = FSM.PATROL
					var home_v: Vector3 = herd_anchor - global_position
					home_v.y = 0.0
					wish_dir = home_v.normalized()
					spd = move_speed * 0.85
				else:
					state = FSM.IDLE
			elif dist < 4.5:
				state = FSM.IDLE
				var look_yaw: float = atan2(flat_to_p.x, flat_to_p.z)
				visual_root.rotation.y = lerp_angle(visual_root.rotation.y, look_yaw, minf(1.0, delta * 5.0))
			else:
				_tick_wander()
				if state == FSM.PATROL:
					wish_dir = Vector3(sin(_wander_angle), 0.0, cos(_wander_angle))
					spd = move_speed * 0.72
					if herd_anchor != Vector3.ZERO and global_position.distance_to(herd_anchor) > 13.0:
						var back_v: Vector3 = herd_anchor - global_position
						back_v.y = 0.0
						wish_dir = back_v.normalized()
		elif is_hostile and not GameState.creative_mode:
			var feared_by_light: bool = (mob_type == "umbrax" and light_r > 1.0 and dist < light_r * 0.55 and _aggro_t <= 0.0)
			var is_pg: bool = (mob_type == "prism_guardian")
			var is_tv: bool = is_tvelkron()
			var is_qs: bool = (mob_type == "quartz_sentinel")
			var atk_r: float = 4.2 if is_pg else (3.4 if is_tv else (3.0 if mob_type == "cinderkin" else 2.3))
			var active_aggro: bool = (_aggro_t > 0.0) if is_territorial else (is_night or is_tv or is_pg or mob_type == "cinderkin" or _aggro_t > 0.0)
			if _telegraph_t > 0.0:
				_telegraph_t -= delta
				state = FSM.ATTACK
				var look_t: float = atan2(flat_to_p.x, flat_to_p.z)
				visual_root.rotation.y = lerp_angle(visual_root.rotation.y, look_t, minf(1.0, delta * 10.0))
				for cm in _core_mats:
					cm.emission = Color("#FF66F0") if int(_telegraph_t * 20.0) % 2 == 0 else Color("#FFFFFF")
				if _telegraph_t <= 0.0:
					for cm in _core_mats:
						cm.emission = Color("#FF6A28") if (is_tv and boss_phase >= 2) else (Color(0.10, 0.18, 0.12) if is_tv else Color(0.28, 0.95, 0.92))
					_atk_cd = 1.35 if (is_tv and boss_phase >= 2) else 1.85
					_atk_anim = 0.45
					if is_tv and boss_phase >= 2:
						# Embiste rápido hacia el jugador en Fase 2
						velocity.x += (flat_to_p.x / dist) * 7.5
						velocity.z += (flat_to_p.z / dist) * 7.5
					if world_ref != null:
						world_ref.spawn_block_particles(global_position + Vector3(0.0, 1.4, 0.0), Color("#FF9E32") if is_tv else Color("#46FFF4"), 16)
					if dist <= atk_r + 1.2 and dy < 3.0:
						var b_dmg: float = 22.0 if is_pg else (21.0 if boss_phase >= 2 else 16.0)
						player_ref.take_player_damage(b_dmg, (flat_to_p / dist) * 1.4)
			elif feared_by_light:
				state = FSM.FLEE
				wish_dir = -flat_to_p / dist
				spd = move_speed * 1.15
			elif dist <= atk_r and dy < 2.8 and active_aggro:
				state = FSM.ATTACK
				var look_h: float = atan2(flat_to_p.x, flat_to_p.z)
				visual_root.rotation.y = lerp_angle(visual_root.rotation.y, look_h, minf(1.0, delta * 8.0))
				if _atk_cd <= 0.0 and _has_line_of_sight_to_player():
					if is_pg or is_tv:
						_telegraph_t = 0.42 if (is_tv and boss_phase >= 2) else 0.55
						GameState.play_sfx("mine_ore")
					else:
						_atk_cd = 1.65 if mob_type == "cinderkin" else (1.15 if mob_type == "umbrax" else 1.35)
						_atk_anim = 0.35
						if mob_type == "umbrax":
							velocity.x += (flat_to_p.x / dist) * 6.5
							velocity.z += (flat_to_p.z / dist) * 6.5
						var dmg: float = 18.0 if mob_type == "cinderkin" else (13.0 if mob_type == "umbrax" else 9.0)
						player_ref.take_player_damage(dmg, flat_to_p / dist)
			elif dist < 30.0 and active_aggro:
				state = FSM.CHASE
				wish_dir = flat_to_p / dist
				spd = move_speed
				# Centinela de Cuarzo dispara agujas de luz
				if is_qs and dist > 4.2 and dist < 20.0 and _proj_cd <= 0.0 and _has_line_of_sight_to_player():
					_proj_cd = 2.6
					var aim_q: Vector3 = (player_ref.global_position + Vector3(0.0, 1.0, 0.0)) - (global_position + Vector3(0.0, 1.35, 0.0))
					_fire_boss_orb(aim_q.normalized(), 15.5, 10.0)
					GameState.play_sfx("magic")
				# Esporín salta rítmicamente al perseguir
				if mob_type == "sporeling" and is_on_floor() and _atk_cd <= 0.2:
					velocity.y = 6.2
				# Ataque a distancia de Tvelkron: 1 proyectil lento en Fase 1, ráfaga de 2 en Fase 2
				if is_tv and dist > 5.5 and dist < 24.0 and _proj_cd <= 0.0 and _has_line_of_sight_to_player():
					var aim_p: Vector3 = (player_ref.global_position + Vector3(0.0, 1.0, 0.0)) - (global_position + Vector3(0.0, 2.15, 0.0))
					if boss_phase >= 2:
						_proj_cd = 2.6
						var dir_l: Vector3 = aim_p.normalized().rotated(Vector3.UP, 0.14)
						var dir_r: Vector3 = aim_p.normalized().rotated(Vector3.UP, -0.14)
						_fire_boss_orb(dir_l, 15.0, 14.0)
						_fire_boss_orb(dir_r, 15.0, 14.0)
						GameState.play_sfx("magic")
					else:
						_proj_cd = 3.6
						_fire_boss_orb(aim_p.normalized(), 10.5, 11.0)
						GameState.play_sfx("magic")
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
		# Flotación orgánica en agua real (sin deslizamiento rígido)
		var in_mob_water: bool = world_ref != null and world_ref.is_water_at(global_position + Vector3(0.0, 0.42, 0.0))
		if in_mob_water:
			var bob_f: float = 1.6 + sin(_breath_t * 1.8) * 0.65
			velocity.y = lerpf(velocity.y, bob_f, minf(1.0, delta * 4.5))
			velocity.x = lerpf(velocity.x, wish_dir.x * spd * 0.58, minf(1.0, 3.8 * delta))
			velocity.z = lerpf(velocity.z, wish_dir.z * spd * 0.58, minf(1.0, 3.8 * delta))
		else:
			velocity.x = lerpf(velocity.x, wish_dir.x * spd, minf(1.0, 9.0 * delta))
			velocity.z = lerpf(velocity.z, wish_dir.z * spd, minf(1.0, 9.0 * delta))
		move_and_slide()
		if global_position.y < 2.2:
			global_position.y = 2.2
			velocity.y = maxf(0.0, velocity.y)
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

	var breath: float = sin(_breath_t) * 0.022
	visual_root.scale = Vector3(1.0 - breath * 0.45, 1.0 + breath, 1.0 - breath * 0.45)
	var target_bob_y: float = absf(sin(_walk_phase)) * (0.045 if (mob_type != "bird" and mob_type != "chicken") else 0.075) if is_moving else 0.0
	var target_roll: float = sin(_walk_phase) * 0.042 if is_moving else 0.0
	var sit_drop: float = -0.10 if (mob_type == "orange_cat" and is_sitting) else 0.0
	visual_root.position.y = lerpf(visual_root.position.y, target_bob_y + sit_drop, minf(1.0, delta * 14.0))
	visual_root.rotation.z = lerpf(visual_root.rotation.z, target_roll, minf(1.0, delta * 10.0))

	var spd_ratio: float = clampf(hspd / maxf(move_speed, 1.0), 0.20, 1.35) if is_moving else 0.0
	var swing_amp: float = 0.68 * spd_ratio
	var target_swing: float = sin(_walk_phase) * swing_amp
	for i in range(limbs.size()):
		var sign_f: float = 1.0 if (i % 2 == 0) else -1.0
		if mob_type == "fox" and (i == 0 or i == 3):
			sign_f = 1.0
		elif mob_type == "fox":
			sign_f = -1.0
		var atk_boost: float = -1.65 if (_telegraph_t > 0.0 and i >= 2) else (-sin(_atk_anim * PI * 2.8) * 1.1 if (_atk_anim > 0.0 and i >= 2) else 0.0)
		if (mob_type == "bird" or mob_type == "chicken") and i < 2:
			var wing_flap: float = absf(sin(_walk_phase * 1.6)) * 0.52 * spd_ratio if is_moving else sin(_breath_t) * 0.06
			limbs[i].rotation.z = lerpf(limbs[i].rotation.z, wing_flap * (1.0 if i == 0 else -1.0), minf(1.0, delta * 12.0))
		else:
			limbs[i].rotation.x = lerpf(limbs[i].rotation.x, target_swing * sign_f + atk_boost, minf(1.0, delta * 14.0))

	if name_tag_lbl != null:
		if decorative_mode:
			name_tag_lbl.visible = true
			name_tag_lbl.modulate.a = 0.78
			name_tag_lbl.position.y = 0.94 + sin(_breath_t * 0.9) * 0.025
		elif player_ref != null and is_instance_valid(player_ref):
			var d_tag: float = global_position.distance_to(player_ref.global_position)
			if d_tag < 1.5:
				name_tag_lbl.visible = false
			else:
				var alpha: float = clampf((10.5 - d_tag) / 3.0, 0.0, 1.0) * 0.76
				name_tag_lbl.visible = alpha > 0.02
				name_tag_lbl.modulate.a = alpha
				name_tag_lbl.position.y = 0.94 + sin(_breath_t * 0.9) * 0.02
			if alert_lbl != null and _alert_hide_t > 0.0:
				alert_lbl.visible = d_tag >= 1.25

	if _quartz_orbit != null:
		_quartz_orbit.rotation.y += delta * 2.4
		_quartz_orbit.position.y = 1.32 + sin(_breath_t * 1.4) * 0.14

	if tail_node != null:
		var tail_phase: float = _walk_phase * 1.45 + _breath_t * 1.35 + float(get_instance_id() % 10)
		if mob_type == "orange_cat":
			var wag_amp: float = 0.36 if is_moving else 0.24
			tail_node.rotation.z = sin(tail_phase) * wag_amp
			tail_node.rotation.x = -0.34 + cos(tail_phase * 0.75) * 0.12
		else:
			tail_node.rotation.y = sin(tail_phase) * 0.34

	if not ear_nodes.is_empty():
		var ear_t: float = _breath_t * 2.1 + float(get_instance_id() % 7)
		for ei in range(ear_nodes.size()):
			var twitch: float = sin(ear_t + float(ei) * 1.7)
			var perk: float = 0.16 if (twitch > 0.82) else 0.0
			var side_s: float = -1.0 if ei == 0 else 1.0
			ear_nodes[ei].rotation.z = lerpf(ear_nodes[ei].rotation.z, side_s * (0.06 + perk), minf(1.0, delta * 14.0))
			ear_nodes[ei].rotation.x = lerpf(ear_nodes[ei].rotation.x, -perk * 0.7, minf(1.0, delta * 14.0))

	if head_node != null:
		var walk_bob_p: float = sin(_walk_phase * 2.0) * 0.07 if is_moving else 0.0
		var graze_pitch: float = 0.26 if (state == FSM.IDLE and not is_hostile and not is_villager and mob_type != "orange_cat") else 0.0
		var target_hx: float = graze_pitch + walk_bob_p
		var target_hy: float = sin(_breath_t * 0.65) * 0.26 if state == FSM.IDLE else 0.0
		var target_hz: float = sin(_breath_t * 0.45) * 0.09 if (state == FSM.IDLE and mob_type == "orange_cat") else 0.0
		# Seguimiento suave de cabeza mirando al jugador cercano (< 7.5 bloques)
		if not decorative_mode and player_ref != null and is_instance_valid(player_ref) and mob_type != "quartz_sentinel":
			var to_head: Vector3 = (player_ref.global_position + Vector3(0.0, 1.45, 0.0)) - (global_position + Vector3(0.0, 1.1, 0.0))
			var h_dist: float = Vector2(to_head.x, to_head.z).length()
			if h_dist > 0.4 and h_dist < 7.5:
				var world_yaw: float = atan2(to_head.x, to_head.z)
				var rel_yaw: float = wrapf(world_yaw - visual_root.rotation.y, -PI, PI)
				if absf(rel_yaw) < 1.35:
					target_hy = clampf(rel_yaw, -0.82, 0.82)
					target_hx = clampf(-atan2(to_head.y, h_dist), -0.42, 0.42) + walk_bob_p * 0.4
		head_node.rotation.x = lerpf(head_node.rotation.x, target_hx, minf(1.0, delta * 7.0))
		head_node.rotation.y = lerpf(head_node.rotation.y, target_hy, minf(1.0, delta * 7.0))
		head_node.rotation.z = lerpf(head_node.rotation.z, target_hz, minf(1.0, delta * 6.0))

func _tick_wander() -> void:
	if _timer <= 0.0:
		state = FSM.PATROL if state == FSM.IDLE else FSM.IDLE
		_timer = randf_range(2.2, 4.8)
		_wander_angle = randf_range(0.0, TAU)
