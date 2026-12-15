extends CharacterBody2D

enum MoveState { IDLE, TAP_STEP, WALK_HOLD }

@export var speed: float = 220.0
@export var tap_step: float = 14.0
@export var tap_hold_grace: float = 0.14
@export var jarak_ambil_sampah: float = 130.0
@export var jarak_taruh_tong: float = 95.0

@export var side_walk_anim: String = "samping jalan"
@export var up_walk_anim: String = "belakang"
@export var down_walk_anim: String = "depan jalan"
@export var side_idle_anim: String = "idle samping"
@export var front_idle_anim: String = "idle depan"
@export var pickup_anim: String = "ambil sampah"

@export var walk_fps: float = 12.0
@export var idle_fps: float = 6.0
@export var pickup_fps: float = 18.0

@export var batas_air_atas: float = 310.0
@export var batas_air_bawah: float = 745.0
@export_range(0.0, 0.8, 0.02) var rasio_potong_air: float = 0.14
@export_range(0.01, 0.25, 0.01) var lebar_fade_air: float = 0.05
@export var warna_air: Color = Color(0.22, 0.78, 0.95, 1.0)
@export var offset_terendam_y: float = 16.0

@onready var anim: AnimatedSprite2D = $"animasi"

var _state: MoveState = MoveState.IDLE
var _hold_timer: float = 0.0
var _tap_timer: float = 0.0
var _last_facing: Vector2 = Vector2.RIGHT
const HOLD_THRESHOLD: float = 0.16

var _sedang_mengambil: bool = false
var _pickup_timeout: float = 0.0
var _shader_clip_material: ShaderMaterial = null
var _anim_pos_normal: Vector2 = Vector2.ZERO
var _clip_saat_ini: float = 0.0
var _was_in_water: bool = false
var _ripple_timer: float = 0.0

const CLIP_SHADER_CODE: String = """
shader_type canvas_item;

uniform float clip_ratio : hint_range(0.0, 1.0) = 0.0;
uniform float fade_width : hint_range(0.005, 0.3) = 0.05;
uniform vec4 water_tint : source_color = vec4(0.22, 0.78, 0.95, 1.0);
uniform float uv_top = 0.0;
uniform float uv_bottom = 1.0;

void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);
	if (clip_ratio > 0.001) {
		float local_v = (UV.y - uv_top) / max(0.0001, uv_bottom - uv_top);
		float wave = sin(UV.x * 45.0 + TIME * 4.5) * 0.012;
		float surface = (1.0 - clip_ratio) + wave;
		
		float alpha_fade = 1.0 - smoothstep(surface - fade_width, surface + 0.015, local_v);
		float tint_mix = smoothstep(surface - fade_width * 1.4, surface, local_v) * 0.55;
		
		tex_color.rgb = mix(tex_color.rgb, water_tint.rgb, tint_mix);
		tex_color.a *= alpha_fade;
	}
	COLOR = tex_color;
}
"""

func _ready() -> void:
	if not is_in_group("player"):
		add_to_group("player")
	if anim != null:
		_anim_pos_normal = anim.position
		if not anim.frame_changed.is_connected(_perbarui_uv_frame):
			anim.frame_changed.connect(_perbarui_uv_frame)
		if not anim.animation_finished.is_connected(_on_animation_finished):
			anim.animation_finished.connect(_on_animation_finished)
	_setup_anim_defaults()
	_setup_clip_shader()
	_enter_idle()

func _setup_clip_shader() -> void:
	if anim == null:
		return
	var shader := Shader.new()
	shader.code = CLIP_SHADER_CODE
	_shader_clip_material = ShaderMaterial.new()
	_shader_clip_material.shader = shader
	_shader_clip_material.set_shader_parameter("clip_ratio", 0.0)
	_shader_clip_material.set_shader_parameter("fade_width", lebar_fade_air)
	_shader_clip_material.set_shader_parameter("water_tint", warna_air)
	_perbarui_uv_frame()
	anim.material = _shader_clip_material

