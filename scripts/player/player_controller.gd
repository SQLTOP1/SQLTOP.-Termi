extends CharacterBody3D
class_name PlayerController

signal vitals_changed(hp: float, hunger: float)
signal inventory_changed()
signal notify_corner(msg: String)
signal mining_progress(pct: float)

const WALK_SPEED := 5.2
const CROUCH_SPEED := 2.6
const JUMP_VELOCITY := 8.3
const GRAVITY := 24.0

var world: VoxelWorld = null
var head: Node3D = null
var camera: Camera3D = null
var ray: RayCast3D = null
var fp_hand: FirstPersonHand = null
var crack_overlay: MeshInstance3D = null
var crack_mat: StandardMaterial3D = null

var move_vec: Vector2 = Vector2.ZERO
var is_crouching: bool = false
var slab_mode: bool = false
var hp: float = 100.0
var hunger: float = 100.0
var _fall_start_y: float = 15.0
var _was_on_floor: bool = false

# Inventario real de supervivencia (7 slots en hotbar)
# id < 20 = bloque VoxelWorld.B; id 20 = Pico, 21 = Antorcha, 22 = Linterna, 23 = Carne/Baya
var inventory: Array[Dictionary] = [
	{ "id": 20, "count": 1 }, # Pico de Piedra
	{ "id": 21, "count": 4 }, # Antorchas
	{ "id": 5,  "count": 12 }, # Madera
	{ "id": 3,  "count": 8 }, # Piedra
	{ "id": 23, "count": 4 }, # Comida
	{ "id": 2,  "count": 0 }, # Tierra
	{ "id": 4,  "count": 0 }  # Tronco
]
var selected_slot: int = 0

var is_mining: bool = false
var _mine_cell := Vector3i(-999, -999, -999)
var _mine_prog: float = 0.0
var _mine_need: float = 1.0
var _mine_tick: float = 0.0
var _save_timer: float = 0.0
var _look_touch_id: int = -1

func _ready() -> void:
	add_to_group("player")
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
	ray.target_position = Vector3(0.0, 0.0, -5.2)
	ray.collision_mask = 1 | 2
	camera.add_child(ray)

	fp_hand = FirstPersonHand.new()
	camera.add_child(fp_hand)

	# Overlay 3D de grietas progresivas al minar
	crack_overlay = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.016, 1.016, 1.016)
	crack_overlay.mesh = bm
	crack_mat = StandardMaterial3D.new()
	crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crack_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	crack_mat.albedo_color = Color(0.08, 0.07, 0.1, 0.0)
	crack_overlay.material_override = crack_mat
	crack_overlay.visible = false
	crack_overlay.top_level = true
	add_child(crack_overlay)

	_sync_hand_visual()

func get_hand_light_range() -> float:
	return fp_hand.active_light_range if fp_hand != null else 0.0

func set_joystick(vec: Vector2) -> void:
	move_vec = vec.limit_length(1.0)

func toggle_crouch() -> bool:
	is_crouching = not is_crouching
	return is_crouching

func toggle_slab_mode() -> bool:
	slab_mode = not slab_mode
	return slab_mode

func select_slot(idx: int) -> void:
	selected_slot = clampi(idx, 0, maxi(0, inventory.size() - 1))
	_sync_hand_visual()
	emit_signal("inventory_changed")

func _sync_hand_visual() -> void:
	if fp_hand == null or selected_slot < 0 or selected_slot >= inventory.size():
		return
	var it: Dictionary = inventory[selected_slot]
	if int(it.get("count", 0)) <= 0:
		fp_hand.set_held_item("none", Color.WHITE)
		return
	var id: int = int(it.get("id", 0))
	if id == 20:
		fp_hand.set_held_item("pickaxe", Color("#7B8CA6"))
	elif id == 21:
		fp_hand.set_held_item("torch", Color("#F4B942"))
	elif id == 22:
		fp_hand.set_held_item("lantern", Color("#2EC4B6"))
	elif id == 23:
		fp_hand.set_held_item("food", Color("#D64550"))
	else:
		var info: Dictionary = VoxelWorld.BLOCK_INFO.get(id, VoxelWorld.BLOCK_INFO[3])
		var col: Color = info["color"]
		fp_hand.set_held_item("block", col)

