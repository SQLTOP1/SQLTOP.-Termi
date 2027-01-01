extends Control
class_name Minimap

const MAP_RES := 33 # 33x33 muestras (2 bloques por píxel = 66x66 bloques visibles)
const STEP_BLK := 2
const REFRESH_INTERVAL := 0.45 # 2.2 FPS: cero lag en Android

const CIRCLE_SHADER_CODE := """shader_type canvas_item;
void fragment() {
	vec2 d = UV - vec2(0.5);
	float r = length(d);
	if (r > 0.492) {
		discard;
	}
	vec4 tex_col = texture(TEXTURE, UV);
	float vig = smoothstep(0.492, 0.36, r);
	COLOR = vec4(tex_col.rgb * mix(0.76, 1.0, vig), tex_col.a);
}
"""

var player: PlayerController = null
var _img: Image = null
var _tex: ImageTexture = null
var _tex_rect: TextureRect = null
var _coord_lbl: Label = null
var _timer: float = 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(176, 202)
	size = Vector2(176, 202)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var frame := PanelContainer.new()
	frame.position = Vector2(0, 0)
	frame.size = Vector2(172, 172)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.14, 0.90)
	sb.border_color = Color("#F4B942")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(86)
	sb.set_content_margin_all(4)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_size = 7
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
	var sh := Shader.new()
	sh.code = CIRCLE_SHADER_CODE
	var smat := ShaderMaterial.new()
	smat.shader = sh
	_tex_rect.material = smat
	frame.add_child(_tex_rect)

	var coord_pill := PanelContainer.new()
	coord_pill.position = Vector2(6, 176)
	coord_pill.size = Vector2(160, 24)
	coord_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cpsb := StyleBoxFlat.new()
	cpsb.bg_color = Color(0.068, 0.104, 0.156, 0.76)
	cpsb.border_color = Color(0.84, 0.72, 0.36, 0.56)
	cpsb.set_border_width_all(1)
	cpsb.set_corner_radius_all(8)
	cpsb.content_margin_left = 6
	cpsb.content_margin_right = 6
	cpsb.content_margin_top = 2
	cpsb.content_margin_bottom = 2
	coord_pill.add_theme_stylebox_override("panel", cpsb)
	add_child(coord_pill)

	_coord_lbl = Label.new()
	_coord_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coord_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_coord_lbl.add_theme_font_size_override("font_size", 12)
	_coord_lbl.add_theme_color_override("font_color", Color("#F6EAD8"))
	_coord_lbl.add_theme_color_override("font_shadow_color", Color(0.04, 0.06, 0.10, 0.95))
	_coord_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_coord_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coord_pill.add_child(_coord_lbl)

func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or player.world == null:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = REFRESH_INTERVAL
		var p: Vector3 = player.global_position
		if _coord_lbl != null:
			_coord_lbl.text = "X:%d  Y:%d  Z:%d" % [floori(p.x), floori(p.y), floori(p.z)]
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

func _clamp_circle(v: Vector2, max_r: float) -> Vector2:
	if v.length() > max_r:
		return v.normalized() * max_r
	return v

func _draw() -> void:
	if player == null or not is_instance_valid(player):
		return
	var center := Vector2(86.0, 86.0)
	var scale_px: float = 160.0 / float(MAP_RES * STEP_BLK)
	var px: float = player.global_position.x
	var pz: float = player.global_position.z

	# Aro interior sutil dorado del minimapa circular
	draw_arc(center, 83.0, 0.0, TAU, 48, Color("#F4B942"), 2.4)

	# Punto naranja para el gato compañero Tomate
	for cat_node in get_tree().get_nodes_in_group("companion_cat"):
		if cat_node is Node3D:
			var cn := cat_node as Node3D
			var dv := Vector2((cn.global_position.x - px) * scale_px, (cn.global_position.z - pz) * scale_px)
			if dv.length() <= 74.0:
				draw_circle(center + dv, 5.5, Color("#FF9428"))
				draw_arc(center + dv, 5.5, 0.0, TAU, 16, Color.WHITE, 1.5)

	# Marcador dorado para aldeas descubiertas (restringido al borde circular)
	if player.world != null:
		for vc_raw in player.world.discovered_villages:
			var vc: Vector2 = vc_raw
			var vvec := _clamp_circle(Vector2((vc.x - px) * scale_px, (vc.y - pz) * scale_px), 72.0)
			var mp: Vector2 = center + vvec
			var pts := PackedVector2Array([
				mp + Vector2(0.0, -7.5),
				mp + Vector2(7.5, 0.0),
				mp + Vector2(0.0, 7.5),
				mp + Vector2(-7.5, 0.0)
			])
			draw_colored_polygon(pts, Color("#F4B942"))

		# Marcador cian brillante para Mazmorras del Guardián de Prisma
		for dc_raw in player.world.discovered_dungeons:
			var dc: Vector2 = dc_raw
			var dvec := _clamp_circle(Vector2((dc.x - px) * scale_px, (dc.y - pz) * scale_px), 72.0)
			var dmp: Vector2 = center + dvec
			var dpts := PackedVector2Array([
				dmp + Vector2(0.0, -8.5),
				dmp + Vector2(7.0, 0.0),
				dmp + Vector2(0.0, 8.5),
				dmp + Vector2(-7.0, 0.0)
			])
			draw_colored_polygon(dpts, Color("#46FFF4"))
			draw_polyline(PackedVector2Array([dpts[0], dpts[1], dpts[2], dpts[3], dpts[0]]), Color("#8A44F6"), 1.6)

	# Flecha direccional turquesa del jugador en el centro
	var fwd: Vector3 = -player.global_transform.basis.z
	var ang: float = atan2(fwd.x, -fwd.z)
	var tip: Vector2 = center + Vector2(sin(ang), -cos(ang)) * 11.5
	var left_p: Vector2 = center + Vector2(sin(ang - 2.35), -cos(ang - 2.35)) * 8.0
	var right_p: Vector2 = center + Vector2(sin(ang + 2.35), -cos(ang + 2.35)) * 8.0
	draw_colored_polygon(PackedVector2Array([tip, left_p, right_p]), Color("#2EC4B6"))
	draw_polyline(PackedVector2Array([tip, left_p, right_p, tip]), Color.WHITE, 1.6)
