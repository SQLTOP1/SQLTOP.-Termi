extends CharacterBody3D
class_name PlayerController

signal vitals_changed(hp: float, hunger: float)
signal player_damaged(amt: float)
signal mana_changed(mana_val: float, max_mana_val: float)
signal rpg_changed(level: int, xp: int, xp_need: int)
signal inventory_changed()
signal accessories_changed()
signal notify_corner(msg: String)
signal mining_progress(pct: float)
signal mission_updated(text: String)
signal open_furnace()
signal open_craft()
signal open_chest(cell: Vector3i)
signal open_trade()

const WALK_SPEED := 5.2
const CROUCH_SPEED := 2.6
const SWIM_SPEED := 3.4
const FLY_SPEED := 9.2
const JUMP_VELOCITY := 8.3
const GRAVITY := 24.0

var world: VoxelWorld = null
var sky_ref: SkyController = null
var head: Node3D = null
var camera: Camera3D = null
var ray: RayCast3D = null
var fp_hand: FirstPersonHand = null
var crack_overlay: MeshInstance3D = null
var crack_mat: StandardMaterial3D = null
var highlight_wire: MeshInstance3D = null

var move_vec: Vector2 = Vector2.ZERO
var is_crouching: bool = false
var is_flying: bool = false
var is_in_water: bool = false
var _was_in_water: bool = false
var fly_up_held: bool = false
var fly_down_held: bool = false
enum BuildShape { BLOQUE = 0, LOSA = 1, LOSA_VERTICAL = 2, ESCALERA = 3, PILAR = 4 }
var slab_mode: bool = false
var current_build_shape: BuildShape = BuildShape.BLOQUE
var _cam_shake_t: float = 0.0
var _cam_shake_amp: float = 0.0
var hp: float = 100.0
var max_hp: float = 100.0
var hunger: float = 100.0
var mana: float = 100.0
var max_mana: float = 100.0
var _ranged_cd: float = 0.0
var _combo_step: int = 0
var _combo_window: float = 0.0
const DASH_CD_MAX := 1.5
var dash_cd: float = 0.0
var _dash_invuln_t: float = 0.0
var _dash_boost_t: float = 0.0
var _dash_dir: Vector3 = Vector3.ZERO
var is_blocking: bool = false
var _can_double_jump: bool = false
const HOTBAR_SIZE := 9
const INV_SIZE := 36
var accessories: Array[int] = [0, 0, 0]
var equipped_armor: Dictionary = { "head": 0, "chest": 0, "legs": 0, "feet": 0 }
var equipped_shield: int = 0
var recall_cd: float = 0.0
var rpg_level: int = 1
var rpg_xp: int = 0
var saved_tomate_pos: Vector3 = Vector3.ZERO
var saved_tomate_sitting: bool = false
var respawn_pos := Vector3(8.5, 34.0, 8.5)
var mission_step: int = 0

var _fall_start_y: float = 34.0
var _was_on_floor: bool = false

# 36 slots: 0..8 en hotbar + 9..35 en mochila
var inventory: Array[Dictionary] = []
var selected_slot: int = 0

var is_mining: bool = false
var _mine_cell := Vector3i(-999, -999, -999)
var _mine_prog: float = 0.0
var _mine_need: float = 1.0
var _mine_tick: float = 0.0
var _mine_can_drop: bool = true
var _mine_req_tier: int = 0
var _mine_blocked: bool = false
var _mine_bounce_cd: float = 0.0
var _mine_warned_cell: Vector3i = Vector3i(-999, -999, -999)
var _step_timer: float = 0.0
var _save_timer: float = 0.0
var _look_touch_id: int = -1

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 2

	_init_default_inventory()

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = 1.72
	col.shape = cap
	col.position = Vector3(0.0, 0.86, 0.0)
	add_child(col)

	head = Node3D.new()
	head.position = Vector3(0.0, 1.54, 0.0)
	add_child(head)

	camera = Camera3D.new()
	camera.fov = 70.0
	camera.near = 0.08
	camera.far = 140.0
	head.add_child(camera)

	ray = RayCast3D.new()
	ray.target_position = Vector3(0.0, 0.0, -5.6)
	ray.collision_mask = 1 | 2
	ray.add_exception(self)
	camera.add_child(ray)

	fp_hand = FirstPersonHand.new()
	camera.add_child(fp_hand)

	# Overlay 3D de grietas progresivas al minar
	crack_overlay = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.018, 1.018, 1.018)
	crack_overlay.mesh = bm
	crack_mat = StandardMaterial3D.new()
	crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crack_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	crack_mat.albedo_color = Color(0.08, 0.07, 0.1, 0.0)
	crack_overlay.material_override = crack_mat
	crack_overlay.visible = false
	crack_overlay.top_level = true
	add_child(crack_overlay)

	# Contorno wireframe 3D (1.006) sobre el bloque apuntado
	highlight_wire = _build_wireframe_cube(1.006)
	highlight_wire.visible = false
	highlight_wire.top_level = true
	add_child(highlight_wire)

	_sync_hand_visual()

func get_xp_needed() -> int:
	return rpg_level * 100

func is_accessory_item(id: int) -> bool:
	return id == 149 or id == 150 or id == 151

func has_accessory(id: int) -> bool:
	return accessories.has(id)

func equip_accessory_from_slot(inv_slot: int) -> bool:
	if inv_slot < 0 or inv_slot >= inventory.size():
		return false
	var it: Dictionary = inventory[inv_slot]
	var iid: int = int(it.get("id", 0))
	var cnt: int = int(it.get("count", 0))
	if not is_accessory_item(iid) or cnt <= 0:
		return false
	if accessories.has(iid):
		emit_signal("notify_corner", "Ya tienes equipado %s" % TexFactory.get_item_name(iid))
		return false
	var target_idx: int = -1
	for i in range(accessories.size()):
		if accessories[i] == 0:
			target_idx = i
			break
	if target_idx == -1:
		var old_id: int = accessories[0]
		accessories[0] = iid
		it["count"] = cnt - 1
		if int(it["count"]) <= 0:
			it["id"] = 0
		add_item(old_id, 1)
	else:
		accessories[target_idx] = iid
		it["count"] = cnt - 1
		if int(it["count"]) <= 0:
			it["id"] = 0
	GameState.play_sfx("craft")
	emit_signal("accessories_changed")
	emit_signal("inventory_changed")
	_sync_hand_visual()
	emit_signal("notify_corner", "Accesorio equipado: %s" % TexFactory.get_item_name(iid))
	return true

func unequip_accessory(acc_idx: int) -> void:
	if acc_idx < 0 or acc_idx >= accessories.size():
		return
	var iid: int = accessories[acc_idx]
	if iid <= 0:
		return
	accessories[acc_idx] = 0
	add_item(iid, 1)
	GameState.play_sfx("pop")
	emit_signal("accessories_changed")
	emit_signal("notify_corner", "Accesorio guardado: %s" % TexFactory.get_item_name(iid))

func is_armor_item(id: int) -> bool:
	return id >= 130 and id <= 145

func get_armor_slot_key(id: int) -> String:
	if not is_armor_item(id):
		return ""
	match (id - 130) % 4:
		0: return "head"
		1: return "chest"
		2: return "legs"
		_: return "feet"

func equip_armor_from_slot(inv_slot: int) -> bool:
	if inv_slot < 0 or inv_slot >= inventory.size():
		return false
	var it: Dictionary = inventory[inv_slot]
	var iid: int = int(it.get("id", 0))
	var cnt: int = int(it.get("count", 0))
	if not is_armor_item(iid) or cnt <= 0:
		return false
	var skey: String = get_armor_slot_key(iid)
	if skey == "":
		return false
	var old_id: int = int(equipped_armor.get(skey, 0))
	equipped_armor[skey] = iid
	it["count"] = cnt - 1
	if int(it["count"]) <= 0:
		it["id"] = 0
	if old_id > 0:
		add_item(old_id, 1)
	GameState.play_sfx("craft")
	emit_signal("accessories_changed")
	emit_signal("inventory_changed")
	_sync_hand_visual()
	emit_signal("notify_corner", "Equipado: %s (Defensa %d%%)" % [TexFactory.get_item_name(iid), get_armor_defense_pct()])
	return true

func unequip_armor_slot(slot_key: String) -> void:
	if not equipped_armor.has(slot_key):
		return
	var iid: int = int(equipped_armor[slot_key])
	if iid <= 0:
		return
	equipped_armor[slot_key] = 0
	add_item(iid, 1)
	GameState.play_sfx("pop")
	emit_signal("accessories_changed")
	emit_signal("inventory_changed")
	emit_signal("notify_corner", "Armadura guardada: %s" % TexFactory.get_item_name(iid))