func trigger_jump() -> void:
	if is_on_floor():
		velocity.y = JUMP_VELOCITY
		GameState.play_tone(210.0, 360.0, 0.08, 0.14)

func start_mine_or_attack() -> void:
	if ray == null or camera == null:
		return
	ray.force_raycast_update()
	if ray.is_colliding():
		var col: Object = ray.get_collider()
		if col != null and col.has_method("take_damage"):
			var sel_id: int = int(inventory[selected_slot].get("id", 0))
			var sel_cnt: int = int(inventory[selected_slot].get("count", 0))
			var dmg: float = 34.0 if (sel_id == 20 and sel_cnt > 0) else 18.0
			var push: Vector3 = -camera.global_transform.basis.z
			push.y = 0.0
			col.call("take_damage", dmg, push.normalized())
			if fp_hand != null:
				fp_hand.trigger_swing()
			return
	is_mining = true

func stop_mine() -> void:
	is_mining = false
	_mine_prog = 0.0
	if crack_overlay != null:
		crack_overlay.visible = false
	emit_signal("mining_progress", 0.0)

func trigger_place_or_use() -> void:
	if selected_slot < 0 or selected_slot >= inventory.size():
		return
	var it: Dictionary = inventory[selected_slot]
	var cnt: int = int(it.get("count", 0))
	if cnt <= 0:
		return
	var id: int = int(it.get("id", 0))
	# Comer comida en Supervivencia
	if id == 23:
		if hunger < 99.0 or hp < 99.0:
			it["count"] = cnt - 1
			hunger = minf(100.0, hunger + 28.0)
			hp = minf(100.0, hp + 16.0)
			GameState.play_tone(320.0, 210.0, 0.08, 0.18)
			emit_signal("vitals_changed", hp, hunger)
			emit_signal("inventory_changed")
			_sync_hand_visual()
		return
	if id >= 20 or world == null or ray == null or camera == null:
		return

	ray.force_raycast_update()
	if not ray.is_colliding():
		return
	var pt: Vector3 = ray.get_collision_point()
	var n: Vector3 = ray.get_collision_normal()
	var inside := Vector3i(floori(pt.x - n.x * 0.05), floori(pt.y - n.y * 0.05), floori(pt.z - n.z * 0.05))
	var existing: int = world.get_voxel(inside)
	var es: int = VoxelWorld.un_s(existing)
	var ea: int = VoxelWorld.un_a(existing)

	# Fusionar 2 losas verticales distintas en un mismo bloque
	if es >= VoxelWorld.Shape.V_NORTH and es <= VoxelWorld.Shape.V_EAST:
		var merged: int = 0
		if es == VoxelWorld.Shape.V_NORTH:
			merged = VoxelWorld.pack_v(ea, id, VoxelWorld.Shape.DUAL_NS)
		elif es == VoxelWorld.Shape.V_SOUTH:
			merged = VoxelWorld.pack_v(id, ea, VoxelWorld.Shape.DUAL_NS)
		elif es == VoxelWorld.Shape.V_WEST:
			merged = VoxelWorld.pack_v(ea, id, VoxelWorld.Shape.DUAL_WE)
		elif es == VoxelWorld.Shape.V_EAST:
			merged = VoxelWorld.pack_v(id, ea, VoxelWorld.Shape.DUAL_WE)
		world.set_voxel(inside, merged, true)
		it["count"] = cnt - 1
		if fp_hand != null:
			fp_hand.trigger_swing()
		GameState.play_tone(240.0, 140.0, 0.07, 0.18)
		emit_signal("inventory_changed")
		_sync_hand_visual()
		return

	var place := Vector3i(floori(pt.x + n.x * 0.05), floori(pt.y + n.y * 0.05), floori(pt.z + n.z * 0.05))
	# Evitar colocar bloque dentro del cuerpo del jugador
	if Vector3(float(place.x) + 0.5, float(place.y) + 0.5, float(place.z) + 0.5).distance_to(global_position + Vector3(0.0, 0.9, 0.0)) < 0.85:
		return

	var shape: int = VoxelWorld.Shape.FULL
	if slab_mode:
		var fwd: Vector3 = -camera.global_transform.basis.z
		if absf(fwd.x) > absf(fwd.z):
			shape = VoxelWorld.Shape.V_WEST if fwd.x > 0.0 else VoxelWorld.Shape.V_EAST
		else:
			shape = VoxelWorld.Shape.V_NORTH if fwd.z > 0.0 else VoxelWorld.Shape.V_SOUTH

	world.set_voxel(place, VoxelWorld.pack_v(id, 0, shape), true)
	it["count"] = cnt - 1
	if fp_hand != null:
		fp_hand.trigger_swing()
	GameState.play_tone(200.0, 110.0, 0.07, 0.18)
	emit_signal("inventory_changed")
	_sync_hand_visual()

