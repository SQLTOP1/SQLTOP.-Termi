extends Node3D

var _sky: SkyController = null
var _spawner: MobSpawner = null
var _player: PlayerController = null
var _world: VoxelWorld = null
var _boot_layer: CanvasLayer = null
var _boot_bg: ColorRect = null
var _boot_bar: ProgressBar = null
var _boot_pct: float = 18.0
var _boot_ready: bool = false
var _ambient_t: float = 0.0

func _ready() -> void:
	_boot_layer = CanvasLayer.new()
	_boot_layer.layer = 100
	add_child(_boot_layer)

	_boot_bg = ColorRect.new()
	_boot_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_boot_bg.color = Color("#0D1522")
	_boot_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_boot_layer.add_child(_boot_bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boot_bg.add_child(center)

	var bvb := VBoxContainer.new()
	bvb.alignment = BoxContainer.ALIGNMENT_CENTER
	bvb.add_theme_constant_override("separation", 14)
	center.add_child(bvb)

	var lbl := Label.new()
	lbl.text = "TERRALUM · Preparando mundo..."
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color("#F6EAD8"))
	bvb.add_child(lbl)

	_boot_bar = ProgressBar.new()
	_boot_bar.custom_minimum_size = Vector2(300, 14)
	_boot_bar.min_value = 0.0
	_boot_bar.max_value = 100.0
	_boot_bar.value = 18.0
	_boot_bar.show_percentage = false
	var bb_bg := StyleBoxFlat.new()
	bb_bg.bg_color = Color(0.09, 0.14, 0.22, 1.0)
	bb_bg.border_color = Color("#E5C267")
	bb_bg.set_border_width_all(2)
	bb_bg.set_corner_radius_all(7)
	_boot_bar.add_theme_stylebox_override("background", bb_bg)
	var bb_f := StyleBoxFlat.new()
	bb_f.bg_color = Color("#E5C267")
	bb_f.set_corner_radius_all(5)
	_boot_bar.add_theme_stylebox_override("fill", bb_f)
	bvb.add_child(_boot_bar)

	_sky = SkyController.new()
	add_child(_sky)

	_world = VoxelWorld.new()
	_world.enable_collision = true
	_world.max_chunks_per_frame = 1
	add_child(_world)
	_sky.world_ref = _world

	_player = PlayerController.new()
	_player.world = _world
	_player.sky_ref = _sky
	_player.set_physics_process(false)
	add_child(_player)

	var hud := MobileHUD.new()
	add_child(hud)
	hud.setup(_player)

	if _player.camera != null:
		_player.camera.current = true

	call_deferred("_boot_world_deferred")

func _boot_world_deferred() -> void:
	if not is_inside_tree() or _world == null or not is_instance_valid(_world) or _player == null or not is_instance_valid(_player) or _sky == null or not is_instance_valid(_sky):
		return

	var loaded: bool = false
	if GameState.load_existing_save:
		loaded = _player.load_progress()

	# Precargar únicamente el chunk exacto donde aparece el jugador; los demás cargan en WorkerThreadPool
	var spawn_center: Vector3 = _player.global_position if loaded else Vector3(8.5, 34.0, 8.5)
	if is_nan(spawn_center.x) or is_nan(spawn_center.y) or is_nan(spawn_center.z) or spawn_center.y < 2.0 or spawn_center.y > 62.0:
		spawn_center = Vector3(8.5, 34.0, 8.5)
		_player.global_position = spawn_center
	_world.preload_around(spawn_center, 0)
	if loaded:
		var gy_safe: float = _world.get_ground_y(spawn_center.x, spawn_center.z)
		if _player.global_position.y < 2.2:
			_player.global_position.y = maxf(gy_safe + 0.5, float(VoxelWorld.WATER_LEVEL + 2))
			_player._fall_start_y = _player.global_position.y

	if not loaded:
		var gy: float = _world.get_ground_y(8.5, 8.5)
		if gy <= float(VoxelWorld.WATER_LEVEL + 1):
			gy = float(VoxelWorld.WATER_LEVEL + 2)
		_player.global_position = Vector3(8.5, gy + 0.5, 8.5)
		_player.respawn_pos = _player.global_position
		_player._fall_start_y = _player.global_position.y

	_player.set_physics_process(true)
	_world.focus_target = _player
	_sky.follow_target = _player

	_spawner = MobSpawner.new()
	_spawner.world = _world
	_spawner.sky = _sky
	_spawner.player = _player
	add_child(_spawner)

	_world.village_discovered.connect(_on_village_discovered)
	_world.dungeon_discovered.connect(_on_dungeon_discovered)
	_world.structure_discovered.connect(_on_structure_discovered)
	call_deferred("_spawn_ecosystem_deferred")
	_boot_ready = true

