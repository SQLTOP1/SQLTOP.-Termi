extends Node3D

var _spawner: MobSpawner = null
var _player: PlayerController = null
var _world: VoxelWorld = null

func _ready() -> void:
	var sky := SkyController.new()
	add_child(sky)

	_world = VoxelWorld.new()
	_world.enable_collision = true
	_world.max_chunks_per_frame = 1
	add_child(_world)

	_player = PlayerController.new()
	_player.world = _world
	_player.sky_ref = sky
	add_child(_player)

	# Construir el HUD móvil inmediatamente para que los controles táctiles aparezcan en el frame 1
	var hud := MobileHUD.new()
	add_child(hud)
	hud.setup(_player)

	var loaded: bool = false
	if GameState.load_existing_save:
		loaded = _player.load_progress()

	# Precargar únicamente el chunk exacto de aparición (radio 0 = 1 chunk) para cero congelamiento en Android;
	# los chunks vecinos se cargan progresivamente a 1 chunk/frame en _process().
	var spawn_center: Vector3 = _player.global_position if loaded else Vector3(8.5, 16.0, 8.5)
	_world.preload_around(spawn_center, 0)
	if not loaded:
		var gy: float = _world.get_ground_y(8.5, 8.5)
		if gy <= float(VoxelWorld.WATER_LEVEL + 1):
			gy = float(VoxelWorld.WATER_LEVEL + 2)
		_player.global_position = Vector3(8.5, gy + 0.4, 8.5)
		_player.respawn_pos = _player.global_position

	if _player.camera != null:
		_player.camera.current = true

	_world.focus_target = _player
	sky.follow_target = _player

	_spawner = MobSpawner.new()
	_spawner.world = _world
	_spawner.sky = sky
	_spawner.player = _player
	add_child(_spawner)

	_world.village_discovered.connect(_on_village_discovered)
	call_deferred("_spawn_ecosystem_deferred")

func _spawn_ecosystem_deferred() -> void:
	if _spawner != null and _player != null and is_instance_valid(_spawner) and is_instance_valid(_player):
		_spawner.spawn_initial_ecosystem(_player.global_position)

func _on_village_discovered(center: Vector3) -> void:
	if _spawner != null and is_instance_valid(_spawner):
		_spawner.spawn_village_villagers(center)
	if _player != null and is_instance_valid(_player):
		_player.emit_signal("notify_corner", "¡Aldea descubierta! Acércate a un aldeano y pulsa Usar")