func _perbarui_uv_frame() -> void:
	if _shader_clip_material == null:
		return
	var uv_top: float = 0.0
	var uv_bottom: float = 1.0
	if anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation(anim.animation):
		var tex := anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
		if tex is AtlasTexture:
			var atlas := tex as AtlasTexture
			if atlas.atlas != null:
				var sheet_h: float = maxf(1.0, atlas.atlas.get_size().y)
				uv_top = atlas.region.position.y / sheet_h
				uv_bottom = (atlas.region.position.y + atlas.region.size.y) / sheet_h
	_shader_clip_material.set_shader_parameter("uv_top", uv_top)
	_shader_clip_material.set_shader_parameter("uv_bottom", uv_bottom)

func _set_clip_ratio(rasio: float) -> void:
	_clip_saat_ini = clampf(rasio, 0.0, 1.0)
	if _shader_clip_material == null:
		return
	_perbarui_uv_frame()
	_shader_clip_material.set_shader_parameter("clip_ratio", _clip_saat_ini)
	_shader_clip_material.set_shader_parameter("fade_width", lebar_fade_air)
	_shader_clip_material.set_shader_parameter("water_tint", warna_air)

func _di_dalam_air() -> bool:
	return global_position.y >= batas_air_atas and global_position.y <= batas_air_bawah

func _perbarui_status_air(delta: float) -> void:
	var di_air := _di_dalam_air()
	var target_clip: float = rasio_potong_air if di_air else 0.0
	var target_y: float = _anim_pos_normal.y + (offset_terendam_y if di_air else 0.0)
	var kecepatan_transisi: float = minf(1.0, 14.0 * delta)
	_set_clip_ratio(lerp(_clip_saat_ini, target_clip, kecepatan_transisi))
	if anim != null:
		anim.position.y = lerp(anim.position.y, target_y, kecepatan_transisi)

	if di_air and not _was_in_water:
		_spawn_riak_air(true)
	_was_in_water = di_air

	if di_air:
		_ripple_timer -= delta
		if _ripple_timer <= 0.0 and (velocity.length() > 15.0 or _sedang_mengambil):
			_spawn_riak_air(false)
			_ripple_timer = 0.24

func _spawn_riak_air(besar: bool = false) -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var riak := Line2D.new()
	var titik := PackedVector2Array()
	var rx: float = 42.0 if besar else 30.0
	var ry: float = 13.0 if besar else 9.0
	for i in range(25):
		var sudut: float = (float(i) / 24.0) * TAU
		titik.append(Vector2(cos(sudut) * rx, sin(sudut) * ry))
	riak.points = titik
	riak.width = 3.0 if besar else 2.2
	riak.default_color = Color(0.85, 0.96, 1.0, 0.75)
	riak.z_index = z_index - 1
	riak.global_position = global_position + Vector2(0.0, -8.0)
	parent_node.add_child(riak)

	var tw: Tween = riak.create_tween()
	tw.set_parallel(true)
	tw.tween_property(riak, "scale", Vector2(1.7, 1.7) if besar else Vector2(1.45, 1.45), 0.45)
	tw.tween_property(riak, "modulate:a", 0.0, 0.45)
	tw.finished.connect(func() -> void:
		if is_instance_valid(riak):
			riak.queue_free()
	, CONNECT_ONE_SHOT)

func _setup_anim_defaults() -> void:
	if anim == null or anim.sprite_frames == null:
		return
	for anim_name in [side_walk_anim, up_walk_anim, down_walk_anim]:
		if anim.sprite_frames.has_animation(anim_name):
			anim.sprite_frames.set_animation_speed(anim_name, walk_fps)
			anim.sprite_frames.set_animation_loop(anim_name, true)
	for idle_name in [side_idle_anim, front_idle_anim]:
		if anim.sprite_frames.has_animation(idle_name):
			anim.sprite_frames.set_animation_speed(idle_name, idle_fps)
			anim.sprite_frames.set_animation_loop(idle_name, true)
	if anim.sprite_frames.has_animation(pickup_anim):
		anim.sprite_frames.set_animation_speed(pickup_anim, pickup_fps)
		anim.sprite_frames.set_animation_loop(pickup_anim, false)