func get_armor_defense_pct() -> int:
	var base_pct: int = int(roundf(_get_armor_reduction() * 100.0))
	if equipped_shield == 88:
		base_pct = mini(85, base_pct + 12)
	return base_pct

func is_shield_item(id: int) -> bool:
	return id == 88

func equip_shield_from_slot(inv_slot: int) -> bool:
	if inv_slot < 0 or inv_slot >= inventory.size():
		return false
	var it: Dictionary = inventory[inv_slot]
	var iid: int = int(it.get("id", 0))
	var cnt: int = int(it.get("count", 0))
	if not is_shield_item(iid) or cnt <= 0:
		return false
	var old_id: int = equipped_shield
	equipped_shield = iid
	it["count"] = cnt - 1
	if int(it["count"]) <= 0:
		it["id"] = 0
	if old_id > 0:
		add_item(old_id, 1)
	GameState.play_sfx("craft")
	emit_signal("accessories_changed")
	emit_signal("inventory_changed")
	_sync_hand_visual()
	emit_signal("notify_corner", "Escudo equipado: %s" % TexFactory.get_item_name(iid))
	return true

func unequip_shield() -> void:
	if equipped_shield <= 0:
		return
	var iid: int = equipped_shield
	equipped_shield = 0
	if is_blocking:
		set_shield_block(false)
	add_item(iid, 1)
	GameState.play_sfx("pop")
	emit_signal("accessories_changed")
	emit_signal("inventory_changed")
	emit_signal("notify_corner", "Escudo guardado: %s" % TexFactory.get_item_name(iid))

func get_total_damage_stat() -> int:
	var sel_id: int = 0
	if selected_slot >= 0 and selected_slot < inventory.size():
		var it: Dictionary = inventory[selected_slot]
		if GameState.creative_mode or int(it.get("count", 0)) > 0:
			sel_id = int(it.get("id", 0))
	var base_d: float = _get_sword_damage(sel_id) if sel_id > 0 else 14.0
	return int(roundf(base_d + get_rpg_dmg_bonus()))

func get_move_speed_pct() -> int:
	return 125 if has_accessory(149) else 100

func is_holding_buildable_block() -> bool:
	if selected_slot < 0 or selected_slot >= inventory.size():
		return false
	var it: Dictionary = inventory[selected_slot]
	var cnt: int = int(it.get("count", 0))
	if not GameState.creative_mode and cnt <= 0:
		return false
	var iid: int = int(it.get("id", 0))
	var bid: int = _item_to_block_id(iid)
	if bid <= 0:
		return false
	var is_func: bool = (bid == VoxelWorld.B.CAMPFIRE or bid >= VoxelWorld.B.CRAFT_TABLE)
	return not is_func

func get_rpg_mine_mult() -> float:
	var base_m: float = 1.0 + float(rpg_level - 1) * 0.06
	if has_accessory(151):
		base_m *= 1.35
	return base_m

func get_rpg_dmg_bonus() -> float:
	return float(rpg_level - 1) * 1.5

func add_xp(amt: int) -> void:
	if amt <= 0 or GameState.creative_mode:
		return
	rpg_xp += amt
	var leveled: bool = false
	while rpg_xp >= get_xp_needed():
		rpg_xp -= get_xp_needed()
		rpg_level += 1
		max_hp = 100.0 + float(rpg_level - 1) * 10.0
		hp = max_hp
		leveled = true
	emit_signal("rpg_changed", rpg_level, rpg_xp, get_xp_needed())
	if leveled:
		GameState.play_sfx("craft")
		emit_signal("vitals_changed", hp, hunger)
		emit_signal("notify_corner", "¡Nivel %d alcanzado! +Vida, +Minado y +Daño" % rpg_level)

func _init_default_inventory() -> void:
	inventory.clear()
	if GameState.creative_mode:
		var cr_init: Array[int] = [5, 3, 9, 4, 91, 55, 93]
		for id_c: int in cr_init:
			inventory.append({ "id": id_c, "count": 99 })
	else:
		inventory.append({ "id": 71, "count": 1 })  # Pico Piedra
		inventory.append({ "id": 61, "count": 1 })  # Espada Piedra
		inventory.append({ "id": 81, "count": 1 })  # Hacha Piedra
		inventory.append({ "id": 55, "count": 6 })  # Antorchas
		inventory.append({ "id": 5,  "count": 12 }) # Tablones
		inventory.append({ "id": 29, "count": 1 })  # Fogata
		inventory.append({ "id": 23, "count": 4 })  # Carne Cruda
	while inventory.size() < INV_SIZE:
		inventory.append({ "id": 0, "count": 0 })

func _build_wireframe_cube(s: float) -> MeshInstance3D:
	var h: float = s * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)
	var edges: Array = [
		[Vector3(-h,-h,-h), Vector3(h,-h,-h)], [Vector3(h,-h,-h), Vector3(h,-h,h)],
		[Vector3(h,-h,h), Vector3(-h,-h,h)], [Vector3(-h,-h,h), Vector3(-h,-h,-h)],
		[Vector3(-h,h,-h), Vector3(h,h,-h)], [Vector3(h,h,-h), Vector3(h,h,h)],
		[Vector3(h,h,h), Vector3(-h,h,h)], [Vector3(-h,h,h), Vector3(-h,h,-h)],
		[Vector3(-h,-h,-h), Vector3(-h,h,-h)], [Vector3(h,-h,-h), Vector3(h,h,-h)],
		[Vector3(h,-h,h), Vector3(h,h,h)], [Vector3(-h,-h,h), Vector3(-h,h,h)]
	]
	for e_raw in edges:
		var e: Array = e_raw
		var p0: Vector3 = e[0]
		var p1: Vector3 = e[1]
		st.add_vertex(p0)
		st.add_vertex(p1)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.98, 0.94, 0.78, 0.92)
	mat.no_depth_test = false
	mi.material_override = mat
	return mi

func get_mission_text() -> String:
	match mission_step:
		0: return "Día 1: Tala madera → Craftea Horno/Fogata → Funde Hierro o cocina"
		1: return "Día 1: Craftea y coloca un Horno o Fogata"
		2: return "Día 1: Funde Hierro en el Horno o cocina Carne antes de la noche"
		_: return "Exploración: Mina minerales y busca una aldea"

func advance_mission(to_step: int) -> void:
	if to_step > mission_step:
		mission_step = to_step
		emit_signal("mission_updated", get_mission_text())
		if mission_step == 3:
			emit_signal("notify_corner", "¡Misión Día 1 completada!")

func get_hand_light_range() -> float:
	return fp_hand.active_light_range if fp_hand != null else 0.0

func set_joystick(vec: Vector2) -> void:
	move_vec = vec.limit_length(1.0)

func toggle_crouch() -> bool:
	is_crouching = not is_crouching
	return is_crouching

func toggle_fly() -> bool:
	if not GameState.creative_mode:
		return false
	is_flying = not is_flying
	velocity.y = 0.0
	emit_signal("notify_corner", "Vuelo: ON" if is_flying else "Vuelo: OFF")
	return is_flying

func toggle_slab_mode() -> bool:
	slab_mode = not slab_mode
	return slab_mode

func select_slot(idx: int) -> void:
	selected_slot = clampi(idx, 0, HOTBAR_SIZE - 1)
	_sync_hand_visual()
	emit_signal("inventory_changed")

func swap_slots(a: int, b: int) -> void:
	if a < 0 or b < 0 or a >= inventory.size() or b >= inventory.size():
		return
	var tmp: Dictionary = inventory[a]
	inventory[a] = inventory[b]
	inventory[b] = tmp
	_sync_hand_visual()
	emit_signal("inventory_changed")

func set_creative_slot_item(id: int) -> void:
	if selected_slot >= 0 and selected_slot < inventory.size():
		inventory[selected_slot] = { "id": id, "count": 99 }
		_sync_hand_visual()
		emit_signal("inventory_changed")

func _sync_hand_visual() -> void:
	if fp_hand == null or selected_slot < 0 or selected_slot >= inventory.size():
		return
	var it: Dictionary = inventory[selected_slot]
	if not GameState.creative_mode and int(it.get("count", 0)) <= 0:
		fp_hand.set_held_item(0)
		return
	var id: int = int(it.get("id", 0))
	fp_hand.set_held_item(id)

