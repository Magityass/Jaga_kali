extends CharacterBody2D

enum MoveState { IDLE, TAP_STEP, WALK_HOLD }

@export var speed: float = 220.0
@export var tap_step: float = 14.0
@export var tap_hold_grace: float = 0.14

@export var side_walk_anim: String = "samping jalan"
@export var up_walk_anim: String = "belakang"
@export var down_walk_anim: String = "depan jalan"
@export var side_idle_anim: String = "idle samping"
@export var front_idle_anim: String = "idle depan"
@export var front_idle_frame: int = 0
@export var idle_fps: float = 5.0
@export var batas_air_atas: float = 320.0
@export var batas_air_bawah: float = 620.0
@export_range(0.0, 0.8, 0.02) var rasio_potong_air: float = 0.28
@export var offset_terendam_y: float = 55.0

@onready var anim: AnimatedSprite2D = $"animasi"

var _state: MoveState = MoveState.IDLE
var _hold_timer: float = 0.0
var _tap_timer: float = 0.0
var _last_facing: Vector2 = Vector2.RIGHT
const HOLD_THRESHOLD: float = 0.16

var _sedang_terjun: bool = false
var _sedang_menaruh: bool = false
var _posisi_asal_terjun: Vector2 = Vector2.ZERO
var _terjun_tween: Tween
var _taruh_tween: Tween
var _shader_clip_material: ShaderMaterial
var _anim_pos_normal: Vector2 = Vector2.ZERO
var _clip_saat_ini: float = 0.0

const CLIP_SHADER_CODE: String = """
shader_type canvas_item;

uniform float clip_ratio : hint_range(0.0, 1.0) = 0.0;
uniform float frame_height = 512.0;

varying float v_local_y;

void vertex() {
	v_local_y = VERTEX.y;
}

void fragment() {
	if (clip_ratio > 0.001) {
		float cutoff_y = mix(frame_height * 0.5, -frame_height * 0.5, clip_ratio);
		if (v_local_y > cutoff_y) {
			discard;
		}
	}
	COLOR = texture(TEXTURE, UV);
}
"""

func _ready() -> void:
	if not is_in_group("player"):
		add_to_group("player")
	if anim != null:
		_anim_pos_normal = anim.position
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
	_shader_clip_material.set_shader_parameter("frame_height", _get_current_frame_height())
	anim.material = _shader_clip_material

func _get_current_frame_height() -> float:
	if anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation(anim.animation):
		var tex := anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
		if tex != null:
			return max(1.0, tex.get_size().y)
	return 512.0

func _set_clip_ratio(rasio: float) -> void:
	_clip_saat_ini = clamp(rasio, 0.0, 1.0)
	if _shader_clip_material == null:
		return
	_shader_clip_material.set_shader_parameter("frame_height", _get_current_frame_height())
	_shader_clip_material.set_shader_parameter("clip_ratio", _clip_saat_ini)

func _di_dalam_air() -> bool:
	return global_position.y >= batas_air_atas and global_position.y <= batas_air_bawah

func _perbarui_status_air(delta: float) -> void:
	var di_air := _di_dalam_air()
	var target_clip: float = rasio_potong_air if di_air else 0.0
	var target_y: float = _anim_pos_normal.y + (offset_terendam_y if di_air else 0.0)
	var kecepatan_transisi: float = min(1.0, 14.0 * delta)
	_set_clip_ratio(lerp(_clip_saat_ini, target_clip, kecepatan_transisi))
	if anim != null:
		anim.position.y = lerp(anim.position.y, target_y, kecepatan_transisi)

func _setup_anim_defaults() -> void:
	if anim == null or anim.sprite_frames == null:
		return
	for anim_name in [side_walk_anim, up_walk_anim, down_walk_anim]:
		if anim.sprite_frames.has_animation(anim_name):
			anim.sprite_frames.set_animation_loop(anim_name, true)
	for idle_name in [side_idle_anim, front_idle_anim]:
		if anim.sprite_frames.has_animation(idle_name):
			anim.sprite_frames.set_animation_speed(idle_name, idle_fps)
			anim.sprite_frames.set_animation_loop(idle_name, true)

func _unhandled_input(event: InputEvent) -> void:
	if _sedang_terjun or _sedang_menaruh:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var dir := _get_single_axis_dir_from_event(event)
		if dir != Vector2.ZERO:
			_hold_timer = 0.0
			_tap_timer = tap_hold_grace
			_last_facing = dir
			_do_single_tap(dir)

func _physics_process(delta: float) -> void:
	_perbarui_status_air(delta)

	if _sedang_terjun or _sedang_menaruh:
		velocity = Vector2.ZERO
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
				_tap_timer = max(_tap_timer, tap_hold_grace)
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
	if abs(_last_facing.y) > 0.01 and _has_anim(front_idle_anim):
		return front_idle_anim
	if _has_anim(side_idle_anim):
		return side_idle_anim
	if _has_anim(front_idle_anim):
		return front_idle_anim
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

func _do_single_tap(dir: Vector2) -> void:
	var anim_name := _resolve_walk_anim(dir)
	if not _has_anim(anim_name):
		return

	_state = MoveState.TAP_STEP
	if anim.is_playing():
		anim.stop()

	_apply_facing(dir)
	anim.animation = anim_name

	var total_frames := anim.sprite_frames.get_frame_count(anim_name)
	if total_frames > 0:
		anim.frame = (anim.frame + 1) % total_frames

	move_and_collide(dir * tap_step)

func _has_anim(anim_name: String) -> bool:
	return anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation(anim_name)