func _selesai_ambil_sampah() -> void:
	_sedang_mengambil = false
	_pickup_timeout = 0.0
	_enter_idle()

func _on_animation_finished() -> void:
	if anim != null and anim.animation == pickup_anim:
		_selesai_ambil_sampah()

func _mainkan_anim_ambil_sampah(arah_x: float = 0.0) -> void:
	if anim == null or anim.sprite_frames == null:
		_selesai_ambil_sampah()
		return

	if abs(arah_x) > 4.0:
		anim.flip_h = arah_x < 0.0
		_last_facing = Vector2(sign(arah_x), 0.0)
	elif abs(_last_facing.x) > 0.01:
		anim.flip_h = _last_facing.x < 0.0
	else:
		anim.flip_h = false

	if not _has_anim(pickup_anim):
		_selesai_ambil_sampah()
		return

	var frame_count: int = anim.sprite_frames.get_frame_count(pickup_anim)
	if frame_count <= 0:
		_selesai_ambil_sampah()
		return

	_sedang_mengambil = true
	var fps: float = maxf(1.0, float(anim.sprite_frames.get_animation_speed(pickup_anim)))
	_pickup_timeout = (float(frame_count) / fps) + 0.15

	anim.sprite_frames.set_animation_loop(pickup_anim, false)
	anim.stop()
	anim.animation = pickup_anim
	anim.frame = 0
	anim.play(pickup_anim)
	_perbarui_uv_frame()

func _coba_ambil_sampah_terdekat() -> void:
	if kantong_penuh():
		print("Kantong penuh (maksimal ", MAX_KANTONG, ")! Sortir dulu ke tong sampah.")
		return

	var sampah_terdekat: Node2D = null
	var jarak_terdekat: float = jarak_ambil_sampah

	for node in get_tree().get_nodes_in_group("sampah"):
		if node is Node2D:
			var s := node as Node2D
			var d: float = global_position.distance_to(s.global_position)
			if d <= jarak_terdekat:
				jarak_terdekat = d
				sampah_terdekat = s

	if sampah_terdekat != null:
		var kat_val: Variant = sampah_terdekat.get("kategori")
		var kategori: String = str(kat_val) if kat_val != null else "organik"
		var tex_val: Variant = sampah_terdekat.get("tekstur")
		var tekstur: Texture2D = tex_val as Texture2D if tex_val is Texture2D else null
		ambil_sampah(kategori, sampah_terdekat.global_position, tekstur)
		if sampah_terdekat.has_method("diambil"):
			sampah_terdekat.diambil(self)
		elif sampah_terdekat.has_method("ambil"):
			sampah_terdekat.ambil()
		else:
			sampah_terdekat.queue_free()
	else:
		_mainkan_anim_ambil_sampah(0.0)

func _unhandled_input(event: InputEvent) -> void:
	if _sedang_mengambil:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E or event.keycode == KEY_SPACE or event.is_action("ambil") or event.is_action("interaksi"):
			_coba_ambil_sampah_terdekat()
			return

		var dir := _get_single_axis_dir_from_event(event)
		if dir != Vector2.ZERO:
			_hold_timer = 0.0
			_tap_timer = tap_hold_grace
			_last_facing = dir
			_do_single_tap(dir)

func _physics_process(delta: float) -> void:
	_perbarui_status_air(delta)

	if _sedang_mengambil:
		velocity = Vector2.ZERO
		_pickup_timeout -= delta
		if _pickup_timeout <= 0.0 or anim == null or not anim.is_playing() or anim.animation != pickup_anim:
			_selesai_ambil_sampah()
		return

	var dir := _get_held_dir()

	if dir != Vector2.ZERO:
		_hold_timer += delta
		var dom := _dominant_dir(dir)
		_last_facing = dom

		if _hold_timer >= HOLD_THRESHOLD:
			_state = MoveState.WALK_HOLD
			_tap_timer = 0.0
			var anim_name := _resolve_walk_anim(dir)
			_apply_facing(dom)
			_play_loop_anim(anim_name)
			velocity = dir * speed
			move_and_slide()
		else:
			velocity = Vector2.ZERO
			if _state == MoveState.TAP_STEP:
				_tap_timer = maxf(_tap_timer, tap_hold_grace)
	else:
		_hold_timer = 0.0
		velocity = Vector2.ZERO

		if _state == MoveState.TAP_STEP:
			_tap_timer -= delta
			if _tap_timer <= 0.0:
				_enter_idle()
		elif _state == MoveState.WALK_HOLD:
			_enter_idle()
		elif not _is_currently_idle():
			_enter_idle()