func trigger_jump() -> void:
	if is_flying:
		velocity.y = 6.5
		return
	if is_in_water:
		velocity.y = 6.8 if is_on_wall() else 5.2
		GameState.play_sfx("swim")
		return
	if is_on_floor():
		velocity.y = JUMP_VELOCITY
		_can_double_jump = true
		GameState.play_sfx("jump")
	elif _can_double_jump and has_accessory(150):
		_can_double_jump = false
		velocity.y = JUMP_VELOCITY * 0.96
		_fall_start_y = global_position.y
		GameState.play_sfx("magic")
		if world != null:
			world.spawn_block_particles(global_position + Vector3(0.0, 0.2, 0.0), Color("#88E8FF"), 8)

func has_shield_available() -> bool:
	return equipped_shield == 88

func set_shield_block(active: bool) -> void:
	if active and not has_shield_available():
		is_blocking = false
		if fp_hand != null:
			fp_hand.set_blocking(false)
		emit_signal("notify_corner", "Necesitas un Escudo Reforzado para bloquear")
		return
	is_blocking = active
	if fp_hand != null:
		fp_hand.set_blocking(is_blocking)

func get_dash_cd_ratio() -> float:
	return clampf(dash_cd / DASH_CD_MAX, 0.0, 1.0)

func trigger_dash() -> bool:
	if dash_cd > 0.0:
		return false
	var dir_d: Vector3 = Vector3.ZERO
	if move_vec.length() > 0.15:
		dir_d = (transform.basis * Vector3(move_vec.x, 0.0, move_vec.y)).normalized()
	else:
		dir_d = (-transform.basis.z).normalized()
	dir_d.y = 0.0
	if dir_d.length_squared() < 0.001:
		dir_d = Vector3(0.0, 0.0, -1.0)
	dir_d = dir_d.normalized()
	dash_cd = DASH_CD_MAX
	_dash_invuln_t = 0.25
	_dash_boost_t = 0.18
	_dash_dir = dir_d
	velocity.x = dir_d.x * 16.5
	velocity.z = dir_d.z * 16.5
	if is_on_floor():
		velocity.y = maxf(velocity.y, 1.6)
	GameState.play_sfx("dash")
	trigger_cam_shake(0.032, 0.10)
	if world != null:
		world.spawn_block_particles(global_position + Vector3(0.0, 0.65, 0.0), Color("#B8F4FF"), 10)
	return true

func _get_sword_damage(item_id: int) -> float:
	if item_id >= 60 and item_id <= 68:
		var dmgs: Array[float] = [26.0, 36.0, 44.0, 54.0, 66.0, 80.0, 98.0, 62.0, 118.0]
		return dmgs[clampi(item_id - 60, 0, 8)]
	if item_id == 126:
		return 48.0 # Arco de Caza
	if (item_id >= 80 and item_id <= 87) or item_id == 89:
		var idx: int = 8 if item_id == 89 else (item_id - 80)
		return 24.0 + float(idx) * 6.5
	if item_id >= 70 and item_id <= 78:
		return 20.0 + float(item_id - 70) * 4.0
	return 14.0

func _get_pick_speed(item_id: int) -> float:
	if item_id >= 70 and item_id <= 78:
		var speeds: Array[float] = [1.5, 2.1, 2.6, 3.2, 3.9, 4.7, 5.8, 4.4, 6.8]
		return speeds[clampi(item_id - 70, 0, 8)]
	return 1.0

func _get_axe_speed(item_id: int) -> float:
	if (item_id >= 80 and item_id <= 87) or item_id == 89:
		var speeds: Array[float] = [2.6, 3.2, 3.6, 4.2, 4.8, 5.5, 6.5, 5.2, 7.2]
		var idx: int = 8 if item_id == 89 else (item_id - 80)
		return speeds[clampi(idx, 0, 8)]
	return 1.0

func _get_shovel_speed(item_id: int) -> float:
	if item_id >= 110 and item_id <= 115:
		var speeds: Array[float] = [2.0, 2.6, 3.2, 3.9, 4.6, 5.5]
		return speeds[clampi(item_id - 110, 0, 5)]
	return 1.0

func _get_pick_tier(item_id: int) -> int:
	if item_id == 70:
		return 1 # Madera
	if item_id >= 71 and item_id <= 73:
		return 2 # Piedra / Cobre / Bronce
	if item_id == 74 or item_id == 77:
		return 3 # Hierro / Oro
	if item_id == 75 or item_id == 76 or item_id == 78:
		return 4 # Acero / Titanio / Prisma
	return 0

func _get_armor_reduction() -> float:
	var red: float = 0.0
	var slots: Array[String] = ["head", "chest", "legs", "feet"]
	for sk: String in slots:
		var id: int = int(equipped_armor.get(sk, 0))
		if id >= 130 and id <= 133: red += 0.06
		elif id >= 134 and id <= 137: red += 0.11
		elif id >= 138 and id <= 141: red += 0.14
		elif id >= 142 and id <= 145: red += 0.17
	return minf(0.68, red)

func _tier_name(tier: int) -> String:
	match tier:
		1: return "Madera"
		2: return "Piedra"
		3: return "Hierro"
		4: return "Acero"
		_: return "Madera"

func _fire_player_projectile(proj_kind: String, speed_v: float, dmg_v: float) -> void:
	if camera == null or world == null:
		return
	var parent_n: Node = get_parent()
	if parent_n == null:
		return
	var aim_dir: Vector3 = -camera.global_transform.basis.z
	var spawn_p: Vector3 = camera.global_position + aim_dir * 0.75 - Vector3(0.0, 0.08, 0.0)
	var proj := MagicProjectile.new()
	parent_n.add_child(proj)
	proj.setup(proj_kind, spawn_p, aim_dir, speed_v, dmg_v, world, true)

func start_mine_or_attack() -> void:
	if ray == null or camera == null:
		return
	var sel_id: int = int(inventory[selected_slot].get("id", 0))
	var sel_cnt: int = int(inventory[selected_slot].get("count", 0))
	var has_held: bool = sel_cnt > 0 or GameState.creative_mode
	# Combate a distancia: Arco de Caza (126) con flechas físicas con gravedad
	if sel_id == 126 and has_held:
		if _ranged_cd > 0.0:
			return
		if not GameState.creative_mode and count_item(127) <= 0:
			emit_signal("notify_corner", "Sin Flechas para el Arco")
			return
		consume_item(127, 1)
		_ranged_cd = 0.36
		_fire_player_projectile("arrow", 28.0, 26.0 + get_rpg_dmg_bonus())
		GameState.play_sfx("bow")
		if fp_hand != null:
			fp_hand.trigger_swing()
		return
	# Combate mágico: Bastón de Prisma (148) consume Maná regenerable
	if sel_id == 148 and has_held:
		if _ranged_cd > 0.0:
			return
		var mana_cost: float = 18.0
		if not GameState.creative_mode and mana < mana_cost:
			emit_signal("notify_corner", "Maná insuficiente")
			return
		if not GameState.creative_mode:
			mana = maxf(0.0, mana - mana_cost)
			emit_signal("mana_changed", mana, max_mana)
		_ranged_cd = 0.32
		_fire_player_projectile("prism_bolt", 26.0, 32.0 + get_rpg_dmg_bonus())
		GameState.play_sfx("magic")
		if fp_hand != null:
			fp_hand.trigger_swing()
		return
	var is_sword: bool = has_held and sel_id >= 60 and sel_id <= 68
	var extra_reach: float = float(sel_id - 60) * 0.22 if is_sword else 0.0
	var attack_reach: float = 5.6 + extra_reach
	ray.target_position = Vector3(0.0, 0.0, -attack_reach)
	ray.force_raycast_update()
	var target_mob: Object = null
	var hit_pos: Vector3 = camera.global_position - camera.global_transform.basis.z * 2.4
	if ray.is_colliding():
		var col: Object = ray.get_collider()
		if col != null and col.has_method("take_damage"):
			target_mob = col
			hit_pos = ray.get_collision_point()
	# Prioridad absoluta al combate frontal: buscar enemigos en cono frontal antes de minar bloques detrás
	if target_mob == null:
		var cam_pos: Vector3 = camera.global_position
		var cam_fwd: Vector3 = (-camera.global_transform.basis.z).normalized()
		var cone_dot: float = 0.76 if is_sword else 0.88
		var best_d: float = attack_reach + 0.35
		for m_raw in get_tree().get_nodes_in_group("voxel_mobs"):
			if not (m_raw is VoxelMob):
				continue
			var vm: VoxelMob = m_raw as VoxelMob
			if vm.state == VoxelMob.FSM.DEAD or vm.mob_type == "orange_cat" or vm.decorative_mode:
				continue
			var mob_center: Vector3 = vm.global_position + Vector3(0.0, 0.85, 0.0)
			var to_m: Vector3 = mob_center - cam_pos
			var dist_m: float = to_m.length()
			if dist_m > 0.05 and dist_m < best_d:
				if (to_m / dist_m).dot(cam_fwd) >= cone_dot:
					best_d = dist_m
					target_mob = vm
					hit_pos = mob_center
	if target_mob != null:
		var combo_idx: int = 0
		if is_sword:
			if _combo_window > 0.0:
				_combo_step = (_combo_step % 3) + 1
			else:
				_combo_step = 1
			_combo_window = 0.7
			combo_idx = _combo_step
		var air_crit: bool = (not is_on_floor() and velocity.y < -0.5)
		var combo_crit: bool = (combo_idx == 3)
		var crit_mult: float = (1.4 if combo_crit else 1.0) * (1.25 if air_crit else 1.0)
		var dmg: float = ((_get_sword_damage(sel_id) if has_held else 14.0) + get_rpg_dmg_bonus()) * crit_mult
		var push: Vector3 = -camera.global_transform.basis.z
		push.y = 0.0
		target_mob.call("take_damage", dmg, push.normalized())
		if combo_crit:
			GameState.play_sfx("combo_crit")
			trigger_cam_shake(0.095, 0.18)
			if world != null:
				world.spawn_block_particles(hit_pos, Color("#78FFF6"), 14)
				world.spawn_block_particles(hit_pos + Vector3(0.0, 0.25, 0.0), Color("#FFE266"), 10)
			emit_signal("notify_corner", "¡Combo x3 Crítico! (%.0f)" % dmg)
		else:
			trigger_cam_shake(0.075 if air_crit else 0.035, 0.15 if air_crit else 0.09)
			if air_crit:
				emit_signal("notify_corner", "¡Golpe Crítico! (%.0f)" % dmg)
		if fp_hand != null:
			fp_hand.trigger_swing(combo_idx)
		return
	if is_sword:
		# Con espada equipada nunca minamos bloques ni mostramos advertencias de pico
		if _combo_window > 0.0:
			_combo_step = (_combo_step % 3) + 1
		else:
			_combo_step = 1
		_combo_window = 0.7
		if fp_hand != null:
			fp_hand.trigger_swing(_combo_step)
		if _combo_step == 3:
			GameState.play_sfx("combo_crit")
			trigger_cam_shake(0.045, 0.10)
		return
	is_mining = true

