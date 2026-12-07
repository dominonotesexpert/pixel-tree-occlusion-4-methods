extends Node2D
## Interactive Top-Down Pixel RPG Tree & Roof Occlusion Lab (Godot 4.7.2)
## ONE shared ShaderMaterial across every tree & cottage (MODEL_MATRIX[3].y auto-base-Y!)
## Controls:
##   WASD / Arrows = Move Hero        1..4 = Switch Mode (Fade / Bayer / Silhouette / Bayer-Keep)
##   M = Toggle Multi-Actor (1 vs 3)  H = Toggle Hysteresis (Anti-Flicker)

const SCALE := 4.0

var shared_mat: ShaderMaterial
var sh_sil: Shader
var ysort_root: Node2D
var sil_layer: Node2D
var hud_label: Label

var occluders: Array = []
var actors: Array = []
var hero_pos := Vector2(240.0, 210.0)
var mode := 1
var multi_actor := true
var use_hysteresis := true
var elapsed := 0.0


func _load_tex_and_img(path: String) -> Array:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	return [ImageTexture.create_from_image(img), img]


func _make_shadow(rx: float, ry: float, alpha: float) -> Polygon2D:
	var p := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(18):
		var a: float = float(i) / 18.0 * TAU
		pts.append(Vector2(cos(a) * rx * SCALE, sin(a) * ry * SCALE))
	p.polygon = pts
	p.color = Color(0.08, 0.14, 0.12, alpha)
	return p


func _add_occluder(tex: Texture2D, img: Image, bx: float, by: float, foot_off: float = 8.0) -> void:
	var sh := _make_shadow(float(tex.get_width()) * 0.36, 13.0, 0.28)
	sh.position = Vector2(bx * SCALE, (by - 2.0) * SCALE)
	sh.z_index = -1
	add_child(sh)

	var sp := Sprite2D.new()
	sp.texture = tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.centered = true
	sp.offset = Vector2(0.0, -float(tex.get_height()) * 0.5 + foot_off)
	sp.position = Vector2(bx * SCALE, by * SCALE)
	sp.scale = Vector2(SCALE, SCALE)
	sp.material = shared_mat
	ysort_root.add_child(sp)
	occluders.append({"sp": sp, "img": img})


func _add_actor(tex: Texture2D, hframes: int, radius: float, half_h: float, tint: Color = Color.WHITE) -> Dictionary:
	var sh := _make_shadow(10.0, 4.0, 0.36)
	add_child(sh)
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.hframes = hframes
	sp.centered = true
	sp.offset = Vector2(0.0, -float(tex.get_height()) * 0.5 + 3.0)
	sp.scale = Vector2(SCALE, SCALE)
	sp.modulate = tint
	ysort_root.add_child(sp)

	var sil := Sprite2D.new()
	sil.texture = tex
	sil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sil.hframes = hframes
	sil.centered = true
	sil.offset = sp.offset
	sil.scale = Vector2(SCALE, SCALE)
	var sm := ShaderMaterial.new()
	sm.shader = sh_sil
	sm.set_shader_parameter("amount", 0.0)
	sil.material = sm
	sil.visible = false
	sil_layer.add_child(sil)

	return {"sp": sp, "sh": sh, "sil": sil, "sil_mat": sm, "radius": radius, "half_h": half_h, "amt": 0.0, "locked_on": false}


func _ready() -> void:
	var t_gnd := _load_tex_and_img("res://assets/rpg_ground_480x270.png")[0] as Texture2D
	var oak_pair := _load_tex_and_img("res://assets/oak_tree.png")
	var aut_pair := _load_tex_and_img("res://assets/autumn_tree.png")
	var cot_pair := _load_tex_and_img("res://assets/cottage.png")
	var t_hero := _load_tex_and_img("res://assets/hero_walk_4f.png")[0] as Texture2D
	var t_fox := _load_tex_and_img("res://assets/fox_trot_2f.png")[0] as Texture2D

	var sh_occ := load("res://shaders/tree_occlusion_pro.gdshader") as Shader
	sh_sil = load("res://shaders/actor_silhouette_outline.gdshader") as Shader
	shared_mat = ShaderMaterial.new()
	shared_mat.shader = sh_occ
	shared_mat.set_shader_parameter("pixel_scale", SCALE)
	shared_mat.set_shader_parameter("mode", mode)

	var bg := Sprite2D.new()
	bg.texture = t_gnd
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.centered = false
	bg.scale = Vector2(SCALE, SCALE)
	add_child(bg)

	ysort_root = Node2D.new()
	ysort_root.y_sort_enabled = true
	add_child(ysort_root)

	sil_layer = Node2D.new()
	sil_layer.z_index = 20
	add_child(sil_layer)

	_add_occluder(oak_pair[0], oak_pair[1], 145.0, 152.0, 8.0)
	_add_occluder(oak_pair[0], oak_pair[1], 240.0, 188.0, 8.0)
	_add_occluder(cot_pair[0], cot_pair[1], 342.0, 174.0, 10.0)
	_add_occluder(aut_pair[0], aut_pair[1], 88.0, 224.0, 8.0)
	_add_occluder(aut_pair[0], aut_pair[1], 418.0, 226.0, 8.0)

	actors.append(_add_actor(t_hero, 4, 24.0, 18.0, Color.WHITE))
	actors.append(_add_actor(t_fox, 2, 18.0, 12.0, Color.WHITE))
	actors.append(_add_actor(t_hero, 4, 22.0, 18.0, Color(0.82, 0.96, 1.0)))

	var cl := CanvasLayer.new()
	add_child(cl)
	hud_label = Label.new()
	hud_label.position = Vector2(24, 20)
	hud_label.add_theme_font_size_override("font_size", 22)
	cl.add_child(hud_label)
	_refresh_hud()


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_1: mode = 0
		KEY_2: mode = 1
		KEY_3: mode = 2
		KEY_4: mode = 3
		KEY_M: multi_actor = not multi_actor
		KEY_H: use_hysteresis = not use_hysteresis
	shared_mat.set_shader_parameter("mode", mode)
	_refresh_hud()