func add_item(id: int, qty: int) -> void:
	for it in inventory:
		if int(it.get("id", -1)) == id:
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
	var t: int = 0
	for it in inventory:
		if int(it.get("id", -1)) == id:
			t += int(it.get("count", 0))
	return t

func consume_item(id: int, qty: int) -> void:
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
	hp = maxf(0.0, hp - amt)
	velocity.x += knock.x * 5.0
	velocity.z += knock.z * 5.0
	velocity.y = maxf(velocity.y, 3.2)
	GameState.play_tone(150.0, 62.0, 0.15, 0.24)
	emit_signal("vitals_changed", hp, hunger)
	if hp <= 0.0:
		hp = 100.0
		hunger = 80.0
		var gy: float = world.get_ground_y(8.5, 8.5) if world != null else 14.0
		global_position = Vector3(8.5, gy + 0.5, 8.5)
		velocity = Vector3.ZERO
		emit_signal("vitals_changed", hp, hunger)
		emit_signal("notify_corner", "Has reaparecido en el campamento")

func _unhandled_input(event: InputEvent) -> void:
	if head == null:
		return
	if event is InputEventScreenTouch:
		var ev_touch := event as InputEventScreenTouch
		var sw: float = get_viewport().get_visible_rect().size.x
		if ev_touch.pressed and ev_touch.position.x > sw * 0.35 and _look_touch_id == -1:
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

	if not is_on_floor():
		if _was_on_floor:
			_fall_start_y = global_position.y
		velocity.y -= GRAVITY * delta
	else:
		if not _was_on_floor:
			var fell: float = _fall_start_y - global_position.y
			if fell > 4.6:
				take_player_damage(floorf((fell - 4.0) * 9.0))
	_was_on_floor = is_on_floor()

	var inp: Vector2 = move_vec
	if inp == Vector2.ZERO and not OS.has_feature("mobile"):
		inp = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		if Input.is_action_just_pressed("ui_accept"):
			trigger_jump()

	var dir: Vector3 = (transform.basis * Vector3(inp.x, 0.0, inp.y)).normalized()
	var spd: float = CROUCH_SPEED if is_crouching else WALK_SPEED
	var accel: float = 14.0 if is_on_floor() else 4.5
	velocity.x = lerpf(velocity.x, dir.x * spd, minf(1.0, accel * delta))
	velocity.z = lerpf(velocity.z, dir.z * spd, minf(1.0, accel * delta))

	move_and_slide()

	# Salto físico suave en escalones de 1 bloque (CERO teletransporte)
	if is_on_floor() and is_on_wall() and not is_crouching and dir.length() > 0.35:
		velocity.y = JUMP_VELOCITY * 0.92

	# Hambre natural y regeneración
	var hspd: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and hspd > 0.3:
		hunger = maxf(0.0, hunger - delta * 0.12)
	if hunger > 70.0 and hp < 100.0:
		hp = minf(100.0, hp + delta * 1.2)

	if fp_hand != null:
		fp_hand.update_hand(delta, hspd, is_on_floor())
	_update_mining(delta)

	_save_timer += delta
	if _save_timer >= 12.0:
		_save_timer = 0.0
		emit_signal("vitals_changed", hp, hunger)
		save_progress(true)