func stop_mine() -> void:
	is_mining = false
	_mine_prog = 0.0
	if crack_overlay != null:
		crack_overlay.visible = false
	emit_signal("mining_progress", 0.0)

func _item_to_block_id(item_id: int) -> int:
	if item_id >= 1 and item_id <= 10:
		return item_id
	if item_id == 29:
		return VoxelWorld.B.CAMPFIRE
	if item_id == 53:
		return VoxelWorld.B.GLASS
	if item_id == 55:
		return VoxelWorld.B.TORCH
	if item_id == 56:
		return VoxelWorld.B.PRISM_TORCH
	if item_id == 90:
		return VoxelWorld.B.CRAFT_TABLE
	if item_id == 91:
		return VoxelWorld.B.FURNACE
	if item_id == 92:
		return VoxelWorld.B.CHEST
	if item_id == 93:
		return VoxelWorld.B.BED
	if item_id == 94:
		return VoxelWorld.B.LANTERN_BLK
	if item_id == 95:
		return VoxelWorld.B.CHAIR
	if item_id == 96:
		return VoxelWorld.B.TABLE
	if item_id == 109:
		return VoxelWorld.B.BOOKSHELF
	if item_id in [97, 98, 99, 100, 101]:
		return VoxelWorld.B.PLANKS
	if item_id in [102, 103, 104, 105, 106, 107, 108]:
		return VoxelWorld.B.BRICK
	return 0

func _get_footstep_sfx() -> String:
	if world == null:
		return "step_grass"
	var below := Vector3i(floori(global_position.x), floori(global_position.y - 0.15), floori(global_position.z))
	var bid: int = VoxelWorld.un_a(world.get_voxel(below))
	match bid:
		VoxelWorld.B.SAND, VoxelWorld.B.SANDSTONE:
			return "step_sand"
		VoxelWorld.B.SNOW:
			return "step_snow"
		VoxelWorld.B.LOG, VoxelWorld.B.PLANKS, VoxelWorld.B.CRAFT_TABLE, VoxelWorld.B.CHEST, VoxelWorld.B.BOOKSHELF:
			return "step_wood"
		VoxelWorld.B.STONE, VoxelWorld.B.BRICK, VoxelWorld.B.PATH, VoxelWorld.B.FURNACE, VoxelWorld.B.BEDROCK:
			return "step_stone"
		_:
			return "step_grass"

func _get_mine_sfx(bid: int) -> String:
	if bid == VoxelWorld.B.PRISM or (bid >= VoxelWorld.B.ORE_C and bid <= VoxelWorld.B.ORE_LI):
		return "mine_ore"
	if bid == VoxelWorld.B.LOG or bid == VoxelWorld.B.PLANKS or bid == VoxelWorld.B.CRAFT_TABLE or bid == VoxelWorld.B.CHEST or bid == VoxelWorld.B.BOOKSHELF or bid == VoxelWorld.B.CHAIR or bid == VoxelWorld.B.TABLE:
		return "mine_wood"
	if bid == VoxelWorld.B.GRASS or bid == VoxelWorld.B.DIRT or bid == VoxelWorld.B.SAND or bid == VoxelWorld.B.SNOW or bid == VoxelWorld.B.LEAVES or bid == VoxelWorld.B.AUTUMN_LEAVES or bid == VoxelWorld.B.PINE_LEAVES:
		return "mine_dirt"
	return "mine_stone"

func _block_to_drop_id(bid: int) -> int:
	if bid == VoxelWorld.B.GRASS:
		return VoxelWorld.B.DIRT
	if bid == VoxelWorld.B.CAMPFIRE:
		return 29
	if bid >= VoxelWorld.B.ORE_C and bid <= VoxelWorld.B.ORE_LI:
		return ElementsDB.get_ore_drop_id(bid)
	if bid == VoxelWorld.B.CRAFT_TABLE:
		return 90
	if bid == VoxelWorld.B.FURNACE:
		return 91
	if bid == VoxelWorld.B.CHEST:
		return 92
	if bid == VoxelWorld.B.BED:
		return 93
	if bid == VoxelWorld.B.LANTERN_BLK:
		return 94
	if bid == VoxelWorld.B.CHAIR:
		return 95
	if bid == VoxelWorld.B.TABLE:
		return 96
	if bid == VoxelWorld.B.GLASS:
		return 53
	if bid == VoxelWorld.B.TORCH:
		return 55
	if bid == VoxelWorld.B.PRISM_TORCH:
		return 56
	if bid == VoxelWorld.B.BOOKSHELF:
		return 109
	if bid == VoxelWorld.B.PATH:
		return VoxelWorld.B.STONE
	return bid

func _overlaps_player_aabb(cell: Vector3i) -> bool:
	# Verificación estricta AABB bloque vs hitbox del jugador (evita clipping al hacer pilares)
	var b_min := Vector3(float(cell.x), float(cell.y), float(cell.z))
	var b_max: Vector3 = b_min + Vector3.ONE
	var p_min := Vector3(global_position.x - 0.31, global_position.y + 0.02, global_position.z - 0.31)
	var p_max := Vector3(global_position.x + 0.31, global_position.y + 1.72, global_position.z + 0.31)
	return (b_min.x < p_max.x and b_max.x > p_min.x and
		b_min.y < p_max.y and b_max.y > p_min.y and
		b_min.z < p_max.z and b_max.z > p_min.z)

func get_build_shape_name() -> String:
	match current_build_shape:
		BuildShape.LOSA: return "Losa"
		BuildShape.LOSA_VERTICAL: return "Losa V"
		BuildShape.ESCALERA: return "Escalera"
		BuildShape.PILAR: return "Pilar"
		_: return "Bloque"

func cycle_build_shape() -> String:
	var next_i: int = (int(current_build_shape) + 1) % 5
	current_build_shape = next_i as BuildShape
	slab_mode = (current_build_shape == BuildShape.LOSA_VERTICAL)
	var sname: String = get_build_shape_name()
	GameState.play_sfx("pop")
	emit_signal("notify_corner", "Forma de construcción: %s" % sname)
	return sname