func _refresh_hud() -> void:
	var mnames := ["Alpha Fade (40%)", "Bayer 4x4 Cutout", "Silhouette + 1px Outline", "Bayer Fade (37.5%)"]
	hud_label.text = "[1-4] Mode:%s  [M] Actors:%d  [H] Hysteresis:%s  [WASD] Move Hero" % [
		mnames[mode], 3 if multi_actor else 1, "ON" if use_hysteresis else "OFF"
	]


func _point_covered(world_px: Vector2, sp: Sprite2D, img: Image) -> bool:
	var local_px := world_px - sp.position / SCALE - sp.offset
	var ix: int = int(roundf(local_px.x + float(img.get_width()) * 0.5))
	var iy: int = int(roundf(local_px.y + float(img.get_height()) * 0.5))
	if ix < 0 or iy < 0 or ix >= img.get_width() or iy >= img.get_height():
		return false
	return img.get_pixel(ix, iy).a > 0.5


func _eval_cover(feet_px: Vector2) -> float:
	var cov := 0
	for ix in range(3):
		for iy in range(4):
			var pt := feet_px + Vector2(((float(ix) + 0.5) / 3.0 - 0.5) * 20.0, ((float(iy) + 0.5) / 4.0 - 1.0) * 32.0)
			for oc in occluders:
				var sp: Sprite2D = oc["sp"]
				if feet_px.y < sp.position.y / SCALE and _point_covered(pt, sp, oc["img"]):
					cov += 1
					break
	return float(cov) / 12.0


func _process(delta: float) -> void:
	elapsed += delta
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): dir.y += 1.0
	if dir.length() > 0.01:
		hero_pos += dir.normalized() * 88.0 * delta
		hero_pos = hero_pos.clamp(Vector2(28, 56), Vector2(452, 256))

	var fox_pos := Vector2(342.0 + sin(elapsed * 1.4) * 56.0, 146.0 + cos(elapsed * 1.4) * 18.0)
	var guard_pos := Vector2(145.0 + cos(elapsed * 1.1) * 50.0, 134.0 + sin(elapsed * 1.1) * 22.0)
	var positions := [hero_pos, fox_pos, guard_pos]

	var vecs: Array[Vector4] = []
	var feets: Array[float] = []
	var active_count := 3 if multi_actor else 1
	for i in range(8):
		if i < actors.size():
			var a: Dictionary = actors[i]
			var p: Vector2 = positions[i]
			a["sp"].position = Vector2(roundf(p.x) * SCALE, roundf(p.y) * SCALE)
			a["sh"].position = Vector2(roundf(p.x) * SCALE, (roundf(p.y) - 1.0) * SCALE)
			a["sp"].frame = int(elapsed * (6.0 if i == 1 else 8.0)) % a["sp"].hframes
			var cov := _eval_cover(p)
			if use_hysteresis:
				if a["locked_on"]:
					if cov < 0.08: a["locked_on"] = false
				else:
					if cov >= 0.25: a["locked_on"] = true
			else:
				a["locked_on"] = cov >= 0.16
			var tgt := 1.0 if a["locked_on"] else 0.0
			a["amt"] = clampf(a["amt"] + signf(tgt - a["amt"]) * delta * 6.5, 0.0, 1.0) if use_hysteresis else tgt
			a["sil"].position = a["sp"].position
			a["sil"].frame = a["sp"].frame
			a["sil"].visible = (mode == 2 and i < active_count and a["amt"] > 0.01)
			a["sil_mat"].set_shader_parameter("amount", a["amt"])
			if i < active_count:
				vecs.append(Vector4(p.x, p.y - a["half_h"], a["radius"], a["amt"]))
				feets.append(p.y)
			else:
				vecs.append(Vector4(-999.0, -999.0, 1.0, 0.0))
				feets.append(999.0)
		else:
			vecs.append(Vector4(-999.0, -999.0, 1.0, 0.0))
			feets.append(999.0)
	shared_mat.set_shader_parameter("actor_count", active_count)
	shared_mat.set_shader_parameter("actors", vecs)
	shared_mat.set_shader_parameter("actor_feet_y", feets)
