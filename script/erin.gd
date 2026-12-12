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

@onready var anim: AnimatedSprite2D = $"animasi"

var _state: MoveState = MoveState.IDLE
var _hold_timer: float = 0.0
var _tap_timer: float = 0.0
var _last_facing: Vector2 = Vector2.RIGHT
const HOLD_THRESHOLD: float = 0.16

func _ready() -> void:
	_setup_anim_defaults()
	_enter_idle()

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
	if event is InputEventKey and event.pressed and not event.echo:
		var dir := _get_single_axis_dir_from_event(event)
		if dir != Vector2.ZERO:
			_hold_timer = 0.0
			_tap_timer = tap_hold_grace
			_last_facing = dir
			_do_single_tap(dir)

func _physics_process(delta: float) -> void:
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

var jumlah_sampah_terkumpul: int = 0
var inventaris_sampah: Dictionary = {
	"organik": 0,
	"anorganik": 0,
	"residu": 0
}

func ambil_sampah(kategori: String) -> void:
	if not inventaris_sampah.has(kategori):
		inventaris_sampah[kategori] = 0
	inventaris_sampah[kategori] += 1
	jumlah_sampah_terkumpul += 1
	print("Erin mengambil sampah ", kategori, " | Total: ", jumlah_sampah_terkumpul, " | Inventaris: ", inventaris_sampah)
	
	# Arahkan hadap Erin ke posisi sampah yang diklik
	var posisi_mouse = get_global_mouse_position()
	if has_node("AnimatedSprite2D"):
		$AnimatedSprite2D.flip_h = posisi_mouse.x < global_position.x
	elif has_node("Sprite2D"):
		$Sprite2D.flip_h = posisi_mouse.x < global_position.x

func buang_sampah(kategori_bin: String) -> int:
	var jumlah = inventaris_sampah.get(kategori_bin, 0)
	if jumlah > 0:
		inventaris_sampah[kategori_bin] = 0
		jumlah_sampah_terkumpul -= jumlah
		print("Erin membuang ", jumlah, " sampah kategori ", kategori_bin, " ke tong sampah! Sisa total: ", jumlah_sampah_terkumpul)
		return jumlah
	else:
		print("Tidak ada sampah kategori ", kategori_bin, " di inventaris Erin untuk dibuang.")
		return 0