func trigger_cam_shake(amp: float = 0.055, dur: float = 0.13) -> void:
	_cam_shake_amp = maxf(_cam_shake_amp, amp)
	_cam_shake_t = maxf(_cam_shake_t, dur)

func trigger_place_or_use() -> void:
	if selected_slot < 0 or selected_slot >= inventory.size():
		return
	var it: Dictionary = inventory[selected_slot]
	var cnt: int = int(it.get("count", 0))
	var id: int = int(it.get("id", 0))

	# 1. Interacciones con entidades (Aldeanos) y bloques funcionales
	if world != null and ray != null:
		ray.target_position = Vector3(0.0, 0.0, -5.6)
		ray.force_raycast_update()
		if ray.is_colliding():
			var col_obj: Object = ray.get_collider()
			if col_obj is VoxelMob:
				var vm := col_obj as VoxelMob
				if vm.is_villager:
					GameState.play_sfx("pop")
					emit_signal("open_trade")
					return
				elif vm.mob_type == "orange_cat":
					var now_sit: bool = vm.toggle_sit()
					emit_signal("notify_corner", "Tomate se queda esperando aquí" if now_sit else "Tomate vuelve a seguirte")
					return
			else:
				var pt_c: Vector3 = ray.get_collision_point()
				var n_c: Vector3 = ray.get_collision_normal()
				var hit_cell := Vector3i(floori(pt_c.x - n_c.x * 0.05), floori(pt_c.y - n_c.y * 0.05), floori(pt_c.z - n_c.z * 0.05))
				var hit_bid: int = VoxelWorld.un_a(world.get_voxel(hit_cell))

				if hit_bid == VoxelWorld.B.FURNACE:
					GameState.play_sfx("pop")
					emit_signal("open_furnace")
					return
				elif hit_bid == VoxelWorld.B.CRAFT_TABLE:
					GameState.play_sfx("pop")
					emit_signal("open_craft")
					return
				elif hit_bid == VoxelWorld.B.CHEST:
					GameState.play_sfx("pop")
					emit_signal("open_chest", hit_cell)
					return
				elif hit_bid == VoxelWorld.B.BED:
					respawn_pos = Vector3(float(hit_cell.x) + 0.5, float(hit_cell.y) + 1.0, float(hit_cell.z) + 0.5)
					hp = minf(max_hp, hp + 30.0)
					emit_signal("vitals_changed", hp, hunger)
					GameState.play_sfx("sleep")
					if sky_ref != null and sky_ref.is_night():
						GameState.time_of_day = 0.25
						emit_signal("notify_corner", "Dormiste hasta el amanecer · Punto de reaparición guardado")
					else:
						emit_signal("notify_corner", "Punto de reaparición guardado en la cama")
					return
				elif hit_bid == VoxelWorld.B.CAMPFIRE:
					GameState.play_sfx("pop")
					emit_signal("open_furnace")
					return

	if not GameState.creative_mode and cnt <= 0:
		return

	# 2. Comer Carne Cruda (23) o Carne Asada (26)
	if id == 23 or id == 26 or id == 146:
		if hunger < 99.0 or hp < max_hp - 1.0:
			if not GameState.creative_mode:
				it["count"] = cnt - 1
			hunger = minf(100.0, hunger + (48.0 if id == 26 else (38.0 if id == 146 else 22.0)))
			hp = minf(max_hp, hp + (36.0 if id == 26 else (24.0 if id == 146 else 12.0)))
			GameState.play_sfx("eat")
			emit_signal("vitals_changed", hp, hunger)
			emit_signal("inventory_changed")
			_sync_hand_visual()
		return

	# 2b. Piedra de Hogar (ID 155): teletransporte al punto de reaparición (120s cooldown)
	if id == 155:
		if recall_cd > 0.0 and not GameState.creative_mode:
			emit_signal("notify_corner", "Piedra de Hogar recargando (%ds)" % ceili(recall_cd))
			return
		recall_cd = 120.0
		if world != null:
			world.spawn_block_particles(global_position + Vector3(0.0, 0.9, 0.0), Color("#7896FF"), 16)
		var safe_home: Vector3 = world.ensure_safe_respawn(respawn_pos) if world != null else respawn_pos
		global_position = safe_home
		velocity = Vector3.ZERO
		_fall_start_y = safe_home.y
		if world != null:
			world.spawn_block_particles(respawn_pos + Vector3(0.0, 0.9, 0.0), Color("#78FFF6"), 18)
		GameState.play_sfx("magic")
		emit_signal("notify_corner", "Piedra de Hogar activada · Regreso al hogar (120s)")
		return

	# 3. Colocar bloques, muebles funcionales y losas verticales
	var place_block_id: int = _item_to_block_id(id)
	if place_block_id == 0 or world == null or ray == null or camera == null:
		return

	ray.force_raycast_update()
	if not ray.is_colliding():
		return
	var col_p: Object = ray.get_collider()
	if col_p is VoxelMob:
		return

	var pt: Vector3 = ray.get_collision_point()
	var n: Vector3 = ray.get_collision_normal()
	var inside := Vector3i(floori(pt.x - n.x * 0.05), floori(pt.y - n.y * 0.05), floori(pt.z - n.z * 0.05))
	var existing: int = world.get_voxel(inside)
	var es: int = VoxelWorld.un_s(existing)
	var ea: int = VoxelWorld.un_a(existing)
	var is_functional: bool = (place_block_id == VoxelWorld.B.CAMPFIRE or place_block_id >= VoxelWorld.B.CRAFT_TABLE)

	# Fusionar 2 losas verticales distintas en un mismo bloque
	if not is_functional and es >= VoxelWorld.Shape.V_NORTH and es <= VoxelWorld.Shape.V_EAST:
		var merged: int = 0
		if es == VoxelWorld.Shape.V_NORTH:
			merged = VoxelWorld.pack_v(ea, place_block_id, VoxelWorld.Shape.DUAL_NS)
		elif es == VoxelWorld.Shape.V_SOUTH:
			merged = VoxelWorld.pack_v(place_block_id, ea, VoxelWorld.Shape.DUAL_NS)
		elif es == VoxelWorld.Shape.V_WEST:
			merged = VoxelWorld.pack_v(ea, place_block_id, VoxelWorld.Shape.DUAL_WE)
		elif es == VoxelWorld.Shape.V_EAST:
			merged = VoxelWorld.pack_v(place_block_id, ea, VoxelWorld.Shape.DUAL_WE)
		world.set_voxel(inside, merged, true)
		if not GameState.creative_mode:
			it["count"] = cnt - 1
		if fp_hand != null:
			fp_hand.trigger_swing()
		GameState.play_sfx("place")
		emit_signal("inventory_changed")
		_sync_hand_visual()
		return

	var place := Vector3i(floori(pt.x + n.x * 0.05), floori(pt.y + n.y * 0.05), floori(pt.z + n.z * 0.05))
	var is_torch_blk: bool = (place_block_id == VoxelWorld.B.TORCH or place_block_id == VoxelWorld.B.PRISM_TORCH)
	if not is_torch_blk and _overlaps_player_aabb(place):
		return

	var shape: int = VoxelWorld.Shape.FULL
	if is_torch_blk:
		if n.y < -0.5:
			return
		elif n.y > 0.5:
			shape = VoxelWorld.Shape.FULL
		elif n.z > 0.5:
			shape = VoxelWorld.Shape.V_NORTH
		elif n.z < -0.5:
			shape = VoxelWorld.Shape.V_SOUTH
		elif n.x > 0.5:
			shape = VoxelWorld.Shape.V_WEST
		elif n.x < -0.5:
			shape = VoxelWorld.Shape.V_EAST
	elif not is_functional:
		var active_shape: BuildShape = BuildShape.LOSA_VERTICAL if (slab_mode and current_build_shape == BuildShape.BLOQUE) else current_build_shape
		if active_shape == BuildShape.LOSA_VERTICAL:
			var fwd: Vector3 = -camera.global_transform.basis.z
			if absf(fwd.x) > absf(fwd.z):
				shape = VoxelWorld.Shape.V_WEST if fwd.x > 0.0 else VoxelWorld.Shape.V_EAST
			else:
				shape = VoxelWorld.Shape.V_NORTH if fwd.z > 0.0 else VoxelWorld.Shape.V_SOUTH
		elif active_shape == BuildShape.LOSA:
			shape = VoxelWorld.Shape.SLAB_BOTTOM
		elif active_shape == BuildShape.ESCALERA:
			shape = VoxelWorld.Shape.STAIRS_N
		elif active_shape == BuildShape.PILAR:
			shape = VoxelWorld.Shape.PILLAR

	world.set_voxel(place, VoxelWorld.pack_v(place_block_id, 0, shape), true)
	if place_block_id == VoxelWorld.B.FURNACE or place_block_id == VoxelWorld.B.CAMPFIRE:
		advance_mission(2)
	if not GameState.creative_mode:
		it["count"] = cnt - 1
	if fp_hand != null:
		fp_hand.trigger_swing()
	GameState.play_sfx("place")
	emit_signal("inventory_changed")
	_sync_hand_visual()