func _dominant_dir(dir: Vector2) -> Vector2:
	if abs(dir.y) > abs(dir.x):
		return Vector2(0.0, sign(dir.y))
	return Vector2(sign(dir.x), 0.0)

func _resolve_walk_anim(dir: Vector2) -> String:
	var dom := _dominant_dir(dir)
	if dom.y < 0.0 and _has_anim(up_walk_anim):
		return up_walk_anim
	if dom.y > 0.0 and _has_anim(down_walk_anim):
		return down_walk_anim
	return side_walk_anim

func _resolve_idle_anim() -> String:
	if _has_anim(front_idle_anim):
		return front_idle_anim
	if _has_anim(side_idle_anim):
		return side_idle_anim
	return side_walk_anim

func _is_currently_idle() -> bool:
	var target_idle := _resolve_idle_anim()
	return anim != null and anim.animation == target_idle and anim.is_playing()

func _enter_idle() -> void:
	_state = MoveState.IDLE
	var target_idle := _resolve_idle_anim()
	if not _has_anim(target_idle):
		return

	if target_idle == side_idle_anim and abs(_last_facing.x) > 0.01:
		anim.flip_h = _last_facing.x < 0.0
	else:
		anim.flip_h = false

	_play_loop_anim(target_idle)

func _apply_facing(facing_dir: Vector2) -> void:
	if abs(facing_dir.x) > 0.01:
		anim.flip_h = facing_dir.x < 0.0
	else:
		anim.flip_h = false

func _play_loop_anim(anim_name: String) -> void:
	if not _has_anim(anim_name):
		return
	anim.sprite_frames.set_animation_loop(anim_name, true)
	if anim.animation != anim_name or not anim.is_playing():
		anim.play(anim_name)
		_perbarui_uv_frame()

func _do_single_tap(dir: Vector2) -> void:
	var anim_name := _resolve_walk_anim(dir)
	if not _has_anim(anim_name):
		return

	_state = MoveState.TAP_STEP
	if anim.is_playing():
		anim.stop()

	_apply_facing(dir)
	anim.animation = anim_name

	var total_frames: int = anim.sprite_frames.get_frame_count(anim_name)
	if total_frames > 0:
		anim.frame = (anim.frame + 1) % total_frames
	_perbarui_uv_frame()

	move_and_collide(dir * tap_step)

func _has_anim(anim_name: String) -> bool:
	return anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation(anim_name)

func _get_single_axis_dir_from_event(event: InputEventKey) -> Vector2:
	if event.is_action("kiri") or event.is_action("ui_left") or event.keycode == KEY_LEFT or event.keycode == KEY_A:
		return Vector2.LEFT
	if event.is_action("kanan") or event.is_action("ui_right") or event.keycode == KEY_RIGHT or event.keycode == KEY_D:
		return Vector2.RIGHT
	if event.is_action("atas") or event.is_action("ui_up") or event.keycode == KEY_UP or event.keycode == KEY_W:
		return Vector2.UP
	if event.is_action("bawah") or event.is_action("ui_down") or event.keycode == KEY_DOWN or event.keycode == KEY_S:
		return Vector2.DOWN
	return Vector2.ZERO