func _process(delta: float) -> void:
	if _boot_bg != null and _boot_layer != null:
		var chunk_ok: bool = (_boot_ready and _world != null and _world.built_chunk_count >= 1)
		if not chunk_ok:
			_boot_pct = minf(88.0, _boot_pct + delta * 65.0)
			if _boot_bar != null:
				_boot_bar.value = _boot_pct
		else:
			if _boot_bar != null:
				_boot_bar.value = 100.0
			_boot_bg.modulate.a = maxf(0.0, _boot_bg.modulate.a - delta * 3.8)
			if _boot_bg.modulate.a <= 0.01:
				_boot_layer.queue_free()
				_boot_layer = null
				_boot_bg = null
				_boot_bar = null

	# Sincronizar atmósfera sonora (noche, lluvia, fogata/horno cercano) cada 0.35s
	if _boot_ready and _sky != null and _world != null and _player != null and is_instance_valid(_player):
		_ambient_t -= delta
		if _ambient_t <= 0.0:
			_ambient_t = 0.35
			var near_fire: bool = _world.has_fire_near(_player.global_position, 8.5)
			GameState.set_ambient_audio(_sky.is_night(), _sky.rain_intensity, near_fire)
			# Actualizar uniform day_tint del ShaderMaterial de follaje con viento
			if _world.foliage_mat != null:
				var night_foliage := Color(0.50, 0.62, 0.84, 1.0)
				var day_foliage := Color(1.0, 0.98, 0.92, 1.0)
				_world.foliage_mat.set_shader_parameter("day_tint", night_foliage.lerp(day_foliage, _sky.day_factor))
			# Reforzar sincronía de niebla de horizonte con el cielo y bioma actual
			if _sky.env_res != null:
				var max_d: float = maxf(32.0, float(GameState.view_distance_chunks) * float(VoxelWorld.CS))
				var r_pull: float = _sky.rain_intensity * 6.0
				_sky.env_res.fog_enabled = true
				_sky.env_res.fog_mode = Environment.FOG_MODE_DEPTH
				_sky.env_res.fog_depth_begin = maxf(16.0, max_d * 0.45 - r_pull)
				_sky.env_res.fog_depth_end = maxf(_sky.env_res.fog_depth_begin + 10.0, max_d * 0.94 - r_pull)
				_sky.env_res.fog_light_color = _sky.horizon_color

func _spawn_ecosystem_deferred() -> void:
	if not is_inside_tree():
		return
	if _spawner != null and _player != null and is_instance_valid(_spawner) and is_instance_valid(_player):
		_spawner.spawn_initial_ecosystem(_player.global_position)
		if _player.saved_tomate_pos != Vector3.ZERO:
			var cat_node: Node = get_tree().get_first_node_in_group("companion_cat")
			if cat_node is VoxelMob:
				var cm := cat_node as VoxelMob
				cm.global_position = _player.saved_tomate_pos
				cm.set_sitting(_player.saved_tomate_sitting)

func _on_village_discovered(center: Vector3) -> void:
	if _spawner != null and is_instance_valid(_spawner):
		_spawner.spawn_village_villagers(center)
	if _player != null and is_instance_valid(_player):
		_player.emit_signal("notify_corner", "¡Aldea descubierta! Acércate a un aldeano y pulsa Usar")

func _on_dungeon_discovered(center: Vector3) -> void:
	if _spawner != null and is_instance_valid(_spawner):
		_spawner.spawn_prism_guardian(center)
	if _player != null and is_instance_valid(_player):
		_player.emit_signal("notify_corner", "¡Mazmorra del Guardián de Prisma descubierta! Mira el minimapa ♦")

func _on_structure_discovered(center: Vector3, struct_type: String) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if struct_type == "watchtower":
		_player.emit_signal("notify_corner", "¡Torre de Vigía en Ruinas descubierta! Sube a la cima por su cofre")
	elif struct_type == "prism_crypt":
		if _spawner != null and is_instance_valid(_spawner):
			_spawner.spawn_crypt_resonants(center)
		_player.emit_signal("notify_corner", "¡Cripta del Prisma descubierta! Resonantes custodian el cofre raro ♦")
	elif struct_type == "tvelkron_sanctuary":
		if _spawner != null and is_instance_valid(_spawner):
			_spawner.spawn_tvelkron_sanctuary_boss(center)
		_player.emit_signal("notify_corner", "¡Santuario de Tvelkron descubierto! El Guardián aguarda en la arena ♦")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if _player != null and is_instance_valid(_player):
			_player.save_progress(true)