func _update_mining(delta: float) -> void:
	if not is_mining or world == null or ray == null:
		return
	ray.force_raycast_update()
	if not ray.is_colliding():
		stop_mine()
		return
	var pt: Vector3 = ray.get_collision_point()
	var n: Vector3 = ray.get_collision_normal()
	var cell := Vector3i(floori(pt.x - n.x * 0.05), floori(pt.y - n.y * 0.05), floori(pt.z - n.z * 0.05))
	var v: int = world.get_voxel(cell)
	var id: int = VoxelWorld.un_a(v)
	if id == VoxelWorld.B.AIR:
		stop_mine()
		return

	if cell != _mine_cell:
		_mine_cell = cell
		_mine_prog = 0.0
		var info: Dictionary = VoxelWorld.BLOCK_INFO.get(id, VoxelWorld.BLOCK_INFO[3])
		var hard: float = float(info["hard"])
		var has_pick: bool = (int(inventory[selected_slot].get("id", 0)) == 20 and int(inventory[selected_slot].get("count", 0)) > 0)
		_mine_need = maxf(0.22, hard / (1.9 if has_pick else 1.0))

	_mine_prog += delta
	_mine_tick -= delta
	if _mine_tick <= 0.0:
		_mine_tick = 0.22
		if fp_hand != null:
			fp_hand.trigger_swing()
		GameState.play_tone(160.0, 95.0, 0.05, 0.12)

	var pct: float = clampf(_mine_prog / _mine_need, 0.0, 1.0)
	if crack_overlay != null and crack_mat != null:
		crack_overlay.visible = true
		crack_overlay.global_position = Vector3(float(cell.x) + 0.5, float(cell.y) + 0.5, float(cell.z) + 0.5)
		crack_mat.albedo_color = Color(0.08, 0.07, 0.1, pct * 0.58)
	emit_signal("mining_progress", pct)

	if _mine_prog >= _mine_need:
		world.set_voxel(cell, 0, true)
		_spawn_break_burst(Vector3(float(cell.x) + 0.5, float(cell.y) + 0.5, float(cell.z) + 0.5), id)
		GameState.play_tone(130.0, 52.0, 0.11, 0.22)
		add_item(VoxelWorld.B.DIRT if id == VoxelWorld.B.GRASS else id, 1)
		if id == VoxelWorld.B.LEAVES and randf() < 0.35:
			add_item(23, 1)
		hunger = maxf(0.0, hunger - 0.5)
		emit_signal("vitals_changed", hp, hunger)
		_mine_prog = 0.0
		_mine_cell = Vector3i(-999, -999, -999)
		if crack_overlay != null:
			crack_overlay.visible = false
		emit_signal("mining_progress", 0.0)

func _spawn_break_burst(pos: Vector3, id: int) -> void:
	var cs: Node = get_tree().current_scene
	if cs == null:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = 10
	p.lifetime = 0.45
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 80.0
	p.initial_velocity_min = 1.6
	p.initial_velocity_max = 3.2
	p.gravity = Vector3(0.0, -14.0, 0.0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 0.12, 0.12)
	var mat := StandardMaterial3D.new()
	var info: Dictionary = VoxelWorld.BLOCK_INFO.get(id, VoxelWorld.BLOCK_INFO[3])
	mat.albedo_color = info["color"]
	bm.material = mat
	p.mesh = bm
	cs.add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(0.6).timeout.connect(p.queue_free)

func save_progress(silent: bool = false) -> void:
	if world == null:
		return
	var d := {
		"pos": global_position,
		"yaw": rotation.y,
		"hp": hp,
		"hunger": hunger,
		"time": GameState.time_of_day,
		"inv": inventory,
		"edits": world.world_edits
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
	if d.has("pos") and d["pos"] is Vector3:
		global_position = d["pos"]
	if d.has("yaw"):
		rotation.y = float(d["yaw"])
	if d.has("hp"):
		hp = float(d["hp"])
	if d.has("hunger"):
		hunger = float(d["hunger"])
	if d.has("time"):
		GameState.time_of_day = float(d["time"])
	if d.has("inv") and d["inv"] is Array:
		inventory.clear()
		for item_raw in d["inv"]:
			if item_raw is Dictionary:
				inventory.append(item_raw)
		while inventory.size() < 7:
			inventory.append({ "id": 0, "count": 0 })
	emit_signal("vitals_changed", hp, hunger)
	emit_signal("inventory_changed")
	_sync_hand_visual()
	return true
