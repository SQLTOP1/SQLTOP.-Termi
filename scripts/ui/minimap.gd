extends Control
class_name Minimap

const MAP_RES := 33 # 33x33 muestras (2 bloques por píxel = 66x66 bloques visibles, súper fluido en móvil)
const STEP_BLK := 2

var player: PlayerController = null
var _img: Image = null
var _tex: ImageTexture = null
var _tex_rect: TextureRect = null
var _coord_lbl: Label = null
var _timer: float = 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(114, 134)
	size = Vector2(114, 134)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var frame := PanelContainer.new()
	frame.position = Vector2(0, 0)
	frame.size = Vector2(110, 110)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.14, 0.85)
	sb.border_color = Color("#F4B942")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(3)
	frame.add_theme_stylebox_override("panel", sb)
	add_child(frame)

	_img = Image.create_empty(MAP_RES, MAP_RES, false, Image.FORMAT_RGBA8)
	_img.fill(Color("#1A2838"))
	_tex = ImageTexture.create_from_image(_img)

	_tex_rect = TextureRect.new()
	_tex_rect.texture = _tex
	_tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_tex_rect)

	_coord_lbl = Label.new()
	_coord_lbl.position = Vector2(0, 112)
	_coord_lbl.size = Vector2(114, 20)
	_coord_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coord_lbl.add_theme_font_size_override("font_size", 11)
	_coord_lbl.add_theme_color_override("font_color", Color("#F6EAD8"))
	_coord_lbl.add_theme_color_override("font_shadow_color", Color(0.04, 0.06, 0.10, 0.95))
	_coord_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_coord_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_coord_lbl)

func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or player.world == null:
		return
	var p: Vector3 = player.global_position
	if _coord_lbl != null:
		_coord_lbl.text = "X:%d Y:%d Z:%d" % [floori(p.x), floori(p.y), floori(p.z)]
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.35
		_refresh_map()
	queue_redraw()

func _refresh_map() -> void:
	if player == null or player.world == null or _img == null or _tex == null:
		return
	var w: VoxelWorld = player.world
	var px: int = floori(player.global_position.x)
	var pz: int = floori(player.global_position.z)
	var half: int = MAP_RES / 2
	for my in range(MAP_RES):
		var wz: int = pz + (my - half) * STEP_BLK
		for mx in range(MAP_RES):
			var wx: int = px + (mx - half) * STEP_BLK
			var col: Color = w.get_top_block_color(wx, wz)
			_img.set_pixel(mx, my, col)
	_tex.update(_img)

func _draw() -> void:
	if player == null or not is_instance_valid(player):
		return
	var center := Vector2(55.0, 55.0)
	var scale_px: float = 104.0 / float(MAP_RES * STEP_BLK)
	var px: float = player.global_position.x
	var pz: float = player.global_position.z

	# Punto naranja para el gato compañero Tomate
	for cat_node in get_tree().get_nodes_in_group("companion_cat"):
		if cat_node is Node3D:
			var cn := cat_node as Node3D
			var dx: float = (cn.global_position.x - px) * scale_px
			var dz: float = (cn.global_position.z - pz) * scale_px
			if absf(dx) < 48.0 and absf(dz) < 48.0:
				draw_circle(center + Vector2(dx, dz), 3.6, Color("#FF9428"))
				draw_arc(center + Vector2(dx, dz), 3.6, 0.0, TAU, 12, Color.WHITE, 1.0)

	# Marcador especial SOLO para aldeas ya descubiertas (Array[Vector2] con x,z)
	if player.world != null:
		for vc_raw in player.world.discovered_villages:
			var vc: Vector2 = vc_raw
			var vdx: float = (vc.x - px) * scale_px
			var vdz: float = (vc.y - pz) * scale_px
			var clamped := Vector2(clampf(vdx, -46.0, 46.0), clampf(vdz, -46.0, 46.0))
			var mp: Vector2 = center + clamped
			var pts := PackedVector2Array([
				mp + Vector2(0.0, -5.0),
				mp + Vector2(5.0, 0.0),
				mp + Vector2(0.0, 5.0),
				mp + Vector2(-5.0, 0.0)
			])
			draw_colored_polygon(pts, Color("#F4B942"))

	# Flecha direccional del jugador en el centro
	var fwd: Vector3 = -player.global_transform.basis.z
	var ang: float = atan2(fwd.x, -fwd.z)
	var tip: Vector2 = center + Vector2(sin(ang), -cos(ang)) * 7.5
	var left_p: Vector2 = center + Vector2(sin(ang - 2.35), -cos(ang - 2.35)) * 5.2
	var right_p: Vector2 = center + Vector2(sin(ang + 2.35), -cos(ang + 2.35)) * 5.2
	draw_colored_polygon(PackedVector2Array([tip, left_p, right_p]), Color("#2EC4B6"))
	draw_polyline(PackedVector2Array([tip, left_p, right_p, tip]), Color.WHITE, 1.2)