func _get_single_axis_dir_from_event(event: InputEventKey) -> Vector2:
	if event.is_action("kiri") or event.is_action("ui_left") or event.keycode == KEY_LEFT:
		return Vector2.LEFT
	if event.is_action("kanan") or event.is_action("ui_right") or event.keycode == KEY_RIGHT:
		return Vector2.RIGHT
	if event.is_action("atas") or event.is_action("ui_up") or event.keycode == KEY_UP:
		return Vector2.UP
	if event.is_action("bawah") or event.is_action("ui_down") or event.keycode == KEY_DOWN:
		return Vector2.DOWN
	return Vector2.ZERO

func _get_held_dir() -> Vector2:
	var vec := Vector2.ZERO
	if Input.is_action_pressed("kiri") or Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_LEFT):
		vec.x -= 1.0
	if Input.is_action_pressed("kanan") or Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_RIGHT):
		vec.x += 1.0
	if Input.is_action_pressed("atas") or Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_UP):
		vec.y -= 1.0
	if Input.is_action_pressed("bawah") or Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_DOWN):
		vec.y += 1.0
	return vec.normalized() if vec != Vector2.ZERO else Vector2.ZERO

const MAX_KANTONG: int = 5

var jumlah_sampah_terkumpul: int = 0
var total_sampah_disortir: int = 0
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
	return _sedang_terjun

func ambil_sampah(kategori: String, posisi_sampah: Vector2 = Vector2.INF, tekstur_sampah: Texture2D = null) -> void:
	if kantong_penuh():
		print("Kantong penuh (maksimal ", MAX_KANTONG, ")! Sortir dulu ke tong sampah.")
		return
	if not inventaris_sampah.has(kategori):
		inventaris_sampah[kategori] = 0
	inventaris_sampah[kategori] += 1
	antrian_sampah.append({
		"kategori": kategori,
		"tekstur": tekstur_sampah
	})
	jumlah_sampah_terkumpul = antrian_sampah.size()
	print("Erin mengambil sampah ", kategori, " | Kantong: ", jumlah_sampah_terkumpul, "/", MAX_KANTONG)

	var target_pos: Vector2 = posisi_sampah if posisi_sampah != Vector2.INF else get_global_mouse_position()
	var arah := target_pos - global_position
	if anim != null and abs(arah.x) > 4.0:
		anim.flip_h = arah.x < 0.0
		_last_facing = Vector2(sign(arah.x), 0.0)

	# Jika Erin sudah berada tepat di dekat sampah (misal berjalan ke sungai), ambil langsung tanpa menarik balik ke darat
	if arah.length() <= 70.0 and not _sedang_terjun:
		return

	if not _sedang_terjun:
		_posisi_asal_terjun = global_position

	_sedang_terjun = true
	velocity = Vector2.ZERO
	_hold_timer = 0.0
	_tap_timer = 0.0

	if _terjun_tween != null and _terjun_tween.is_valid():
		_terjun_tween.kill()

	if anim != null:
		if _has_anim(down_walk_anim):
			_play_loop_anim(down_walk_anim)
		elif _has_anim(side_walk_anim):
			_play_loop_anim(side_walk_anim)

	_terjun_tween = create_tween()
	_terjun_tween.set_trans(Tween.TRANS_QUAD)
	_terjun_tween.set_ease(Tween.EASE_OUT)
	_terjun_tween.tween_property(self, "global_position", target_pos, 0.16)
	_terjun_tween.tween_interval(0.08)
	_terjun_tween.set_ease(Tween.EASE_IN_OUT)
	_terjun_tween.tween_property(self, "global_position", _posisi_asal_terjun, 0.20)
	_terjun_tween.finished.connect(func() -> void:
		_sedang_terjun = false
		_enter_idle()
	, CONNECT_ONE_SHOT)

func sedang_menaruh_ke_tong() -> bool:
	return _sedang_menaruh

func taruh_ke_tong(tong: Node2D) -> void:
	if tong == null or _sedang_terjun:
		return

	var target_pos: Vector2 = tong.global_position + Vector2(0.0, 35.0)
	var arah := target_pos - global_position
	if anim != null and abs(arah.x) > 4.0:
		anim.flip_h = arah.x < 0.0
		_last_facing = Vector2(sign(arah.x), 0.0)

	if arah.length() <= 60.0:
		if tong.has_method("terima_sampah_dari_player"):
			tong.terima_sampah_dari_player(self, true)
		return

	_sedang_menaruh = true
	velocity = Vector2.ZERO
	_hold_timer = 0.0
	_tap_timer = 0.0

	if _taruh_tween != null and _taruh_tween.is_valid():
		_taruh_tween.kill()

	if anim != null:
		_play_loop_anim(_resolve_walk_anim(arah))

	var durasi: float = clamp(arah.length() / 700.0, 0.14, 0.35)
	_taruh_tween = create_tween()
	_taruh_tween.set_trans(Tween.TRANS_QUAD)
	_taruh_tween.set_ease(Tween.EASE_OUT)
	_taruh_tween.tween_property(self, "global_position", target_pos, durasi)
	_taruh_tween.finished.connect(func() -> void:
		_sedang_menaruh = false
		_enter_idle()
		if is_instance_valid(tong) and tong.has_method("terima_sampah_dari_player"):
			tong.terima_sampah_dari_player(self, true)
	, CONNECT_ONE_SHOT)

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
		print("Benar! Erin membuang sampah ", kategori_aktif, " ke tong ", kategori_bin, " | Disortir: ", total_sampah_disortir, " | Sisa di kantong: ", jumlah_sampah_terkumpul)
		return 1
	else:
		print("Salah tong! Sampah aktif adalah ", kategori_aktif, ", bukan ", kategori_bin)
		return -1