func add_item(id: int, qty: int) -> void:
	if id <= 0 or qty <= 0:
		return
	for it in inventory:
		if int(it.get("id", -1)) == id and int(it.get("count", 0)) > 0:
			it["count"] = int(it.get("count", 0)) + qty
			emit_signal("inventory_changed")
			_sync_hand_visual()
			return
	for i in range(inventory.size()):
		if int(inventory[i].get("count", 0)) <= 0:
			inventory[i] = { "id": id, "count": qty }
			emit_signal("inventory_changed")
			_sync_hand_visual()
			return

func count_item(id: int) -> int:
	if GameState.creative_mode:
		return 99
	var t: int = 0
	for it in inventory:
		if int(it.get("id", -1)) == id:
			t += int(it.get("count", 0))
	return t

func consume_item(id: int, qty: int) -> void:
	if GameState.creative_mode:
		return
	var rem: int = qty
	for it in inventory:
		if int(it.get("id", -1)) == id and rem > 0:
			var cur: int = int(it.get("count", 0))
			var take: int = mini(cur, rem)
			it["count"] = cur - take
			rem -= take
	emit_signal("inventory_changed")
	_sync_hand_visual()

func take_player_damage(amt: float, knock: Vector3 = Vector3.ZERO) -> void:
	if GameState.creative_mode:
		return
	if _dash_invuln_t > 0.0:
		if world != null:
			world.spawn_block_particles(global_position + Vector3(0.0, 0.9, 0.0), Color("#B8F4FF"), 6)
		return
	var final_amt: float = amt
	var final_knock: Vector3 = knock
	var blocked_hit: bool = false
	if is_blocking and has_shield_available():
		var is_frontal: bool = true
		if knock.length_squared() > 0.001:
			var fwd_p: Vector3 = -transform.basis.z
			fwd_p.y = 0.0
			var kn_flat := Vector3(knock.x, 0.0, knock.z)
			if fwd_p.length_squared() > 0.001 and kn_flat.length_squared() > 0.001:
				is_frontal = fwd_p.normalized().dot(-kn_flat.normalized()) > -0.18
		if is_frontal:
			blocked_hit = true
			final_amt *= 0.30
			final_knock *= 0.32
	elif equipped_shield == 88:
		final_amt *= 0.86
	final_amt *= (1.0 - _get_armor_reduction())
	hp = maxf(0.0, hp - final_amt)
	velocity.x += final_knock.x * 5.0
	velocity.z += final_knock.z * 5.0
	velocity.y = maxf(velocity.y, 2.2 if blocked_hit else 3.2)
	if blocked_hit:
		GameState.play_sfx("shield_block")
		trigger_cam_shake(0.048, 0.11)
		if world != null and camera != null:
			var sp_pos: Vector3 = camera.global_position + (-camera.global_transform.basis.z) * 0.85
			world.spawn_block_particles(sp_pos, Color("#FFE278"), 12)
	else:
		GameState.play_sfx("hit")
		trigger_cam_shake(0.09, 0.18)
	emit_signal("player_damaged", final_amt)
	emit_signal("vitals_changed", hp, hunger)
	if hp <= 0.0:
		hp = max_hp
		hunger = 80.0
		stop_mine()
		var safe_sp: Vector3 = world.ensure_safe_respawn(respawn_pos) if world != null else respawn_pos
		global_position = safe_sp
		velocity = Vector3.ZERO
		_fall_start_y = safe_sp.y
		_was_on_floor = false
		emit_signal("vitals_changed", hp, hunger)
		emit_signal("notify_corner", "Has reaparecido en tu punto seguro")

func _unhandled_input(event: InputEvent) -> void:
	if head == null:
		return
	if event is InputEventScreenTouch:
		var ev_touch := event as InputEventScreenTouch
		var sw: float = get_viewport().get_visible_rect().size.x
		if ev_touch.pressed and ev_touch.position.x > sw * 0.34 and _look_touch_id == -1:
			_look_touch_id = ev_touch.index
		elif not ev_touch.pressed and ev_touch.index == _look_touch_id:
			_look_touch_id = -1
	elif event is InputEventScreenDrag:
		var ev_drag := event as InputEventScreenDrag
		if ev_drag.index == _look_touch_id:
			rotate_y(-ev_drag.relative.x * GameState.touch_sensitivity)
			head.rotation.x = clampf(head.rotation.x - ev_drag.relative.y * GameState.touch_sensitivity, deg_to_rad(-82.0), deg_to_rad(82.0))

