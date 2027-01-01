extends Node3D

func _ready() -> void:
	var sky := SkyController.new()
	add_child(sky)

	var world := VoxelWorld.new()
	add_child(world)

	var player := PlayerController.new()
	player.world = world
	add_child(player)

	var loaded := false
	if GameState.load_existing_save:
		loaded = player.load_progress()

	var spawn_center := player.global_position if loaded else Vector3(8.5, 16.0, 8.5)
	world.preload_around(spawn_center, 2)
	if not loaded:
		var gy := world.get_ground_y(8.5, 8.5)
		if gy <= float(VoxelWorld.WATER_LEVEL + 1):
			gy = float(VoxelWorld.WATER_LEVEL + 2)
		player.global_position = Vector3(8.5, gy + 0.4, 8.5)

	world.focus_target = player
	sky.follow_target = player

	var spawner := MobSpawner.new()
	spawner.world = world
	spawner.sky = sky
	spawner.player = player
	add_child(spawner)
	spawner.spawn_initial_ecosystem(player.global_position)

	var hud := MobileHUD.new()
	add_child(hud)
	hud.setup(player)