func _get_held_dir() -> Vector2:
	var vec := Vector2.ZERO
	if Input.is_action_pressed("kiri") or Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		vec.x -= 1.0
	if Input.is_action_pressed("kanan") or Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		vec.x += 1.0
	if Input.is_action_pressed("atas") or Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		vec.y -= 1.0
	if Input.is_action_pressed("bawah") or Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		vec.y += 1.0
	return vec.normalized() if vec != Vector2.ZERO else Vector2.ZERO

const MAX_KANTONG: int = 5

var jumlah_sampah_terkumpul: int = 0
var total_sampah_disortir: int = 0
var combo_sortir: int = 0
var total_skor: int = 0
var antrian_sampah: Array[Dictionary] = []
var inventaris_sampah: Dictionary = {
	"organik": 0,
	"anorganik": 0,
	"residu": 0
}

func kantong_penuh() -> bool:
	return antrian_sampah.size() >= MAX_KANTONG

func ambil_antrian_sampah() -> Array[Dictionary]:
	return antrian_sampah

func ambil_kategori_aktif() -> String:
	if antrian_sampah.is_empty():
		return ""
	return str(antrian_sampah[0].get("kategori", ""))

func ambil_tekstur_aktif() -> Texture2D:
	if antrian_sampah.is_empty():
		return null
	return antrian_sampah[0].get("tekstur", null) as Texture2D

func sedang_terjun() -> bool:
	return false

func ambil_sampah(kategori: String = "", posisi_sampah: Vector2 = Vector2.INF, tekstur_sampah: Texture2D = null) -> void:
	if kategori == "" and posisi_sampah == Vector2.INF:
		_coba_ambil_sampah_terdekat()
		return

	if kantong_penuh():
		print("Kantong penuh (maksimal ", MAX_KANTONG, ")! Sortir dulu ke tong sampah.")
		return

	if posisi_sampah != Vector2.INF:
		var arah := posisi_sampah - global_position
		if arah.length() > jarak_ambil_sampah:
			print("Sampah terlalu jauh! Gerakkan Erin mendekat pakai tombol panah atau WASD.")
			return
		_mainkan_anim_ambil_sampah(arah.x)
	else:
		_mainkan_anim_ambil_sampah(0.0)

	var kat: String = kategori if kategori != "" else "organik"
	if not inventaris_sampah.has(kat):
		inventaris_sampah[kat] = 0
	inventaris_sampah[kat] += 1
	antrian_sampah.append({
		"kategori": kat,
		"tekstur": tekstur_sampah
	})
	jumlah_sampah_terkumpul = antrian_sampah.size()
	print("Erin mengambil sampah ", kat, " | Kantong: ", jumlah_sampah_terkumpul, "/", MAX_KANTONG)

func sedang_menaruh_ke_tong() -> bool:
	return false

func taruh_ke_tong(tong: Node2D) -> void:
	if tong == null:
		return

	var arah := tong.global_position - global_position
	if arah.length() > jarak_taruh_tong:
		print("Tong sampah terlalu jauh! Dekati tong pakai tombol panah atau WASD.")
		return

	_mainkan_anim_ambil_sampah(arah.x)
	if tong.has_method("terima_sampah_dari_player"):
		tong.terima_sampah_dari_player(self, true)

func buang_sampah(kategori_bin: String) -> int:
	if antrian_sampah.is_empty():
		print("Tidak ada sampah di inventaris Erin untuk disortir.")
		return 0

	var kategori_aktif: String = str(antrian_sampah[0].get("kategori", ""))
	if kategori_aktif == kategori_bin:
		antrian_sampah.pop_front()
		inventaris_sampah[kategori_aktif] = max(0, inventaris_sampah.get(kategori_aktif, 0) - 1)
		jumlah_sampah_terkumpul = antrian_sampah.size()
		total_sampah_disortir += 1
		combo_sortir += 1
		var poin: int = 10 + mini(combo_sortir - 1, 4) * 5
		total_skor += poin
		print("Benar! +", poin, " poin (Combo x", combo_sortir, ") | Total Skor: ", total_skor)
		return poin
	else:
		combo_sortir = 0
		print("Salah tong! Combo reset. Sampah aktif adalah ", kategori_aktif, ", bukan ", kategori_bin)
		return -1