func _physics_process(delta: float) -> void:
	if head == null:
		return
	var target_eye: float = 1.24 if is_crouching else 1.54
	head.position.y = lerpf(head.position.y, target_eye, minf(1.0, delta * 12.0))

	# Detectar natación SOLO en agua real de superficie (nunca en túneles subterráneos secos)
	is_in_water = false
	if not is_flying and world != null:
		var feet_c := Vector3i(floori(global_position.x), floori(global_position.y + 0.25), floori(global_position.z))
		var waist_c := Vector3i(floori(global_position.x), floori(global_position.y + 0.95), floori(global_position.z))
		is_in_water = world.is_water_at(feet_c) or world.is_water_at(waist_c)
	if is_in_water and not _was_in_water:
		GameState.play_sfx("splash")
	_was_in_water = is_in_water
	# Red de seguridad sobre Bedrock (y=0..1 -> superficie sólida en y=2.0 sin rebote)
	if global_position.y < 1.85:
		global_position.y = 2.02
		velocity.y = maxf(0.0, velocity.y)

	# Micro-temblor sutil de cámara en críticos, golpes fuertes y rotura de bloques
	if camera != null:
		if _cam_shake_t > 0.0:
			_cam_shake_t = maxf(0.0, _cam_shake_t - delta)
			var s_mag: float = _cam_shake_amp * clampf(_cam_shake_t * 7.5, 0.0, 1.0)
			camera.position = Vector3(randf_range(-s_mag, s_mag), randf_range(-s_mag, s_mag), 0.0)
			if _cam_shake_t <= 0.0:
				_cam_shake_amp = 0.0
				camera.position = Vector3.ZERO
		elif camera.position != Vector3.ZERO:
			camera.position = camera.position.lerp(Vector3.ZERO, minf(1.0, delta * 24.0))

	if is_flying:
		var vy: float = 0.0
		if fly_up_held:
			vy = 6.4
		elif fly_down_held or is_crouching:
			vy = -6.4
		velocity.y = lerpf(velocity.y, vy, minf(1.0, delta * 10.0))
	elif is_in_water:
		# Física de nado fluida: flotabilidad suave + impulso al subir o salir a la orilla
		_fall_start_y = global_position.y
		_was_on_floor = true
		if fly_up_held:
			var head_above: bool = world != null and not world.is_water_at(Vector3i(floori(global_position.x), floori(global_position.y + 1.15), floori(global_position.z)))
			if is_on_wall() and head_above:
				velocity.y = maxf(velocity.y, 6.8)
			else:
				velocity.y = lerpf(velocity.y, 5.2, minf(1.0, delta * 9.0))
		elif is_crouching:
			velocity.y = lerpf(velocity.y, -2.8, minf(1.0, delta * 6.0))
		else:
			velocity.y = lerpf(velocity.y, -0.35, minf(1.0, delta * 4.2))
	else:
		if not is_on_floor():
			if _was_on_floor:
				_fall_start_y = global_position.y
			velocity.y -= GRAVITY * delta
		else:
			if not _was_on_floor:
				var fell: float = _fall_start_y - global_position.y
				if fell > 4.2:
					take_player_damage(floorf((fell - 3.8) * 9.0))
		_was_on_floor = is_on_floor()

	var inp: Vector2 = move_vec
	if inp == Vector2.ZERO and not OS.has_feature("mobile"):
		inp = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		if Input.is_action_just_pressed("ui_accept"):
			trigger_jump()

	_ranged_cd = maxf(0.0, _ranged_cd - delta)
	recall_cd = maxf(0.0, recall_cd - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	_dash_invuln_t = maxf(0.0, _dash_invuln_t - delta)
	_dash_boost_t = maxf(0.0, _dash_boost_t - delta)
	if _combo_window > 0.0:
		_combo_window = maxf(0.0, _combo_window - delta)
		if _combo_window <= 0.0:
			_combo_step = 0
	if mana < max_mana:
		mana = minf(max_mana, mana + 12.0 * delta)
		emit_signal("mana_changed", mana, max_mana)
	if is_on_floor():
		_can_double_jump = true
	var walk_v: float = WALK_SPEED * (1.25 if has_accessory(149) else 1.0) * (0.65 if is_blocking else 1.0)
	var dir: Vector3 = (transform.basis * Vector3(inp.x, 0.0, inp.y)).normalized()
	var spd: float = FLY_SPEED if is_flying else (SWIM_SPEED if is_in_water else (CROUCH_SPEED if is_crouching else walk_v))
	if _dash_boost_t > 0.0:
		velocity.x = lerpf(velocity.x, _dash_dir.x * 14.5, minf(1.0, delta * 18.0))
		velocity.z = lerpf(velocity.z, _dash_dir.z * 14.5, minf(1.0, delta * 18.0))
	else:
		var accel: float = 14.0 if (is_on_floor() or is_flying) else (6.0 if is_in_water else 4.5)
		velocity.x = lerpf(velocity.x, dir.x * spd, minf(1.0, accel * delta))
		velocity.z = lerpf(velocity.z, dir.z * spd, minf(1.0, accel * delta))

	move_and_slide()

	if not is_flying and not is_in_water and is_on_floor() and is_on_wall() and not is_crouching and dir.length() > 0.35:
		velocity.y = JUMP_VELOCITY * 0.92

	# Pasos procedurales / nado y hambre
	var hspd: float = Vector2(velocity.x, velocity.z).length()
	if (is_on_floor() or is_in_water) and hspd > 0.6:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.55 if is_in_water else (0.42 if not is_crouching else 0.60)
			if is_in_water:
				GameState.play_sfx("swim")
			else:
				GameState.play_sfx(_get_footstep_sfx())
		if not GameState.creative_mode:
			hunger = maxf(0.0, hunger - delta * 0.10)
	if not GameState.creative_mode and hunger > 70.0 and hp < max_hp:
		hp = minf(max_hp, hp + delta * 1.2)

	if fp_hand != null:
		fp_hand.update_hand(delta, hspd, is_on_floor() or is_in_water)
	_update_highlight()
	_update_mining(delta)

	_save_timer += delta
	if _save_timer >= 60.0:
		_save_timer = 0.0
		emit_signal("vitals_changed", hp, hunger)
		save_progress(true)

func _update_highlight() -> void:
	if highlight_wire == null or ray == null or world == null:
		return
	ray.target_position = Vector3(0.0, 0.0, -5.6)
	ray.force_raycast_update()
	if ray.is_colliding():
		var col: Object = ray.get_collider()
		if not (col is VoxelMob):
			var pt: Vector3 = ray.get_collision_point()
			var n: Vector3 = ray.get_collision_normal()
			var cell := Vector3i(floori(pt.x - n.x * 0.05), floori(pt.y - n.y * 0.05), floori(pt.z - n.z * 0.05))
			if VoxelWorld.un_a(world.get_voxel(cell)) != VoxelWorld.B.AIR:
				highlight_wire.visible = true
				highlight_wire.global_position = Vector3(float(cell.x) + 0.5, float(cell.y) + 0.5, float(cell.z) + 0.5)
				return
	highlight_wire.visible = false

func _update_mining(delta: float) -> void:
	if not is_mining or world == null or ray == null:
		return
	ray.target_position = Vector3(0.0, 0.0, -5.6)
	ray.force_raycast_update()
	if not ray.is_colliding():
		stop_mine()
		return
	var col_m: Object = ray.get_collider()
	if col_m is VoxelMob:
		stop_mine()
		return
	var pt: Vector3 = ray.get_collision_point()
	var n: Vector3 = ray.get_collision_normal()
	var cell := Vector3i(floori(pt.x - n.x * 0.05), floori(pt.y - n.y * 0.05), floori(pt.z - n.z * 0.05))
	var v: int = world.get_voxel(cell)
	var id: int = VoxelWorld.un_a(v)
	if id == VoxelWorld.B.AIR or id == VoxelWorld.B.WATER:
		stop_mine()
		return
	if id == VoxelWorld.B.BEDROCK or cell.y <= 1:
		emit_signal("notify_corner", "Lecho de Roca (Bedrock) indestructible")
		stop_mine()
		return

	var sel_id: int = int(inventory[selected_slot].get("id", 0))
	var sel_cnt: int = int(inventory[selected_slot].get("count", 0))
	var has_item: bool = sel_cnt > 0 or GameState.creative_mode

	if cell != _mine_cell:
		_mine_cell = cell
		_mine_prog = 0.0
		_mine_can_drop = true
		_mine_blocked = false
		_mine_bounce_cd = 0.0
		_mine_req_tier = 0
		if GameState.creative_mode:
			_mine_need = 0.08
		else:
			var info: Dictionary = VoxelWorld.BLOCK_INFO.get(id, VoxelWorld.BLOCK_INFO[3])
			var hard: float = float(info.get("hard", 1.5))
			var req_tier: int = int(info.get("min_tier", 0))
			var pref_tool: String = str(info.get("tool", "hand"))
			_mine_req_tier = req_tier
			var mult: float = 1.0
			if pref_tool == "axe":
				mult = _get_axe_speed(sel_id) if has_item else 1.0
				_mine_need = maxf(0.18, hard / (mult * get_rpg_mine_mult()))
			elif pref_tool == "shovel":
				mult = _get_shovel_speed(sel_id) if has_item else 1.0
				_mine_need = maxf(0.15, hard / (mult * get_rpg_mine_mult()))
			elif pref_tool == "pick":
				var cur_tier: int = _get_pick_tier(sel_id) if has_item else 0
				if cur_tier < req_tier:
					_mine_can_drop = false
					_mine_blocked = true
					_mine_need = 999.0
				else:
					mult = _get_pick_speed(sel_id) if has_item else 1.0
					_mine_need = maxf(0.20, hard / (mult * get_rpg_mine_mult()))
			else:
				_mine_need = maxf(0.20, hard)

	if _mine_blocked:
		if crack_overlay != null:
			crack_overlay.visible = false
		emit_signal("mining_progress", 0.0)
		_mine_bounce_cd -= delta
		if _mine_bounce_cd <= 0.0:
			_mine_bounce_cd = 0.60
			if fp_hand != null:
				fp_hand.trigger_swing()
			GameState.play_sfx("hit")
			if _mine_warned_cell != cell:
				_mine_warned_cell = cell
				emit_signal("notify_corner", "Requiere Pico de %s o superior" % _tier_name(_mine_req_tier))
		return

	_mine_prog += delta
	_mine_tick -= delta
	if _mine_tick <= 0.0:
		_mine_tick = 0.22 if _mine_can_drop else 0.30
		if fp_hand != null:
			fp_hand.trigger_swing()
		GameState.play_sfx(_get_mine_sfx(id))

	var pct: float = clampf(_mine_prog / _mine_need, 0.0, 1.0)
	if crack_overlay != null and crack_mat != null:
		crack_overlay.visible = true
		crack_overlay.global_position = Vector3(float(cell.x) + 0.5, float(cell.y) + 0.5, float(cell.z) + 0.5)
		crack_mat.albedo_color = Color(0.08, 0.07, 0.1, pct * 0.68) if _mine_can_drop else Color(0.45, 0.10, 0.10, pct * 0.58)
	emit_signal("mining_progress", pct)

	if _mine_prog >= _mine_need:
		var break_pos := Vector3(float(cell.x) + 0.5, float(cell.y) + 0.5, float(cell.z) + 0.5)
		world.break_plant_above(cell, self)
		world.set_voxel(cell, 0, true)
		trigger_cam_shake(0.025, 0.07)
		var drop_id: int = _block_to_drop_id(id)
		var b_col: Color = TexFactory.get_item_color(drop_id)
		world.spawn_block_particles(break_pos, b_col, 12)
		GameState.play_sfx("break")

		if not GameState.creative_mode:
			if _mine_can_drop:
				world.spawn_drop(drop_id, 1, break_pos, self)
				if id == VoxelWorld.B.PRISM:
					add_xp(25)
				elif id >= VoxelWorld.B.ORE_C and id <= VoxelWorld.B.ORE_LI:
					add_xp(14)
				if id == VoxelWorld.B.LEAVES and randf() < 0.35:
					world.spawn_drop(23, 1, break_pos + Vector3(0.2, 0.0, 0.0), self)
			else:
				emit_signal("notify_corner", "Sin botín · Requiere Pico de %s o superior" % _tier_name(_mine_req_tier))
			hunger = maxf(0.0, hunger - 0.42)
			emit_signal("vitals_changed", hp, hunger)

		# Tala estilo Minecraft (solo rompe el tronco picado + decaimiento lento de hojas huérfanas sin freeze)
		if id == VoxelWorld.B.LOG:
			advance_mission(1)
			world.queue_leaf_decay_around(cell)

		_mine_prog = 0.0
		_mine_cell = Vector3i(-999, -999, -999)
		if crack_overlay != null:
			crack_overlay.visible = false
		emit_signal("mining_progress", 0.0)

func sort_inventory() -> void:
	# Agrupa pilas duplicadas y ordena la mochila (slots 9..35) por categoría e ID sin tocar la hotbar (0..8)
	var merged: Dictionary = {}
	for i in range(HOTBAR_SIZE, inventory.size()):
		var it: Dictionary = inventory[i]
		var iid: int = int(it.get("id", 0))
		var cnt: int = int(it.get("count", 0))
		if iid > 0 and cnt > 0:
			merged[iid] = int(merged.get(iid, 0)) + cnt
		inventory[i] = { "id": 0, "count": 0 }
	var ids: Array[int] = []
	for k_raw in merged.keys():
		ids.append(int(k_raw))
	ids.sort()
	var idx: int = HOTBAR_SIZE
	for iid_s: int in ids:
		if idx >= inventory.size():
			break
		inventory[idx] = { "id": iid_s, "count": int(merged[iid_s]) }
		idx += 1
	GameState.play_sfx("pop")
	emit_signal("inventory_changed")
	emit_signal("notify_corner", "Mochila ordenada")

func quick_stack_to_nearby_chests() -> int:
	if world == null:
		return 0
	var nearby: Array[Vector3i] = world.find_nearby_chests(global_position, 6.0)
	if nearby.is_empty():
		emit_signal("notify_corner", "No hay cofres a menos de 6 bloques")
		return 0
	var moved_total: int = 0
	for cell: Vector3i in nearby:
		var c_arr: Array = world.get_chest_items(cell)
		var chest_ids: Dictionary = {}
		for ci_raw in c_arr:
			if ci_raw is Dictionary:
				var ci: Dictionary = ci_raw
				if int(ci.get("count", 0)) > 0:
					chest_ids[int(ci.get("id", 0))] = true
		if chest_ids.is_empty():
			continue
		# Solo mueve desde mochila (9..35), NUNCA toca la hotbar (0..8)
		for i in range(HOTBAR_SIZE, inventory.size()):
			var it: Dictionary = inventory[i]
			var iid: int = int(it.get("id", 0))
			var cnt: int = int(it.get("count", 0))
			if iid <= 0 or cnt <= 0 or not chest_ids.has(iid):
				continue
			var stacked: bool = false
			for ci_raw2 in c_arr:
				if ci_raw2 is Dictionary:
					var ci2: Dictionary = ci_raw2
					if int(ci2.get("id", 0)) == iid:
						ci2["count"] = int(ci2.get("count", 0)) + cnt
						stacked = true
						break
			if not stacked and c_arr.size() < 20:
				c_arr.append({ "id": iid, "count": cnt })
				stacked = true
			if stacked:
				moved_total += cnt
				inventory[i] = { "id": 0, "count": 0 }
	if moved_total > 0:
		GameState.play_sfx("craft")
		emit_signal("inventory_changed")
		emit_signal("notify_corner", "Guardado rápido: %d ítems en cofres cercanos" % moved_total)
	else:
		emit_signal("notify_corner", "Sin coincidencias en cofres cercanos")
	return moved_total

func save_progress(silent: bool = false) -> void:
	if world == null:
		return
	var cat_pos: Vector3 = saved_tomate_pos
	var cat_sit: bool = saved_tomate_sitting
	var cat_node: Node = get_tree().get_first_node_in_group("companion_cat")
	if cat_node is VoxelMob:
		var cm := cat_node as VoxelMob
		cat_pos = cm.global_position
		cat_sit = cm.is_sitting
	var d: Dictionary = {
		"pos": global_position,
		"respawn": respawn_pos,
		"yaw": rotation.y,
		"hp": hp,
		"max_hp": max_hp,
		"hunger": hunger,
		"rpg_level": rpg_level,
		"rpg_xp": rpg_xp,
		"tomate_pos": cat_pos,
		"tomate_sitting": cat_sit,
		"mission": mission_step,
		"time": GameState.time_of_day,
		"creative": GameState.creative_mode,
		"inv": inventory,
		"accessories": accessories,
		"equipped_armor": equipped_armor,
		"equipped_shield": equipped_shield,
		"day_count": GameState.day_count,
		"bestiary_kills": GameState.bestiary_kills,
		"edits": world.world_edits,
		"chests": world.chest_storage
	}
	GameState.save_world_data(d)
	if not silent:
		emit_signal("notify_corner", "Mundo guardado")

func load_progress() -> bool:
	var d: Dictionary = GameState.load_world_data()
	if d.is_empty():
		return false
	if world != null and d.has("edits") and d["edits"] is Dictionary:
		world.world_edits = d["edits"]
	if world != null and d.has("chests") and d["chests"] is Dictionary:
		world.chest_storage = d["chests"]
	if d.has("pos") and d["pos"] is Vector3:
		var lp: Vector3 = d["pos"]
		if is_finite(lp.x) and is_finite(lp.y) and is_finite(lp.z) and lp.y >= 1.5 and lp.y < 120.0:
			global_position = lp
	if d.has("respawn") and d["respawn"] is Vector3:
		var rp: Vector3 = d["respawn"]
		if is_finite(rp.x) and is_finite(rp.y) and is_finite(rp.z) and rp.y >= 1.5 and rp.y < 120.0:
			respawn_pos = rp
	if d.has("yaw"):
		rotation.y = float(d["yaw"])
	if d.has("hp"):
		hp = float(d["hp"])
	if d.has("hunger"):
		hunger = float(d["hunger"])
	if d.has("mission"):
		mission_step = int(d["mission"])
	if d.has("time"):
		GameState.time_of_day = float(d["time"])
	if d.has("creative"):
		GameState.creative_mode = bool(d["creative"])
	if d.has("equipped_armor") and d["equipped_armor"] is Dictionary:
		var ea_raw: Dictionary = d["equipped_armor"]
		for sk_l: String in ["head", "chest", "legs", "feet"]:
			equipped_armor[sk_l] = int(ea_raw.get(sk_l, 0))
	if d.has("equipped_shield"):
		equipped_shield = int(d["equipped_shield"])
	if d.has("day_count"):
		GameState.day_count = maxi(1, int(d["day_count"]))
	if d.has("bestiary_kills") and d["bestiary_kills"] is Dictionary:
		GameState.bestiary_kills = d["bestiary_kills"]
	if d.has("accessories") and d["accessories"] is Array:
		var a_raw: Array = d["accessories"]
		accessories = [0, 0, 0]
		for ai in range(mini(3, a_raw.size())):
			accessories[ai] = int(a_raw[ai])
	if d.has("inv") and d["inv"] is Array:
		inventory.clear()
		for item_raw in d["inv"]:
			if item_raw is Dictionary:
				inventory.append(item_raw)
		while inventory.size() < INV_SIZE:
			inventory.append({ "id": 0, "count": 0 })
	if d.has("rpg_level"):
		rpg_level = maxi(1, int(d["rpg_level"]))
		max_hp = 100.0 + float(rpg_level - 1) * 10.0
	if d.has("max_hp"):
		max_hp = maxf(100.0, float(d["max_hp"]))
	if d.has("rpg_xp"):
		rpg_xp = maxi(0, int(d["rpg_xp"]))
	if d.has("tomate_pos") and d["tomate_pos"] is Vector3:
		saved_tomate_pos = d["tomate_pos"]
	if d.has("tomate_sitting"):
		saved_tomate_sitting = bool(d["tomate_sitting"])
	emit_signal("vitals_changed", hp, hunger)
	emit_signal("rpg_changed", rpg_level, rpg_xp, get_xp_needed())
	emit_signal("inventory_changed")
	emit_signal("mission_updated", get_mission_text())
	_sync_hand_visual()
	return true
